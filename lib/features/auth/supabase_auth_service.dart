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
    } catch (_) {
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

/// Map provider/network errors to calm, human, non-enumerating copy.
/// Pure and unit-tested; never surfaces raw provider messages that
/// could reveal whether an account exists.
AuthFailure mapAuthError(Object error) {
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
      case 'validation_failed':
        return const AuthFailure('Enter a valid email address.');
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
