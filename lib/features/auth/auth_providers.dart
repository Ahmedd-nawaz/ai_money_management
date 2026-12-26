/// Riverpod wiring for authentication (Phase 3).
///
/// main() initializes Supabase only when build-time configuration is
/// present, then overrides [authServiceProvider] with the real service.
/// In every other build (and in tests that do not override it) the app
/// uses [NotConnectedAuthService] and stays in honest guest mode.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_service.dart';

final authServiceProvider = Provider<AuthService>(
  (ref) => const NotConnectedAuthService(),
);

/// Signed-in user, or null in guest mode. Seeds with the restored
/// session so Profile is correct on first frame, then follows the
/// provider's auth-state stream (sign-in/out, token refresh, deep
/// link sign-in).
final authUserProvider = StreamProvider<AuthUserInfo?>((ref) async* {
  final service = ref.watch(authServiceProvider);
  yield service.currentUser;
  yield* service.authStateChanges;
});

/// Fires when a password-recovery deep link opens the app.
final passwordRecoveryProvider = StreamProvider<void>((ref) {
  return ref.watch(authServiceProvider).passwordRecoveryEvents;
});

/// One-time date-of-birth completion gate (Phase 4): true only for a
/// signed-in Google account with no known date of birth. Unknown
/// profile status (offline / migration 08 pending) never gates.
final dobCompletionProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authUserProvider).value;
  if (user == null) return false;
  if (!user.hasGoogle || user.dateOfBirth != null) return false;
  final status = await ref.read(authServiceProvider).profileDobStatus();
  return needsDateOfBirthCompletion(
    providers: user.providers,
    metadataDateOfBirth: user.dateOfBirth,
    profileStatus: status,
  );
});
