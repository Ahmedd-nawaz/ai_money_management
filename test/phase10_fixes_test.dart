// Phase 10 fixes (Ahmed, 2026-12-27):
// 1. "Delete data on this device" soft-deleted cloud rows and the
//    data never came back — wipe must not tombstone; re-download.
// 2. Black screen on open — branded loading screen, both themes.
// 3. Change password verifies the old password first; Google-only
//    accounts hide Change email/password.
// 4. Delete account failed at khata_entries — FK-safe order pinned.
import 'dart:async';

import 'package:ai_money_management/app/theme.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/auth/auth_providers.dart';
import 'package:ai_money_management/features/auth/auth_screens.dart';
import 'package:ai_money_management/features/auth/auth_service.dart';
import 'package:ai_money_management/features/profile/account_deletion.dart';
import 'package:ai_money_management/features/profile/profile_screen.dart';
import 'package:ai_money_management/features/sync/sync_coordinator.dart';
import 'package:ai_money_management/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sync_test.dart' hide main;

class _FakeAuth implements AuthService {
  final _controller = StreamController<AuthUserInfo?>.broadcast();
  AuthUserInfo? _user;
  String correctPassword = 'old-password';
  int updateCalls = 0;

  void signIn(AuthUserInfo user) {
    _user = user;
    _controller.add(user);
  }

  void signOutUser() {
    _user = null;
    _controller.add(null);
  }

