/// Authentication service boundary.
///
/// Phase 3 adds a Supabase-backed email/password implementation
/// (supabase_auth_service.dart) behind this interface, used only when
/// Supabase is configured at build time via --dart-define (see
/// lib/app/config/app_config.dart). Otherwise [NotConnectedAuthService]
/// keeps every flow honest instead of faking a successful sign-in, and
/// guest/manual mode stays fully working. Google sign-in (Phase 4)
/// activates with its own build-time client ID; phone OTP (Phase 5)
/// remains not-connected.
///
/// Passwords are handled only by Supabase Auth and are never stored,
/// logged, or persisted by the app in any phase.
library;

import '../../app/strings.dart';

/// The signed-in user, as much as the UI needs to know.
class AuthUserInfo {
  const AuthUserInfo({
    required this.id,
    required this.email,
    required this.emailConfirmed,
    this.displayName,
    this.dateOfBirth,
    this.providers = const [],
    this.avatarUrl,
  });

  final String id;
  final String email;
  final bool emailConfirmed;
  final String? displayName;

  /// Self-declared date of birth from sign-up (18+ age gate), when
  /// known. Sensitive: never log or display it.
  final DateTime? dateOfBirth;

  /// Linked identity providers, e.g. ['email', 'google'].
  final List<String> providers;

  final String? avatarUrl;

  bool get hasGoogle => providers.contains('google');

  /// True when an email/password credential exists (manual sign-up,
  /// possibly with Google linked later).
  bool get hasEmailPassword => providers.contains('email');

  /// Google sign-up with no email/password credential: Change
  /// email / Change password must be hidden (Ahmed, Phase 10 fix).
  /// Unknown/empty providers are NOT treated as Google-only, so a
  /// stale session never hides options from an email user.
  bool get isGoogleOnly => hasGoogle && !hasEmailPassword;
}

/// Whether the profiles row holds a date of birth. [unknown] means
/// the check could not run (offline, migration 08 not applied yet):
/// the app must not lock the user out on an unknown.
enum ProfileDobStatus { known, missing, unknown }

/// Pure decision for the one-time date-of-birth completion gate
/// (Phase 4): Google supplies no date of birth, so a signed-in user
/// with a Google identity and no known date of birth must complete
/// it once. Email-only users are never gated here (they declared it
/// at sign-up; a missing value for them means migration 08 timing,
/// not an unverified age), and an [ProfileDobStatus.unknown] check
/// never traps anyone.
bool needsDateOfBirthCompletion({
  required List<String> providers,
  required DateTime? metadataDateOfBirth,
  required ProfileDobStatus profileStatus,
}) {
  if (!providers.contains('google')) return false;
  if (metadataDateOfBirth != null) return false;
  return profileStatus == ProfileDobStatus.missing;
}

sealed class AuthResult {
  const AuthResult();
}

class AuthNotConnected extends AuthResult {
  const AuthNotConnected(this.provider);

  /// Human-readable provider name, e.g. 'Google sign-in'.
  final String provider;

  String get message => trTemplate(
    '{provider} is not connected yet. You can use the app in guest mode — your data stays on this device.',
    {'provider': tr(provider)},
  );
}

class AuthSuccess extends AuthResult {
  const AuthSuccess(this.user);

  final AuthUserInfo user;

  String get userId => user.id;
}

/// Sign-up accepted; the user must confirm via the verification email
/// before signing in. Also returned for an already-registered email so
/// the response never reveals whether an account exists.
class AuthConfirmationPending extends AuthResult {
  const AuthConfirmationPending(this.email);

  final String email;

  String get message => trTemplate(
    'Check {email} for a verification link, then come back and log in. If you already have an account, log in instead.',
    {'email': email},
  );
}

/// A neutral informational outcome (e.g. reset email requested). The
/// wording must not reveal whether an account exists.
class AuthInfo extends AuthResult {
  const AuthInfo(this.message);

  final String message;
}

/// The user dismissed a provider flow (e.g. closed the Google
/// account chooser). UI returns silently — no error dialog.
class AuthCancelled extends AuthResult {
  const AuthCancelled();
}

class AuthFailure extends AuthResult {
  const AuthFailure(this.message, {this.emailNotConfirmed = false});

  final String message;

  /// True when sign-in was blocked because the email is unverified, so
  /// the UI can offer to resend the verification email.
  final bool emailNotConfirmed;
}

abstract interface class AuthService {
  /// Whether a real provider backs this service.
  bool get isConnected;

  /// Currently signed-in user, or null (guest mode).
  AuthUserInfo? get currentUser;

  /// Emits the signed-in user (or null) on sign-in/out/session restore.
  Stream<AuthUserInfo?> get authStateChanges;

