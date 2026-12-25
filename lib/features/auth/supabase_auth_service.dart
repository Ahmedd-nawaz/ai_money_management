/// Supabase email/password auth (Phase 3).
///
/// Only constructed when Supabase was configured and initialized in
/// main() (see lib/app/config/app_config.dart). Session persistence,
/// token refresh, and auth deep-link handling (verification and
/// password-recovery links opening the app) are provided by
/// supabase_flutter, which uses app_links internally.
///
/// Security notes:
/// - Passwords go straight to Supabase Auth; never stored or logged.
/// - Error messages are human and non-enumerating: they never reveal
///   whether an email is registered.
/// - The profiles row is auto-created by a database trigger
///   (supabase/migrations/20261225000001); the upsert here only fills
///   display_name and is defensive — failure never blocks sign-in.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/config/app_config.dart';
import 'auth_service.dart';
import 'auth_validation.dart';

class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._client);

  final SupabaseClient _client;

  GoTrueClient get _auth => _client.auth;

  @override
  bool get isConnected => true;

  @override
  AuthUserInfo? get currentUser => _toInfo(_auth.currentUser);

  @override
  Stream<AuthUserInfo?> get authStateChanges =>
      _auth.onAuthStateChange.map((state) => _toInfo(state.session?.user));

  @override
  Stream<void> get passwordRecoveryEvents => _auth.onAuthStateChange
      .where((state) => state.event == AuthChangeEvent.passwordRecovery)
      .map((_) {});

  static AuthUserInfo? _toInfo(User? user) {
    if (user == null) return null;
    final name = user.userMetadata?['display_name'];
    return AuthUserInfo(
      id: user.id,
      email: user.email ?? '',
      emailConfirmed: user.emailConfirmedAt != null,
      displayName: name is String && name.isNotEmpty ? name : null,
      dateOfBirth: dateOfBirthFromIso(user.userMetadata?['date_of_birth']),
    );
  }

  @override
  Future<AuthResult> signInWithGoogle() async =>
      const AuthNotConnected('Google sign-in');

  @override
  Future<AuthResult> requestPhoneOtp(String phoneNumber) async =>
      const AuthNotConnected('Phone sign-in');

  @override
  Future<AuthResult> verifyPhoneOtp(String phoneNumber, String code) async =>
      const AuthNotConnected('Phone sign-in');

  @override
  Future<AuthResult> signInWithEmail(String email, String password) async {
    try {
      final response = await _auth.signInWithPassword(
        email: email,
        password: password,
      );
      final user = _toInfo(response.user);
      if (user == null) {
        return const AuthFailure('Sign-in did not complete. Please try again.');
      }
      unawaited(_ensureProfile(user));
      return AuthSuccess(user);
    } catch (e) {
      logAuthErrorDebug('signInWithEmail', e);
      return mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
    DateTime? dateOfBirth,
  }) async {
    // Defense in depth: the UI already gates this, but never send an
    // under-18 sign-up to the server. (The database trigger from
    // migration 08 enforces the same rule server-side.)
    final dobError = validateDateOfBirth(dateOfBirth);
    if (dateOfBirth != null && dobError != null) {
      return AuthFailure(dobError);
    }
    try {
      final name = displayName?.trim();
      final response = await _auth.signUp(
        email: email,
        password: password,
        emailRedirectTo: AppConfig.authRedirectUrl,
        data: {
          if (name != null && name.isNotEmpty) 'display_name': name,
          if (dateOfBirth != null)
            'date_of_birth': dateOfBirthToIso(dateOfBirth),
        },
      );
      final user = _toInfo(response.user);
      // With email confirmation on, sign-up returns no session until
      // the verification link is used. Supabase also returns an
      // obfuscated user for an already-registered email, so this
      // branch doubles as the non-enumerating response.
      if (response.session == null || user == null) {
        return AuthConfirmationPending(email);
      }
      unawaited(_ensureProfile(user));
      return AuthSuccess(user);
    } catch (e) {
      logAuthErrorDebug('signUpWithEmail', e);
      return mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> resendVerificationEmail(String email) async {
    try {
      await _auth.resend(
        type: OtpType.signup,
        email: email,
        emailRedirectTo: AppConfig.authRedirectUrl,
      );
      return const AuthInfo(
        'If that email needs verification, a new link is on its way. '
        'Check your inbox and spam folder.',
      );
    } catch (e) {
      logAuthErrorDebug('resendVerificationEmail', e);
      return mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> sendPasswordReset(String email) async {
    try {
      await _auth.resetPasswordForEmail(
        email,
        redirectTo: AppConfig.authRedirectUrl,
      );
    } catch (e) {
      logAuthErrorDebug('sendPasswordReset', e);
      // Deliberately swallowed: the response must be identical whether
      // or not the account exists (no enumeration). Rate limiting by
      // Supabase still applies server-side.
    }
    return const AuthInfo(
      'If an account exists for that email, a password reset link is '
      'on its way. Check your inbox and spam folder.',
    );
  }

  @override
  Future<AuthResult> updatePassword(String newPassword) async {
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
      return const AuthInfo(
        'Your password has been updated. Other sessions may need to '
        'sign in again.',
      );
    } catch (e) {
      logAuthErrorDebug('updatePassword', e);
      return mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> changeEmail(String newEmail) async {
    try {
      await _auth.updateUser(
        UserAttributes(email: newEmail),
        emailRedirectTo: AppConfig.authRedirectUrl,
      );
      return AuthInfo(
        'Confirm the change from the email sent to $newEmail. Your '
        'current email stays active until you confirm.',
      );
    } catch (e) {
      logAuthErrorDebug('changeEmail', e);
      return mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> signOut() async {
    try {
      await _auth.signOut();
      return const AuthInfo(
        'You have signed out. Your local data stays on this device.',
      );
    } catch (e) {
      logAuthErrorDebug('signOut', e);
      return mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> deleteAccount() async => const AuthFailure(
    'Account deletion is not available yet — it needs a secure '
    'server-side step planned for a later phase. You can delete all '
    'local data now from Profile, and sign out at any time.',
  );

  /// Fill in display_name / date_of_birth on the trigger-created
  /// profiles row. Defensive: any failure (migrations not applied
  /// yet, RLS, offline) is ignored so it can never block
  /// authentication. If migration 08 (date_of_birth column) has not
  /// been applied yet, retry without it so display_name still saves.
  /// Date of birth is sensitive: it is sent only to the user's own
  /// profile row and never logged.
  Future<void> _ensureProfile(AuthUserInfo user) async {
    final base = <String, Object?>{
      'id': user.id,
      if (user.displayName != null) 'display_name': user.displayName,
    };
    try {
      await _client.from('profiles').upsert({
        ...base,
        if (user.dateOfBirth != null)
          'date_of_birth': dateOfBirthToIso(user.dateOfBirth!),
      }, onConflict: 'id');
    } catch (_) {
      try {
        await _client.from('profiles').upsert(base, onConflict: 'id');
      } catch (_) {
        // Intentionally ignored — see doc comment.
      }
    }
  }
}

/// Debug-only diagnostics: prints the real provider error code to
/// the developer terminal so configuration problems (disabled
/// provider, CAPTCHA, built-in-email restrictions, key mismatch)
/// are visible instead of hiding behind generic copy. Never logs
/// passwords; email addresses in provider messages are redacted.
/// No-op in profile/release builds.
void logAuthErrorDebug(String operation, Object error) {
  if (!kDebugMode) return;
  if (error is AuthException) {
    final safeMessage = error.message.replaceAll(
      RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
      '<email>',
    );
    debugPrint(
      '[auth] $operation failed: code=${error.code} '
      'status=${error.statusCode} message=$safeMessage',
    );
  } else {
    debugPrint('[auth] $operation failed: ${error.runtimeType}');
  }
}

/// Map provider/network errors to calm, human, non-enumerating copy.
/// Pure and unit-tested; never surfaces raw provider messages that
/// could reveal whether an account exists. In debug builds the
/// provider error code is appended to help diagnose configuration
/// problems; production copy stays clean.
AuthFailure mapAuthError(
  Object error, {
  bool includeDebugCode = kDebugMode,
}) {
  final failure = _mapAuthError(error);
  if (includeDebugCode && error is AuthException && error.code != null) {
    return AuthFailure(
      '${failure.message} (code: ${error.code})',
      emailNotConfirmed: failure.emailNotConfirmed,
    );
  }
  return failure;
}

AuthFailure _mapAuthError(Object error) {
  if (error is AuthRetryableFetchException) {
    return const AuthFailure(
      'No connection. Check your internet and try again — your local '
      'data is unaffected.',
    );
  }
  if (error is AuthSessionMissingException) {
    return const AuthFailure(
      'Your session has expired. Please sign in again.',
    );
  }
  if (error is SocketException || error is TimeoutException) {
    return const AuthFailure(
      'No connection. Check your internet and try again — your local '
      'data is unaffected.',
    );
  }
  if (error is AuthException) {
    switch (error.code) {
      case 'invalid_credentials':
      case 'invalid_grant':
        return const AuthFailure(
          'That email and password do not match. Check both and try '
          'again, or reset your password.',
        );
      case 'email_not_confirmed':
        return const AuthFailure(
          'Please verify your email first — use the link we sent you, '
          'or resend it below.',
          emailNotConfirmed: true,
        );
      case 'weak_password':
        return const AuthFailure(
          'That password is too weak. Use at least 8 characters with '
          'a mix of letters and numbers.',
        );
      case 'same_password':
        return const AuthFailure(
          'Your new password must be different from your current one.',
        );
      case 'email_address_invalid':
        return const AuthFailure('Enter a valid email address.');
      case 'validation_failed':
        // validation_failed covers several shapes; only the
        // redirect wording is configuration, the rest is input.
        // (A redirect URL missing from the dashboard allow-list is
        // normally ignored silently and falls back to the Site URL,
        // so this branch is defensive.)
        if (error.message.toLowerCase().contains('redirect')) {
          return const AuthFailure(
            'The sign-in link is not configured correctly. If you '
            'are testing a developer build, check the Redirect URLs '
            'in the Supabase dashboard.',
          );
        }
        if (error.message.toLowerCase().contains('email')) {
          return const AuthFailure('Enter a valid email address.');
        }
        return const AuthFailure(
          'Check the details you entered and try again.',
        );
      case 'email_address_not_authorized':
        // Built-in Supabase email only sends to organization team
        // members until custom SMTP is configured.
        return const AuthFailure(
          'We cannot send email to that address yet. While the app '
          'is in testing, sign up with an email that belongs to '
          'the project team, or set up custom email sending first.',
        );
      case 'signup_disabled':
        return const AuthFailure(
          'New accounts are not open right now. Please try again '
          'later.',
        );
      case 'email_provider_disabled':
        return const AuthFailure(
          'Email sign-up is not available right now. Please try '
          'again later.',
        );
      case 'phone_provider_disabled':
        return const AuthFailure(
          'Phone sign-in is not available right now. Please try '
          'again later.',
        );
      case 'captcha_failed':
        return const AuthFailure(
          'The security check could not be completed. Please try '
          'again in a moment.',
        );
      case 'user_banned':
        return const AuthFailure(
          'This account cannot sign in right now. If you think '
          'this is a mistake, please contact support.',
        );
      case 'provider_email_needs_verification':
        return const AuthFailure(
          'Please verify your email first — use the link we sent '
          'you, or resend it below.',
          emailNotConfirmed: true,
        );
      case 'identity_already_exists':
        return const AuthFailure(
          'If you already have an account, log in instead — or '
          'reset your password if you have forgotten it.',
        );
      case 'single_identity_not_deletable':
      case 'email_conflict_identity_not_deletable':
        return const AuthFailure(
          'That sign-in method cannot be removed from this account.',
        );
      case 'otp_expired':
      case 'invite_not_found':
      case 'flow_state_expired':
      case 'flow_state_not_found':
        return const AuthFailure(
          'That link has expired or was already used. Request a '
          'new one and try again.',
        );
      case 'user_not_found':
        // Same copy as invalid credentials — no enumeration.
        return const AuthFailure(
          'That email and password do not match. Check both and '
          'try again, or reset your password.',
        );
      case 'phone_exists':
        return const AuthFailure(
          'If you already have an account, log in instead.',
        );
      case 'unexpected_failure':
        return const AuthFailure(
          'The sign-in service is having trouble. Please try again '
          'in a few minutes.',
        );
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
      case 'over_sms_send_rate_limit':
        return const AuthFailure(
          'Too many attempts for now. Wait a few minutes and try again.',
        );
      case 'reauthentication_needed':
      case 'reauthentication_not_valid':
        return const AuthFailure(
          'For your security, sign out and sign in again, then retry '
          'this change.',
        );
      case 'session_expired':
      case 'session_not_found':
      case 'refresh_token_not_found':
      case 'refresh_token_already_used':
        return const AuthFailure(
          'Your session has expired. Please sign in again.',
        );
      case 'user_already_exists':
      case 'email_exists':
        // Neutral wording — do not confirm the account exists.
        return const AuthFailure(
          'If you already have an account, log in instead — or reset '
          'your password if you have forgotten it.',
        );
      default:
        break;
    }
    final status = int.tryParse(error.statusCode ?? '');
    final lowerMessage = error.message.toLowerCase();
    if (status == 401 ||
        error.code == 'no_authorization' ||
        error.code == 'bad_jwt' ||
        lowerMessage.contains('invalid api key') ||
        lowerMessage.contains('no api key') ||
        lowerMessage.contains('legacy api keys are disabled')) {
      return const AuthFailure(
        'Sign-in is not configured correctly. If you are testing '
        'a developer build, check that SUPABASE_URL and the '
        'anon/publishable key come from the same Supabase project.',
      );
    }
    if (status == 429) {
      return const AuthFailure(
        'Too many attempts for now. Wait a few minutes and try again.',
      );
    }
    if (status != null && status >= 500) {
      return const AuthFailure(
        'The sign-in service is having trouble. Please try again in '
        'a few minutes.',
      );
    }
  }
  return const AuthFailure(
    'Something went wrong. Please check your connection and try again.',
  );
}
