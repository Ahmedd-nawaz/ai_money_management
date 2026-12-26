import 'dart:async';
import 'dart:io';

import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/app/config/app_config.dart';
import 'package:ai_money_management/app/theme.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/auth/auth_providers.dart';
import 'package:ai_money_management/features/auth/auth_screens.dart';
import 'package:ai_money_management/features/auth/auth_service.dart';
import 'package:ai_money_management/features/auth/auth_validation.dart';
import 'package:ai_money_management/features/auth/supabase_auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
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
      expect(AppConfig.googleSignInEnabled, isFalse);
    });

    test('Google client ID validation rejects placeholders', () {
      expect(
        AppConfig.isValidGoogleClientId(
          '1234567890-abcdefghijklmnop.apps.googleusercontent.com',
        ),
        isTrue,
      );
      expect(
        AppConfig.isValidGoogleClientId(
          'YOUR-WEB-CLIENT-ID.apps.googleusercontent.com',
        ),
        isFalse,
      );
      expect(AppConfig.isValidGoogleClientId(''), isFalse);
      expect(AppConfig.isValidGoogleClientId('not-a-client-id'), isFalse);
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

    test('configuration errors map to accurate copy, not connection', () {
      String msg(AuthException e) =>
          mapAuthError(e, includeDebugCode: false).message;
      expect(
        msg(const AuthException('x', code: 'email_address_not_authorized')),
        contains('project team'),
      );
      expect(
        msg(const AuthException('x', code: 'signup_disabled')),
        contains('New accounts are not open'),
      );
      expect(
        msg(const AuthException('x', code: 'email_provider_disabled')),
        contains('Email sign-up is not available'),
      );
      expect(
        msg(const AuthException('x', code: 'phone_provider_disabled')),
        contains('Phone sign-in is not available'),
      );
      expect(
        msg(const AuthException('x', code: 'captcha_failed')),
        contains('security check'),
      );
      expect(
        msg(const AuthException('x', code: 'user_banned')),
        contains('cannot sign in'),
      );
      expect(
        msg(const AuthException('Invalid API key', statusCode: '401')),
        contains('same Supabase project'),
      );
      expect(
        msg(
          const AuthException(
            'redirect_to is not allowed',
            code: 'validation_failed',
          ),
        ),
        contains('Redirect URLs'),
      );
      expect(
        msg(
          const AuthException(
            'Unable to validate email address: invalid format',
            code: 'validation_failed',
          ),
        ),
        contains('valid email'),
      );
      // None of these blame the user's connection.
      for (final code in [
        'email_address_not_authorized',
        'signup_disabled',
        'captcha_failed',
      ]) {
        expect(
          msg(AuthException('x', code: code)),
          isNot(contains('check your connection')),
        );
      }
    });

    test('debug code appended only when requested', () {
      const e = AuthException('x', code: 'captcha_failed');
      expect(
        mapAuthError(e, includeDebugCode: true).message,
        contains('(code: captcha_failed)'),
      );
      expect(
        mapAuthError(e, includeDebugCode: false).message,
        isNot(contains('code:')),
      );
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

  group('18+ age gate', () {
    final today = DateTime(2026, 12, 25);

    test('exactly 18 today passes', () {
      expect(validateDateOfBirth(DateTime(2008, 12, 25), today: today), isNull);
      expect(ageOn(DateTime(2008, 12, 25), today), 18);
    });

    test('turning 18 tomorrow is blocked', () {
      expect(
        validateDateOfBirth(DateTime(2008, 12, 26), today: today),
        'You must be 18 or older to create an account.',
      );
      expect(ageOn(DateTime(2008, 12, 26), today), 17);
    });

    test('leap-day birthday reached on Mar 1 in non-leap years', () {
      final dob = DateTime(2008, 2, 29);
      expect(ageOn(dob, DateTime(2026, 2, 28)), 17);
      expect(ageOn(dob, DateTime(2026, 3, 1)), 18);
      expect(
        validateDateOfBirth(dob, today: DateTime(2026, 2, 28)),
        contains('18 or older'),
      );
      expect(validateDateOfBirth(dob, today: DateTime(2026, 3, 1)), isNull);
    });

    test('missing, future, and implausible dates are rejected', () {
      expect(
        validateDateOfBirth(null, today: today),
        'Enter your date of birth',
      );
      expect(
        validateDateOfBirth(DateTime(2026, 12, 26), today: today),
        'Enter a valid date of birth',
      );
      expect(
        validateDateOfBirth(DateTime(1900, 1, 1), today: today),
        'Enter a valid date of birth',
      );
      expect(validateDateOfBirth(DateTime(1990, 6, 15), today: today), isNull);
    });

    test('ISO round-trip for storage', () {
      expect(dateOfBirthToIso(DateTime(1990, 6, 5)), '1990-06-05');
      expect(dateOfBirthFromIso('1990-06-05'), DateTime(1990, 6, 5));
      expect(dateOfBirthFromIso('not-a-date'), isNull);
      expect(dateOfBirthFromIso(null), isNull);
    });
  });

  group('required display name', () {
    test('empty and single-character names are rejected', () {
      expect(validateDisplayName(null), 'Enter your name');
      expect(validateDisplayName('   '), 'Enter your name');
      expect(validateDisplayName('A'), 'Enter your full name');
      expect(validateDisplayName('Ahmed'), isNull);
      expect(validateDisplayName('  Ahmed Nawaz  '), isNull);
    });
  });

  testWidgets('password eye toggle shows and hides the password', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    EditableText editable() =>
        tester.widget<EditableText>(find.byType(EditableText).last);
    expect(editable().obscureText, isTrue);
    expect(find.byTooltip('Show password'), findsOneWidget);

    await tester.tap(find.byTooltip('Show password'));
    await tester.pumpAndSettle();
    expect(editable().obscureText, isFalse);
    expect(find.byTooltip('Hide password'), findsOneWidget);

    await tester.tap(find.byTooltip('Hide password'));
    await tester.pumpAndSettle();
    expect(editable().obscureText, isTrue);
  });

  testWidgets('sign-up requires name and date of birth', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SignUpScreen())),
    );
    await tester.pumpAndSettle();

    expect(find.text('Name'), findsOneWidget);
    expect(find.text('Name (optional)'), findsNothing);
    expect(find.text('Date of birth'), findsOneWidget);

    final createButton = find.byType(FilledButton);
    await tester.scrollUntilVisible(
      createButton,
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(createButton);
    await tester.pumpAndSettle();

    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Enter your date of birth'), findsOneWidget);
  });

  group('Google sign-in (Phase 4)', () {
    test('cancellation is silent, misconfiguration is accurate', () {
      expect(
        mapGoogleSignInError(
          const GoogleSignInException(
            code: GoogleSignInExceptionCode.canceled,
          ),
        ),
        isA<AuthCancelled>(),
      );
      final failure = mapGoogleSignInError(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
          description: 'DEVELOPER_ERROR',
        ),
      );
      expect(failure, isA<AuthFailure>());
      expect(
        (failure as AuthFailure).message,
        contains('SHA-1'),
      );
      expect(failure.message, isNot(contains('connection')));
    });

    test('manual linking disabled maps to dashboard guidance', () {
      final failure = mapAuthError(
        const AuthException(
          'Manual linking is disabled',
          code: 'manual_linking_disabled',
        ),
        includeDebugCode: false,
      );
      expect(failure.message, contains('manual linking'));
    });

    test('DOB completion gate decision', () {
      // New Google account, no DOB anywhere: gate.
      expect(
        needsDateOfBirthCompletion(
          providers: const ['google'],
          metadataDateOfBirth: null,
          profileStatus: ProfileDobStatus.missing,
        ),
        isTrue,
      );
      // Linked email account with DOB on profile: no gate.
      expect(
        needsDateOfBirthCompletion(
          providers: const ['email', 'google'],
          metadataDateOfBirth: null,
          profileStatus: ProfileDobStatus.known,
        ),
        isFalse,
      );
      // DOB in metadata: no gate.
      expect(
        needsDateOfBirthCompletion(
          providers: const ['google'],
          metadataDateOfBirth: DateTime(1990, 6, 5),
          profileStatus: ProfileDobStatus.missing,
        ),
        isFalse,
      );
      // Unknown profile status never traps the user.
      expect(
        needsDateOfBirthCompletion(
          providers: const ['google'],
          metadataDateOfBirth: null,
          profileStatus: ProfileDobStatus.unknown,
        ),
        isFalse,
      );
      // Email-only users are never gated here.
      expect(
        needsDateOfBirthCompletion(
          providers: const ['email'],
          metadataDateOfBirth: null,
          profileStatus: ProfileDobStatus.missing,
        ),
        isFalse,
      );
    });
  });

  testWidgets('unconfigured Google button shows honest state', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final googleButton = find.text('Continue with Google');
    expect(googleButton, findsOneWidget);
    await tester.tap(googleButton);
    await tester.pumpAndSettle();
    expect(find.text('Google sign-in not connected yet'), findsOneWidget);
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
