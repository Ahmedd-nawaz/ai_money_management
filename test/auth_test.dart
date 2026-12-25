import 'dart:async';
import 'dart:io';

import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/app/config/app_config.dart';
import 'package:ai_money_management/app/theme.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/auth/auth_providers.dart';
import 'package:ai_money_management/features/auth/auth_service.dart';
import 'package:ai_money_management/features/auth/supabase_auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('Supabase config validation', () {
    test('accepts a plausible https URL and key', () {
      expect(
        AppConfig.isValidSupabaseConfig(
          'https://abcdefghijklmnopqrst.supabase.co',
          'sb_publishable_1234567890abcdefghij',
        ),
        isTrue,
      );
    });

    test('rejects empty, placeholder, http, and secret-key values', () {
      expect(AppConfig.isValidSupabaseConfig('', ''), isFalse);
      expect(
        AppConfig.isValidSupabaseConfig(
          'https://YOUR-PROJECT-REF.supabase.co',
          'YOUR-ANON-OR-PUBLISHABLE-KEY',
        ),
        isFalse,
      );
      expect(
        AppConfig.isValidSupabaseConfig(
          'http://abcdefghijklmnopqrst.supabase.co',
          'sb_publishable_1234567890abcdefghij',
        ),
        isFalse,
      );
      expect(
        AppConfig.isValidSupabaseConfig(
          'https://abcdefghijklmnopqrst.supabase.co',
          'sb_secret_1234567890abcdefghijklmnop',
        ),
        isFalse,
      );
    });

    test('unconfigured build stays in guest mode', () {
      // Tests run without --dart-define, so this must be false here.
      expect(AppConfig.isSupabaseConfigured, isFalse);
      expect(AppConfig.emailAuthEnabled, isFalse);
    });
  });

  group('light secondary color (option B)', () {
    test('is #666E77 and dark secondary is unchanged', () {
      expect(AppColors.lightSecondary, const Color(0xFF666E77));
      expect(AppColors.darkSecondary, const Color(0xFF929AA3));
    });
  });

  group('auth error mapping', () {
    test('invalid credentials are generic and non-enumerating', () {
      final failure = mapAuthError(
        const AuthException(
          'Invalid login credentials',
          code: 'invalid_credentials',
        ),
      );
      expect(failure.message, contains('do not match'));
      expect(failure.message, isNot(contains('not found')));
      expect(failure.emailNotConfirmed, isFalse);
    });

    test('email not confirmed flags the resend path', () {
      final failure = mapAuthError(
        const AuthException('Email not confirmed', code: 'email_not_confirmed'),
      );
      expect(failure.emailNotConfirmed, isTrue);
      expect(failure.message, contains('verify your email'));
    });

    test('weak password, rate limit, reauth, and network map calmly', () {
      expect(
        mapAuthError(const AuthException('weak', code: 'weak_password'))
            .message,
        contains('too weak'),
      );
      expect(
        mapAuthError(
          const AuthException('slow down', code: 'over_email_send_rate_limit'),
        ).message,
        contains('Too many attempts'),
      );
      expect(
        mapAuthError(
          const AuthException('reauth', code: 'reauthentication_needed'),
        ).message,
        contains('sign in again'),
      );
      expect(
        mapAuthError(const SocketException('offline')).message,
        contains('No connection'),
      );
    });

    test('existing-account errors never confirm the account exists', () {
      final failure = mapAuthError(
        const AuthException('exists', code: 'user_already_exists'),
      );
      expect(failure.message, contains('If you already have an account'));
    });
  });

  group('auth state with a fake service', () {
    test('provider seeds current user and follows sign-out', () async {
      final fake = _FakeAuthService();
      final container = ProviderContainer(
        overrides: [authServiceProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);

      final seen = <String?>[];
      final sub = container.listen(authUserProvider, (previous, next) {
        seen.add(next.value?.email);
      }, fireImmediately: true);
      addTearDown(sub.close);

      await Future<void>.delayed(Duration.zero);
      fake.signOutFake();
      await Future<void>.delayed(Duration.zero);

      expect(seen, contains('ahmed@example.com'));
      expect(seen.last, isNull);
    });
  });

  testWidgets('unconfigured build shows honest guest/not-connected state', (
    tester,
  ) async {
    final data = AppData.initial().copyWith(
      settings: const AppSettings(onboarded: true),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialDataProvider.overrideWithValue(data),
          sharedPreferencesProvider.overrideWithValue(null),
        ],
        child: const MoneyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Guest mode'), findsOneWidget);

    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'ahmed@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle();

    expect(find.text('Email sign-in not connected yet'), findsOneWidget);
  });
}

class _FakeAuthService implements AuthService {
  final _controller = StreamController<AuthUserInfo?>.broadcast();
  AuthUserInfo? _user = const AuthUserInfo(
    id: 'user-1',
    email: 'ahmed@example.com',
    emailConfirmed: true,
  );

  void signOutFake() {
    _user = null;
    _controller.add(null);
  }

  @override
  bool get isConnected => true;

  @override
  AuthUserInfo? get currentUser => _user;

  @override
  Stream<AuthUserInfo?> get authStateChanges => _controller.stream;

  @override
  Stream<void> get passwordRecoveryEvents => const Stream.empty();

  @override
  Future<AuthResult> signOut() async {
    signOutFake();
    return const AuthInfo('Signed out');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
