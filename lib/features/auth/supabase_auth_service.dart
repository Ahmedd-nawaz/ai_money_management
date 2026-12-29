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
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/config/app_config.dart';
import '../../app/strings.dart';
import 'auth_service.dart';
import '../profile/account_deletion.dart';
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
    final meta = user.userMetadata ?? const {};
    // Email sign-up stores display_name; Google supplies
    // full_name/name and avatar_url/picture in user metadata.
    final name = meta['display_name'] ?? meta['full_name'] ?? meta['name'];
    final avatar = meta['avatar_url'] ?? meta['picture'];
    final providers = <String>{
      for (final identity in user.identities ?? const <UserIdentity>[])
        identity.provider,
      if (user.appMetadata['provider'] is String)
        user.appMetadata['provider'] as String,
      if (user.appMetadata['providers'] is List)
        for (final p in user.appMetadata['providers'] as List)
          if (p is String) p,
    }.toList()..sort();
    return AuthUserInfo(
      id: user.id,
      email: user.email ?? '',
      emailConfirmed: user.emailConfirmedAt != null,
      displayName: name is String && name.isNotEmpty ? name : null,
      dateOfBirth: dateOfBirthFromIso(meta['date_of_birth']),
      providers: providers,
      avatarUrl: avatar is String && avatar.isNotEmpty ? avatar : null,
    );
  }

  // --- Google sign-in (Phase 4, native ID-token flow) -------------
  // google_sign_in shows the native account chooser and returns an
  // ID token whose audience is the WEB client ID (serverClientId);
  // Supabase verifies it via signInWithIdToken. No browser, no deep
  // link. iOS additionally needs "Skip nonce check" enabled in the
  // Supabase Google provider settings (docs/PHASE_4_SETUP.md).
  Future<void>? _googleInit;

  Future<void> _ensureGoogleInitialized() {
    return _googleInit ??= GoogleSignIn.instance
        .initialize(
          clientId: AppConfig.isValidGoogleClientId(AppConfig.googleIosClientId)
              ? AppConfig.googleIosClientId
              : null,
          serverClientId: AppConfig.googleWebClientId,
        )
        .catchError((Object e) {
          _googleInit = null;
          throw e;
        });
  }

  /// Run the native Google flow and return (idToken, accessToken,
  /// account), or an [AuthResult] explaining why not (cancelled /
  /// not configured / failure).
  Future<Object> _googleTokens(String operation) async {
    if (!AppConfig.googleSignInEnabled) {
      return const AuthNotConnected('Google sign-in');
    }
    try {
      await _ensureGoogleInitialized();
      final account = await GoogleSignIn.instance.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        return AuthFailure(
          tr(
            'Google sign-in did not return a token. If you are testing a developer build, check the Google client IDs and SHA-1 fingerprint (docs/PHASE_4_SETUP.md).',
          ),
        );
      }
      // Access token is optional for Supabase; request it so the
      // provider profile can be read server-side, but never fail
      // sign-in over it.
      String? accessToken;
      try {
        final authorization = await account.authorizationClient
            .authorizationForScopes(const ['email', 'profile']);
        accessToken = authorization?.accessToken;
      } catch (_) {
        accessToken = null;
      }
      return (idToken, accessToken, account);
    } on GoogleSignInException catch (e) {
      logAuthErrorDebug(operation, e);
      return mapGoogleSignInError(e);
    } catch (e) {
      logAuthErrorDebug(operation, e);
      return mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> signInWithGoogle() async {
    final tokens = await _googleTokens('signInWithGoogle');
    if (tokens is AuthResult) return tokens;
    final (idToken, accessToken, _) =
        tokens as (String, String?, GoogleSignInAccount);
    try {
      final response = await _auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );
      final user = _toInfo(response.user);
      if (user == null) {
        return AuthFailure(
          tr('Google sign-in did not complete. Please try again.'),
        );
      }
      unawaited(_ensureProfile(user));
      return AuthSuccess(user);
    } catch (e) {
      logAuthErrorDebug('signInWithGoogle', e);
      return mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> linkGoogle() async {
    if (_auth.currentUser == null) {
      return AuthFailure(tr('Sign in first, then link Google.'));
    }
    final tokens = await _googleTokens('linkGoogle');
    if (tokens is AuthResult) return tokens;
    final (idToken, accessToken, _) =
        tokens as (String, String?, GoogleSignInAccount);
    try {
      // Manual linking with a native ID token; requires "Allow
      // manual linking" in the Supabase dashboard (guide step).
      final response = await _auth.linkIdentityWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );
      final user = _toInfo(response.user);
      if (user == null) {
        return AuthFailure(
          tr('Linking Google did not complete. Please try again.'),
        );
      }
      unawaited(_ensureProfile(user));
      return AuthSuccess(user);
    } catch (e) {
      logAuthErrorDebug('linkGoogle', e);
      return mapAuthError(e);
    }
  }

  @override
  Future<AuthResult> unlinkGoogle() async {
    final user = _auth.currentUser;
    final identities = user?.identities ?? const <UserIdentity>[];
    UserIdentity? google;
    for (final identity in identities) {
      if (identity.provider == 'google') google = identity;
    }
    if (google == null) {
      return AuthInfo(tr('Google is not connected to this account.'));
    }
    if (identities.length < 2) {
      return AuthFailure(
        tr(
          'Google is your only sign-in method, so it cannot be removed. Add email and password first.',
        ),
      );
    }
    try {
      await _auth.unlinkIdentity(google);
      return AuthInfo(tr('Google has been disconnected from this account.'));
    } catch (e) {
      logAuthErrorDebug('unlinkGoogle', e);
      return mapAuthError(e);
    }
  }

  @override
  Future<ProfileDobStatus> profileDobStatus() async {
    final user = _auth.currentUser;
    if (user == null) return ProfileDobStatus.unknown;
    if (dateOfBirthFromIso(user.userMetadata?['date_of_birth']) != null) {
      return ProfileDobStatus.known;
    }
    try {
      final row = await _client
          .from('profiles')
          .select('date_of_birth')
          .eq('id', user.id)
          .maybeSingle();
      if (row == null) return ProfileDobStatus.unknown;
      return row['date_of_birth'] != null
          ? ProfileDobStatus.known
          : ProfileDobStatus.missing;
    } catch (_) {
      // Offline or migration 08 not applied: never lock the app.
      return ProfileDobStatus.unknown;
    }
  }

  @override
  Future<AuthResult> completeDateOfBirth(DateTime dateOfBirth) async {
    final error = validateDateOfBirth(dateOfBirth);
    if (error != null) return AuthFailure(error);
    final user = _auth.currentUser;
    if (user == null) {
      return AuthFailure(tr('Sign in first, then try again.'));
    }
    try {
      // Metadata first: it is what the gate reads on next launch,
      // and it works even before migration 08 is applied.
      await _auth.updateUser(
        UserAttributes(data: {'date_of_birth': dateOfBirthToIso(dateOfBirth)}),
      );
    } catch (e) {
      logAuthErrorDebug('completeDateOfBirth', e);
      return mapAuthError(e);
    }
    final info = _toInfo(_auth.currentUser);
    if (info != null) unawaited(_ensureProfile(info));
    return AuthInfo(tr('Thank you — your account is ready.'));
  }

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
        return AuthFailure(tr('Sign-in did not complete. Please try again.'));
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
      return AuthInfo(
        tr(
          'If that email needs verification, a new link is on its way. Check your inbox and spam folder.',
        ),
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
    return AuthInfo(
      tr(
        'If an account exists for that email, a password reset link is on its way. Check your inbox and spam folder.',
      ),
    );
  }

  @override
  Future<AuthResult> verifyCurrentPassword(String password) async {
    final email = _auth.currentUser?.email;
    if (email == null || email.isEmpty) {
      return AuthFailure(tr('Sign in again before changing your password.'));
    }
    try {
      // Re-authenticate with the current password. Same user, so
      // the session/owner does not change; a wrong password throws
      // invalid-credentials and nothing is modified.
      await _auth.signInWithPassword(email: email, password: password);
      return AuthInfo(tr('Current password verified.'));
    } catch (e) {
      logAuthErrorDebug('verifyCurrentPassword', e);
      final mapped = mapAuthError(e);
      // Phase 17: check the provider code, not the localized
      // message text (which changes with the app language).
      if (e is AuthException &&
          (e.code == 'invalid_credentials' || e.code == 'invalid_grant')) {
        return AuthFailure(
          tr('Your current password is incorrect. Nothing was changed.'),
        );
      }
      return mapped;
    }
  }

  @override
  Future<AuthResult> updatePassword(String newPassword) async {
    try {
      await _auth.updateUser(UserAttributes(password: newPassword));
      return AuthInfo(
        tr(
          'Your password has been updated. Other sessions may need to sign in again.',
        ),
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
        trTemplate(
          'Confirm the change from the email sent to {email}. Your current email stays active until you confirm.',
          {'email': newEmail},
        ),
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
      // Also clear the Google session so the account chooser
      // appears next time instead of silently reusing the account.
      if (AppConfig.googleSignInEnabled) {
        try {
          await _ensureGoogleInitialized();
          await GoogleSignIn.instance.signOut();
        } catch (_) {
          // Supabase sign-out already succeeded; ignore.
        }
      }
      return AuthInfo(
        tr('You have signed out. Your local data stays on this device.'),
      );
    } catch (e) {
      logAuthErrorDebug('signOut', e);
      return mapAuthError(e);
    }
  }

  /// Phase 10: real deletion via the delete-account Edge Function
  /// (service-role key stays server-side). On success the local
  /// session is cleared best-effort — the auth user no longer
  /// exists, so sign-out may fail and that is fine. Local cache
  /// clearing is the caller's job, only after this succeeds.
  @override
  Future<AuthResult> deleteAccount() async {
    if (_auth.currentUser == null) {
      return AuthFailure(
        tr('You are not signed in, so there is no account to delete.'),
      );
    }
    final result = await SupabaseAccountDeletionService.fromClient(_client)
        .deleteAccount();
    switch (result) {
      case DeletionFailure(:final message):
        return AuthFailure(message);
      case DeletionSuccess():
        try {
          await _auth.signOut();
        } catch (_) {
          // User already deleted server-side; session is gone.
        }
        if (AppConfig.googleSignInEnabled) {
          try {
            await _ensureGoogleInitialized();
            await GoogleSignIn.instance.signOut();
          } catch (_) {}
        }
        return AuthInfo(tr('Your account has been deleted.'));
    }
  }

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
      if (user.avatarUrl != null) 'avatar_url': user.avatarUrl,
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
  } else if (error is GoogleSignInException) {
    debugPrint(
      '[auth] $operation failed: googleCode=${error.code.name} '
      'description=${error.description}',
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
AuthFailure mapAuthError(Object error, {bool includeDebugCode = kDebugMode}) {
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
    return AuthFailure(
      tr(
        'No connection. Check your internet and try again — your local data is unaffected.',
      ),
    );
  }
  if (error is AuthSessionMissingException) {
    return AuthFailure(tr('Your session has expired. Please sign in again.'));
  }
  if (error is SocketException || error is TimeoutException) {
    return AuthFailure(
      tr(
        'No connection. Check your internet and try again — your local data is unaffected.',
      ),
    );
  }
  if (error is AuthException) {
    switch (error.code) {
      case 'invalid_credentials':
      case 'invalid_grant':
        return AuthFailure(
          tr(
            'That email and password do not match. Check both and try again, or reset your password.',
          ),
        );
      case 'email_not_confirmed':
        return AuthFailure(
          tr(
            'Please verify your email first — use the link we sent you, or resend it below.',
          ),
          emailNotConfirmed: true,
        );
      case 'weak_password':
        return AuthFailure(
          tr(
            'That password is too weak. Use at least 8 characters with a mix of letters and numbers.',
          ),
        );
      case 'same_password':
        return AuthFailure(
          tr('Your new password must be different from your current one.'),
        );
      case 'email_address_invalid':
        return AuthFailure(tr('Enter a valid email address.'));
      case 'validation_failed':
        // validation_failed covers several shapes; only the
        // redirect wording is configuration, the rest is input.
        // (A redirect URL missing from the dashboard allow-list is
        // normally ignored silently and falls back to the Site URL,
        // so this branch is defensive.)
        if (error.message.toLowerCase().contains('redirect')) {
          return AuthFailure(
            tr(
              'The sign-in link is not configured correctly. If you are testing a developer build, check the Redirect URLs in the Supabase dashboard.',
            ),
          );
        }
        if (error.message.toLowerCase().contains('email')) {
          return AuthFailure(tr('Enter a valid email address.'));
        }
        return AuthFailure(tr('Check the details you entered and try again.'));
      case 'email_address_not_authorized':
        // Built-in Supabase email only sends to organization team
        // members until custom SMTP is configured.
        return AuthFailure(
          tr(
            'We cannot send email to that address yet. While the app is in testing, sign up with an email that belongs to the project team, or set up custom email sending first.',
          ),
        );
      case 'signup_disabled':
        return AuthFailure(
          tr('New accounts are not open right now. Please try again later.'),
        );
      case 'email_provider_disabled':
        return AuthFailure(
          tr(
            'Email sign-up is not available right now. Please try again later.',
          ),
        );
      case 'phone_provider_disabled':
        return AuthFailure(
          tr(
            'Phone sign-in is not available right now. Please try again later.',
          ),
        );
      case 'captcha_failed':
        return AuthFailure(
          tr(
            'The security check could not be completed. Please try again in a moment.',
          ),
        );
      case 'user_banned':
        return AuthFailure(
          tr(
            'This account cannot sign in right now. If you think this is a mistake, please contact support.',
          ),
        );
      case 'provider_email_needs_verification':
        return AuthFailure(
          tr(
            'Please verify your email first — use the link we sent you, or resend it below.',
          ),
          emailNotConfirmed: true,
        );
      case 'manual_linking_disabled':
        return AuthFailure(
          tr(
            'Linking sign-in methods is not enabled yet. If you are testing a developer build, enable manual linking in the Supabase dashboard (docs/PHASE_4_SETUP.md).',
          ),
        );
      case 'identity_already_exists':
        return AuthFailure(
          tr(
            'If you already have an account, log in instead — or reset your password if you have forgotten it.',
          ),
        );
      case 'single_identity_not_deletable':
      case 'email_conflict_identity_not_deletable':
        return AuthFailure(
          tr('That sign-in method cannot be removed from this account.'),
        );
      case 'otp_expired':
      case 'invite_not_found':
      case 'flow_state_expired':
      case 'flow_state_not_found':
        return AuthFailure(
          tr(
            'That link has expired or was already used. Request a new one and try again.',
          ),
        );
      case 'user_not_found':
        // Same copy as invalid credentials — no enumeration.
        return AuthFailure(
          tr(
            'That email and password do not match. Check both and try again, or reset your password.',
          ),
        );
      case 'phone_exists':
        return AuthFailure(
          tr('If you already have an account, log in instead.'),
        );
      case 'unexpected_failure':
        return AuthFailure(
          tr(
            'The sign-in service is having trouble. Please try again in a few minutes.',
          ),
        );
      case 'over_email_send_rate_limit':
      case 'over_request_rate_limit':
      case 'over_sms_send_rate_limit':
        return AuthFailure(
          tr('Too many attempts for now. Wait a few minutes and try again.'),
        );
      case 'reauthentication_needed':
      case 'reauthentication_not_valid':
        return AuthFailure(
          tr(
            'For your security, sign out and sign in again, then retry this change.',
          ),
        );
      case 'session_expired':
      case 'session_not_found':
      case 'refresh_token_not_found':
      case 'refresh_token_already_used':
        return AuthFailure(
          tr('Your session has expired. Please sign in again.'),
        );
      case 'user_already_exists':
      case 'email_exists':
        // Neutral wording — do not confirm the account exists.
        return AuthFailure(
          tr(
            'If you already have an account, log in instead — or reset your password if you have forgotten it.',
          ),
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
      return AuthFailure(
        tr(
          'Sign-in is not configured correctly. If you are testing a developer build, check that SUPABASE_URL and the anon/publishable key come from the same Supabase project.',
        ),
      );
    }
    if (status == 429) {
      return AuthFailure(
        tr('Too many attempts for now. Wait a few minutes and try again.'),
      );
    }
    if (status != null && status >= 500) {
      return AuthFailure(
        tr(
          'The sign-in service is having trouble. Please try again in a few minutes.',
        ),
      );
    }
  }
  return AuthFailure(
    tr('Something went wrong. Please check your connection and try again.'),
  );
}

/// Map google_sign_in failures. Cancellation is silent; the common
/// developer misconfiguration (wrong SHA-1 / client ID, Android
/// error 10 DEVELOPER_ERROR) gets configuration wording instead of
/// blaming the connection.
AuthResult mapGoogleSignInError(GoogleSignInException error) {
  switch (error.code) {
    case GoogleSignInExceptionCode.canceled:
    case GoogleSignInExceptionCode.interrupted:
      return const AuthCancelled();
    case GoogleSignInExceptionCode.clientConfigurationError:
    case GoogleSignInExceptionCode.providerConfigurationError:
      return AuthFailure(
        tr(
          'Google sign-in is not configured correctly. If you are testing a developer build, check the Google client IDs, package name, and SHA-1 fingerprint (docs/PHASE_4_SETUP.md).',
        ),
      );
    case GoogleSignInExceptionCode.uiUnavailable:
      return AuthFailure(
        tr('Google sign-in is not available on this device right now.'),
      );
    case GoogleSignInExceptionCode.userMismatch:
    case GoogleSignInExceptionCode.unknownError:
      final description = (error.description ?? '').toLowerCase();
      if (description.contains('10') ||
          description.contains('developer_error') ||
          description.contains('configuration')) {
        return AuthFailure(
          tr(
            'Google sign-in is not configured correctly. If you are testing a developer build, check the Google client IDs, package name, and SHA-1 fingerprint (docs/PHASE_4_SETUP.md).',
          ),
        );
      }
      return AuthFailure(
        tr('Google sign-in did not complete. Please try again.'),
      );
  }
}
