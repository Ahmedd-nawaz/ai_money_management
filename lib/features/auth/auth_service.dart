/// Authentication service boundary.
///
/// Phase 0 ships [NotConnectedAuthService]: every method reports that
/// the provider is not connected yet, so the UI can be honest instead
/// of faking a successful sign-in. A later phase adds a Supabase-backed
/// implementation (Google, phone OTP, email/password) behind this same
/// interface. Passwords are never stored by the app in any phase.
library;

sealed class AuthResult {
  const AuthResult();
}

class AuthNotConnected extends AuthResult {
  const AuthNotConnected(this.provider);

  /// Human-readable provider name, e.g. 'Google sign-in'.
  final String provider;

  String get message =>
      '$provider is not connected yet. In this Phase 0 build you can '
      'use the app in guest/manual mode — your data stays on this '
      'device. Accounts arrive with the Supabase phase.';
}

class AuthSuccess extends AuthResult {
  const AuthSuccess(this.userId);
  final String userId;
}

class AuthFailure extends AuthResult {
  const AuthFailure(this.message);
  final String message;
}

abstract interface class AuthService {
  Future<AuthResult> signInWithGoogle();
  Future<AuthResult> requestPhoneOtp(String phoneNumber);
  Future<AuthResult> verifyPhoneOtp(String phoneNumber, String code);
  Future<AuthResult> signInWithEmail(String email, String password);
  Future<AuthResult> signUpWithEmail(String email, String password);
  Future<AuthResult> sendPasswordReset(String email);
  Future<AuthResult> signOut();
  Future<AuthResult> deleteAccount();
}

/// Phase 0 implementation: nothing is connected, nothing is faked.
class NotConnectedAuthService implements AuthService {
  const NotConnectedAuthService();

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
  Future<AuthResult> signInWithEmail(String email, String password) async =>
      const AuthNotConnected('Email sign-in');

  @override
  Future<AuthResult> signUpWithEmail(String email, String password) async =>
      const AuthNotConnected('Email sign-up');

  @override
  Future<AuthResult> sendPasswordReset(String email) async =>
      const AuthNotConnected('Password reset email');

  @override
  Future<AuthResult> signOut() async =>
      const AuthNotConnected('Account sign-out');

  @override
  Future<AuthResult> deleteAccount() async =>
      const AuthNotConnected('Account deletion');
}