  /// Emits when a password-recovery deep link opens the app, so the UI
  /// can route to the set-new-password screen.
  Stream<void> get passwordRecoveryEvents;

  Future<AuthResult> signInWithGoogle();

  /// Link a Google identity to the signed-in account (manual
  /// linking; must be enabled in the Supabase dashboard).
  Future<AuthResult> linkGoogle();

  /// Remove the Google identity. Only offered when another identity
  /// remains, so the account can never lose its last sign-in method.
  Future<AuthResult> unlinkGoogle();

  /// Whether the profiles row already holds a date of birth.
  Future<ProfileDobStatus> profileDobStatus();

  /// Store the self-declared date of birth (18+ gate completion for
  /// Google accounts). Validates age before saving.
  Future<AuthResult> completeDateOfBirth(DateTime dateOfBirth);
  Future<AuthResult> requestPhoneOtp(String phoneNumber);
  Future<AuthResult> verifyPhoneOtp(String phoneNumber, String code);
  Future<AuthResult> signInWithEmail(String email, String password);

  /// [displayName] and [dateOfBirth] are required by the sign-up UI
  /// (name + 18+ age gate); they stay optional in the interface so
  /// other providers/flows are not forced to supply them.
  Future<AuthResult> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
    DateTime? dateOfBirth,
  });

  /// Resend the sign-up verification email.
  Future<AuthResult> resendVerificationEmail(String email);

  /// Request a password-reset email. Always reports the same neutral
  /// outcome whether or not the account exists.
  Future<AuthResult> sendPasswordReset(String email);

  /// Verify the signed-in user's CURRENT password before allowing
  /// a password change (Ahmed, Phase 10 fix). Success is
  /// [AuthSuccess]/[AuthInfo]; a wrong password is [AuthFailure]
  /// and nothing changes.
  Future<AuthResult> verifyCurrentPassword(String password);

  /// Set a new password (after a recovery link, or while signed in
  /// after [verifyCurrentPassword] succeeded).
  Future<AuthResult> updatePassword(String newPassword);

  /// Start an email change; confirmation goes to the new address.
  Future<AuthResult> changeEmail(String newEmail);

  Future<AuthResult> signOut();

  /// Account deletion (Phase 10) via the delete-account Edge
  /// Function; the service-role key stays server-side. Local cache
  /// clearing is the caller's job, only after this succeeds.
  Future<AuthResult> deleteAccount();
}

/// Guest-mode implementation: nothing connected, nothing faked.
class NotConnectedAuthService implements AuthService {
  const NotConnectedAuthService();

  @override
  bool get isConnected => false;

  @override
  AuthUserInfo? get currentUser => null;

  @override
  Stream<AuthUserInfo?> get authStateChanges => Stream.value(null);

  @override
  Stream<void> get passwordRecoveryEvents => const Stream.empty();

  @override
  Future<AuthResult> signInWithGoogle() async =>
      const AuthNotConnected('Google sign-in');

  @override
  Future<AuthResult> linkGoogle() async =>
      const AuthNotConnected('Google sign-in');

  @override
  Future<AuthResult> unlinkGoogle() async =>
      const AuthNotConnected('Google sign-in');

  @override
  Future<ProfileDobStatus> profileDobStatus() async => ProfileDobStatus.unknown;

  @override
  Future<AuthResult> completeDateOfBirth(DateTime dateOfBirth) async =>
      const AuthNotConnected('Account setup');

  @override
  Future<AuthResult> requestPhoneOtp(String phoneNumber) async =>
      const AuthNotConnected('Phone sign-in');

  @override
  Future<AuthResult> verifyPhoneOtp(String phoneNumber, String code) async =>
      const AuthNotConnected('Phone sign-in');

  @override
  Future<AuthResult> signInWithEmail(String email, String password) async =>
      const AuthNotConnected('Email sign-in');

  @override
  Future<AuthResult> signUpWithEmail(
    String email,
    String password, {
    String? displayName,
    DateTime? dateOfBirth,
  }) async => const AuthNotConnected('Email sign-up');

  @override
  Future<AuthResult> resendVerificationEmail(String email) async =>
      const AuthNotConnected('Verification email');

  @override
  Future<AuthResult> sendPasswordReset(String email) async =>
      const AuthNotConnected('Password reset email');

  @override
  Future<AuthResult> verifyCurrentPassword(String password) async =>
      const AuthNotConnected('Password change');

  @override
  Future<AuthResult> updatePassword(String newPassword) async =>
      const AuthNotConnected('Password change');

  @override
  Future<AuthResult> changeEmail(String newEmail) async =>
      const AuthNotConnected('Email change');

  @override
  Future<AuthResult> signOut() async =>
      const AuthNotConnected('Account sign-out');

  @override
  Future<AuthResult> deleteAccount() async =>
      const AuthNotConnected('Account deletion');
}