  @override
  bool get isConnected => true;
  @override
  AuthUserInfo? get currentUser => _user;
  @override
  Stream<AuthUserInfo?> get authStateChanges => Stream.multi((c) {
    c.add(_user);
    final sub = _controller.stream.listen(c.add);
    c.onCancel = sub.cancel;
  });
  @override
  Stream<void> get passwordRecoveryEvents => const Stream.empty();
  @override
  Future<AuthResult> verifyCurrentPassword(String password) async =>
      password == correctPassword
      ? const AuthInfo('verified')
      : const AuthFailure(
          'Your current password is incorrect. Nothing was changed.',
        );
  @override
  Future<AuthResult> updatePassword(String newPassword) async {
    updateCalls++;
    return const AuthInfo('updated');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

AuthUserInfo _user(List<String> providers) => AuthUserInfo(
  id: userId,
  email: 'ahmed@example.com',
  emailConfirmed: true,
  providers: providers,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('wipe local data (issue 1)', () {
    test(
      'signed-in wipe re-downloads cloud data, pushes no tombstones',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final guest = AppData(
          accounts: [cashAccount()],
          transactions: [expense()],
          budgets: [
            Budget(id: 'b1', category: 'Food & Dining', amountMinor: 500000),
          ],
          settings: const AppSettings(onboarded: true),
        );
        await LocalStore.save(prefs, guest);
        final remote = FakeRemoteStore();
        final auth = _FakeAuth();
        final container = ProviderContainer(
          overrides: [
            initialDataProvider.overrideWithValue(guest),
            sharedPreferencesProvider.overrideWithValue(prefs),
            authServiceProvider.overrideWithValue(auth),
            remoteStoreProvider.overrideWithValue(remote),
          ],
        );
        addTearDown(container.dispose);
        container.listen(syncCoordinatorProvider, (_, _) {});
        await Future<void>.delayed(const Duration(milliseconds: 50));
        auth.signIn(_user(const ['email']));
        await Future<void>.delayed(const Duration(milliseconds: 100));
        final coordinator = container.read(syncCoordinatorProvider);
        await coordinator.syncNow();
        expect(remote.transactions, hasLength(1));
        expect(remote.budgets, hasLength(1));
        final txId = remote.transactions.keys.single;

        // The bug: this used to soft-delete every cloud row.
        await coordinator.wipeLocalDataAndRedownload();
        expect(
          remote.transactions[txId]!['deleted_at'],
          isNull,
          reason: 'wipe must not tombstone cloud rows',
        );
        expect(remote.accounts.values.single['archived_at'], isNull);
        expect(remote.budgets.values.single['deleted_at'], isNull);
        // And the data is back on the device.
        expect(container.read(appDataProvider).transactions, hasLength(1));
        expect(container.read(appDataProvider).budgets, hasLength(1));

        // Sign out/in also returns it, still one row each.
        auth.signOutUser();
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(container.read(appDataProvider).transactions, isEmpty);
        auth.signIn(_user(const ['email']));
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await coordinator.syncNow();
        expect(container.read(appDataProvider).transactions, hasLength(1));
        expect(remote.transactions, hasLength(1));
      },
    );
  });

  group('loading screen (issue 2)', () {
    for (final dark in [false, true]) {
      testWidgets('branded, themed, spinner (${dark ? 'dark' : 'light'})', (
        tester,
      ) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: appLightTheme,
            darkTheme: appDarkTheme,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: const AppLoadingScreen(),
          ),
        );
        expect(find.text('AI Money Management'), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(scaffold.backgroundColor, isNull); // theme background
        final context = tester.element(find.byType(AppLoadingScreen));
        expect(
          Theme.of(context).scaffoldBackgroundColor,
          dark ? const Color(0xFF0B0D0F) : const Color(0xFFF5F6F8),
        );
      });
    }
  });

  group('change password + Google-only (issue 3)', () {
    test('provider classification', () {
      expect(_user(const ['google']).isGoogleOnly, isTrue);
      expect(_user(const ['email']).isGoogleOnly, isFalse);
      expect(_user(const ['email', 'google']).isGoogleOnly, isFalse);
      expect(_user(const []).isGoogleOnly, isFalse);
    });

    Future<void> pumpProfile(
      WidgetTester tester,
      List<String> providers,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final auth = _FakeAuth()..signIn(_user(providers));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialDataProvider.overrideWithValue(
              AppData(
                accounts: [cashAccount()],
                settings: const AppSettings(onboarded: true),
              ),
            ),
            sharedPreferencesProvider.overrideWithValue(prefs),
            authServiceProvider.overrideWithValue(auth),
          ],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Google-only hides Change email/password', (tester) async {
      await pumpProfile(tester, const ['google']);
      expect(find.text('Change email'), findsNothing);
      expect(find.text('Change password'), findsNothing);
      expect(find.text('Sign out'), findsOneWidget);
    });

    testWidgets('email+Google linked still shows both', (tester) async {
      await pumpProfile(tester, const ['email', 'google']);
      expect(find.text('Change email'), findsOneWidget);
      expect(find.text('Change password'), findsOneWidget);
    });

    testWidgets('old password must match before new fields appear', (
      tester,
    ) async {
      final auth = _FakeAuth()..signIn(_user(const ['email']));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [authServiceProvider.overrideWithValue(auth)],
          child: const MaterialApp(home: ChangePasswordScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('New password'), findsNothing);

      await tester.enterText(
        find.byType(TextFormField).first,
        'wrong-password',
      );
      await tester.tap(find.text('Verify current password'));
      await tester.pumpAndSettle();
      expect(find.text('New password'), findsNothing);
      expect(auth.updateCalls, 0);
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'old-password');
      await tester.tap(find.text('Verify current password'));
      await tester.pumpAndSettle();
      expect(find.text('New password'), findsOneWidget);
      expect(find.text('Confirm new password'), findsOneWidget);
    });
  });

  group('delete account order (issue 4)', () {
    test('children before parents, profiles last', () {
      int at(String t) => accountDeletionTableOrder.indexOf(t);
      expect(at('khata_entries'), lessThan(at('khata_people')));
      expect(at('khata_entries'), lessThan(at('transactions')));
      expect(at('khata_entries'), lessThan(at('accounts')));
      expect(at('goal_contributions'), lessThan(at('goals')));
      expect(at('bills'), lessThan(at('transactions')));
      expect(at('recurring_transactions'), lessThan(at('accounts')));
      expect(at('transactions'), lessThan(at('accounts')));
      expect(at('accounts'), lessThan(at('categories')));
      expect(accountDeletionTableOrder.last, 'profiles');
      expect(
        accountDeletionTableOrder.toSet(),
        hasLength(25),
      ); // +ai_usage (Phase 17)
    });
  });
}
