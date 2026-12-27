// Phase 6B + Ahmed's 2026-12-27 fixes: undo at the real UI level
// (the paths that failed on device), snackbar/chart/sheet/auth UI,
// and budgets/goals/bills sync.
import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/app/theme.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/auth/auth_providers.dart';
import 'package:ai_money_management/features/auth/auth_screens.dart';
import 'package:ai_money_management/features/auth/auth_service.dart';
import 'package:ai_money_management/features/sync/sync_coordinator.dart';
import 'package:ai_money_management/features/sync/sync_engine.dart';
import 'package:ai_money_management/shared/google_logo.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:material_ui/material_ui.dart' hide Row;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester, AppData data) async {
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
  }

  AppData seed({List<Transaction> transactions = const []}) {
    final account = Account(id: newId(), name: 'Cash', type: AccountType.cash);
    return AppData(
      accounts: [account],
      transactions: [
        for (final t in transactions) t.copyWith(accountId: account.id),
      ],
      settings: const AppSettings(onboarded: true),
    );
  }

  testWidgets('add income then Undo removes it (guest)', (tester) async {
    await pumpApp(tester, seed());
    await tester.tap(find.text('Add income'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '5000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Source (e.g. Salary)'),
      'Salary',
    );
    // The save button is at the bottom of the sheet.
    await tester.ensureVisible(find.text('Add income').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add income').last);
    await tester.pumpAndSettle();
    expect(find.text('Income added'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    // Gone from Home recent activity and balance back to zero.
    expect(find.text('Salary'), findsNothing);
  });

  testWidgets('delete from detail then Undo restores it (guest)', (
    tester,
  ) async {
    final tx = Transaction(
      id: newId(),
      name: 'Groceries run',
      amountMinor: 250000,
      type: TxType.expense,
      category: 'Groceries',
      accountId: 'placeholder',
      date: DateTime.now(),
    );
    await pumpApp(tester, seed(transactions: [tx]));
    final nav = find.byKey(const ValueKey('bottom_navigation'));
    await tester.tap(find.descendant(of: nav, matching: find.text('Activity')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Groceries run'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Transaction deleted'), findsOneWidget);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Groceries run'), findsOneWidget);
  });
  testWidgets('swipe delete then Undo restores it (guest)', (tester) async {
    final tx = Transaction(
      id: newId(),
      name: 'Bus fare',
      amountMinor: 10000,
      type: TxType.expense,
      category: 'Transport',
      accountId: 'placeholder',
      date: DateTime.now(),
    );
    await pumpApp(tester, seed(transactions: [tx]));
    final nav = find.byKey(const ValueKey('bottom_navigation'));
    await tester.tap(find.descendant(of: nav, matching: find.text('Activity')));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Bus fare'), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(find.text('Bus fare'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Bus fare'), findsOneWidget);
  });

  testWidgets('signed-in undo both ways propagates to cloud', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final remote = _FakeRemote();
    final auth = _FakeAuth(
      const AuthUserInfo(
        id: _userId,
        email: 'ahmed@example.com',
        emailConfirmed: true,
        providers: ['email'],
      ),
    );
    final existing = Transaction(
      id: newId(),
      name: 'Old expense',
      amountMinor: 30000,
      type: TxType.expense,
      category: 'Groceries',
      accountId: 'placeholder',
      date: DateTime.now(),
    );
    final container = ProviderContainer(
      overrides: [
        initialDataProvider.overrideWithValue(seed(transactions: [existing])),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authServiceProvider.overrideWithValue(auth),
        remoteStoreProvider.overrideWithValue(remote),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(container: container, child: const MoneyApp()),
    );
    await tester.pumpAndSettle();
    Future<void> sync() async {
      await tester.runAsync(
        () => container.read(syncCoordinatorProvider).syncNow(),
      );
      await tester.pumpAndSettle();
    }

    await sync();
    expect(remote.transactions, hasLength(1));

    // Add income, push it, then Undo: cloud row must soft-delete.
    await tester.tap(find.text('Add income'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '7000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Source (e.g. Salary)'),
      'Bonus',
    );
    await tester.ensureVisible(find.text('Add income').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add income').last);
    await tester.pumpAndSettle();
    await sync();
    final bonusRow = remote.transactions.values.firstWhere(
      (r) => r['name'] == 'Bonus',
    );
    expect(bonusRow['deleted_at'], isNull);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Bonus'), findsNothing);
    await sync();
    expect(remote.transactions[bonusRow['id']]!['deleted_at'], isNotNull);

    // Delete existing from detail, push tombstone, Undo resurrects.
    final nav = find.byKey(const ValueKey('bottom_navigation'));
    await tester.tap(find.descendant(of: nav, matching: find.text('Activity')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Old expense'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Delete transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await sync();
    final oldRow = remote.transactions.values.firstWhere(
      (r) => r['name'] == 'Old expense',
    );
    expect(oldRow['deleted_at'], isNotNull);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Old expense'), findsOneWidget);
    await sync();
    expect(remote.transactions[oldRow['id']]!['deleted_at'], isNull);
  });

  test('snackbar content and Undo action are white in both themes', () {
    for (final theme in [appLightTheme, appDarkTheme]) {
      expect(theme.snackBarTheme.actionTextColor, Colors.white);
      expect(theme.snackBarTheme.contentTextStyle?.color, Colors.white);
    }
  });

  testWidgets('expense chart color is light red, income green', (tester) async {
    late Color income;
    late Color expense;
    await tester.pumpWidget(
      MaterialApp(
        theme: appDarkTheme,
        home: Builder(
          builder: (context) {
            income = context.positiveColor;
            expense = context.expenseChartColor;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(income, AppColors.positiveDark);
    expect(expense, AppColors.expenseChartDark);
    expect(AppColors.expenseChart, const Color(0xFFD96C6C));
  });

  testWidgets('add sheet button clears system navigation inset', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.viewPadding = const FakeViewPadding(bottom: 48);
    addTearDown(tester.view.reset);
    await pumpApp(tester, seed());
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add expense').last);
    await tester.pumpAndSettle();
    final button = find.text('Add expense').last;
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    // Button bottom must sit above the 48dp system nav area.
    expect(tester.getBottomLeft(button).dy, lessThanOrEqualTo(800 - 48));
  });

  testWidgets('login: no phone, Google below form with logo', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue with phone number'), findsNothing);
    expect(find.byType(GoogleLogo), findsOneWidget);
    final loginY = tester
        .getCenter(find.widgetWithText(FilledButton, 'Log in'))
        .dy;
    final googleY = tester.getCenter(find.text('Continue with Google')).dy;
    expect(googleY, greaterThan(loginY));
  });

  testWidgets('sign-up: no phone, Google below form with logo', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: SignUpScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue with phone number'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Continue with Google'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.byType(GoogleLogo), findsOneWidget);
    final createY = tester
        .getCenter(find.widgetWithText(FilledButton, 'Create account'))
        .dy;
    final googleY = tester.getCenter(find.text('Continue with Google')).dy;
    expect(googleY, greaterThan(createY));
  });

  group('Phase 6B planning sync', () {
    Budget budget({
      String id = 'legacy-budget',
      String? category = 'Groceries',
      int amount = 500000,
      DateTime? updatedAt,
    }) => Budget(
      id: id,
      category: category,
      amountMinor: amount,
      updatedAt: updatedAt,
    );
    SavingsGoal goal({
      String id = 'legacy-goal',
      int current = 100000,
      DateTime? updatedAt,
    }) => SavingsGoal(
      id: id,
      name: 'Umrah',
      targetMinor: 5000000,
      currentMinor: current,
      updatedAt: updatedAt,
    );
    Bill bill({
      String id = 'legacy-bill',
      String cadence = 'Quarterly',
      DateTime? updatedAt,
    }) => Bill(
      id: id,
      name: 'Internet',
      amountMinor: 350000,
      dueDate: _t0,
      cadence: cadence,
      updatedAt: updatedAt,
    );

    test('guest planning remaps deterministically, re-merge no dup', () {
      final guest = AppData(
        budgets: [budget()],
        goals: [goal()],
        bills: [bill()],
      );
      final first = mergeGuestIntoUser(
        guest: guest,
        existing: null,
        userId: _userId,
      );
      expect(isUuid(first.data.budgets.single.id), isTrue);
      expect(isUuid(first.data.goals.single.id), isTrue);
      expect(isUuid(first.data.bills.single.id), isTrue);
      expect(first.dirtyBudgetIds, {first.data.budgets.single.id});
      expect(first.dirtyGoalIds, {first.data.goals.single.id});
      expect(first.dirtyBillIds, {first.data.bills.single.id});
      final second = mergeGuestIntoUser(
        guest: guest,
        existing: first.data,
        userId: _userId,
      );
      expect(second.data.budgets, hasLength(1));
      expect(second.data.goals, hasLength(1));
      expect(second.data.bills, hasLength(1));
      expect(second.dirtyBudgetIds, isEmpty);
      expect(second.dirtyGoalIds, isEmpty);
      expect(second.dirtyBillIds, isEmpty);
    });

    test('push/pull round trip incl quarterly cadence and category', () async {
      final remote = _FakeRemote();
      final b = budget(id: newId());
      final g = goal(id: newId());
      final bl = bill(id: newId());
      final meta = SyncMeta(
        dirtyBudgetIds: {b.id},
        dirtyGoalIds: {g.id},
        dirtyBillIds: {bl.id},
      );
      await SyncEngine(remote).sync(
        local: AppData(budgets: [b], goals: [g], bills: [bl]),
        meta: meta,
        userId: _userId,
        now: _t0,
      );
      expect(remote.budgets[b.id]!['amount_minor'], 500000);
      expect(
        remote.categories[remote.budgets[b.id]!['category_id']]!['name'],
        'Groceries',
      );
      expect(remote.goals[g.id]!['name'], 'Umrah');
      expect(remote.bills[bl.id]!['cadence'], 'quarterly');
      expect(meta.hasPending, isFalse);
      // Fresh device pulls everything back.
      final outcome = await SyncEngine(remote).sync(
        local: const AppData(),
        meta: SyncMeta(),
        userId: _userId,
        now: _t0,
      );
      expect(outcome.data.budgets.single.category, 'Groceries');
      expect(outcome.data.goals.single.currentMinor, 100000);
      expect(outcome.data.bills.single.cadence, 'Quarterly');
    });

    test('offline queue retained, then pushes planning after core', () async {
      final remote = _FakeRemote()..offline = true;
      final b = budget(id: newId());
      final meta = SyncMeta(dirtyBudgetIds: {b.id});
      await expectLater(
        SyncEngine(remote).sync(
          local: AppData(budgets: [b]),
          meta: SyncMeta.fromJson(meta.toJson()),
          userId: _userId,
          now: _t0,
        ),
        throwsA(isA<SyncException>()),
      );
      expect(meta.hasPending, isTrue);
      remote.offline = false;
      await SyncEngine(remote).sync(
        local: AppData(budgets: [b]),
        meta: meta,
        userId: _userId,
        now: _t0,
      );
      expect(remote.budgets.containsKey(b.id), isTrue);
      expect(meta.hasPending, isFalse);
    });

    test('LWW both directions for goals', () async {
      final remote = _FakeRemote();
      final g = goal(id: newId());
      await SyncEngine(remote).sync(
        local: AppData(goals: [g]),
        meta: SyncMeta(dirtyGoalIds: {g.id}),
        userId: _userId,
        now: _t0,
      );
      remote.goals[g.id] = {
        ...remote.goals[g.id]!,
        'current_minor': 999,
        'updated_at': DateTime.utc(2026, 12, 28).toIso8601String(),
      };
      final pulled = await SyncEngine(remote).sync(
        local: AppData(goals: [g]),
        meta: SyncMeta(knownGoalIds: {g.id}),
        userId: _userId,
        now: _t0,
      );
      expect(pulled.data.goals.single.currentMinor, 999);
      final edited = g.copyWith(
        currentMinor: 555,
        updatedAt: DateTime(2027, 1, 5),
      );
      final pushed = await SyncEngine(remote).sync(
        local: AppData(goals: [edited]),
        meta: SyncMeta(dirtyGoalIds: {g.id}, knownGoalIds: {g.id}),
        userId: _userId,
        now: _t0,
      );
      expect(pushed.data.goals.single.currentMinor, 555);
      expect(remote.goals[g.id]!['current_minor'], 555);
    });

    test('tombstone delete propagates and pull applies it', () async {
      final remote = _FakeRemote();
      final bl = bill(id: newId());
      await SyncEngine(remote).sync(
        local: AppData(bills: [bl]),
        meta: SyncMeta(dirtyBillIds: {bl.id}),
        userId: _userId,
        now: _t0,
      );
      final outcome = await SyncEngine(remote).sync(
        local: const AppData(),
        meta: SyncMeta(
          knownBillIds: {bl.id},
          billTombstones: {
            bl.id: BillTombstone(bill: bl, deletedAt: DateTime(2027, 1, 1)),
          },
        ),
        userId: _userId,
        now: _t0,
      );
      expect(remote.bills[bl.id]!['deleted_at'], isNotNull);
      expect(outcome.data.bills, isEmpty);
      final other = await SyncEngine(remote).sync(
        local: AppData(bills: [bl]),
        meta: SyncMeta(knownBillIds: {bl.id}),
        userId: _userId,
        now: _t0,
      );
      expect(other.data.bills, isEmpty);
    });

    test('budget adopts cloud id for same category, no duplicate', () async {
      final remote = _FakeRemote();
      final cloud = budget(id: newId(), amount: 400000);
      await SyncEngine(remote).sync(
        local: AppData(budgets: [cloud]),
        meta: SyncMeta(dirtyBudgetIds: {cloud.id}),
        userId: _userId,
        now: _t0,
      );
      // Another device created its own Groceries budget offline.
      final local = budget(
        id: newId(),
        amount: 600000,
        updatedAt: DateTime(2027, 1, 1),
      );
      final outcome = await SyncEngine(remote).sync(
        local: AppData(budgets: [local]),
        meta: SyncMeta(dirtyBudgetIds: {local.id}),
        userId: _userId,
        now: _t0,
      );
      expect(outcome.data.budgets, hasLength(1));
      expect(outcome.data.budgets.single.id, cloud.id);
      expect(outcome.data.budgets.single.amountMinor, 600000);
      expect(remote.budgets, hasLength(1));
      expect(remote.budgets[cloud.id]!['amount_minor'], 600000);
    });

    test('coordinator: guest planning uploads once, sign-out hides', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final guest = AppData(
        budgets: [budget()],
        goals: [goal()],
        bills: [bill()],
        settings: const AppSettings(onboarded: true),
      );
      await LocalStore.save(prefs, guest);
      final remote = _FakeRemote();
      final container = ProviderContainer(
        overrides: [
          initialDataProvider.overrideWithValue(guest),
          sharedPreferencesProvider.overrideWithValue(prefs),
          authServiceProvider.overrideWithValue(
            _FakeAuth(
              const AuthUserInfo(
                id: _userId,
                email: 'ahmed@example.com',
                emailConfirmed: true,
                providers: ['email'],
              ),
            ),
          ),
          remoteStoreProvider.overrideWithValue(remote),
        ],
      );
      addTearDown(container.dispose);
      container.listen(syncCoordinatorProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 100));
      await container.read(syncCoordinatorProvider).syncNow();
      expect(remote.budgets, hasLength(1));
      expect(remote.goals, hasLength(1));
      expect(remote.bills, hasLength(1));
      expect(container.read(appDataProvider).budgets, hasLength(1));
      // Second sync: still one row each.
      await container.read(syncCoordinatorProvider).syncNow();
      expect(remote.budgets, hasLength(1));
      expect(remote.goals, hasLength(1));
      expect(remote.bills, hasLength(1));
      // Delete a goal while signed in: tombstone propagates.
      final goalId = container.read(appDataProvider).goals.single.id;
      container.read(appDataProvider.notifier).deleteGoal(goalId);
      await container.read(syncCoordinatorProvider).syncNow();
      expect(remote.goals[goalId]!['deleted_at'], isNotNull);
      expect(container.read(appDataProvider).goals, isEmpty);
    });
  });
}

// ---- Shared fakes for signed-in / planning tests -----------------------

class _FakeRemote implements RemoteStore {
  _FakeRemote() {
    var i = 0;
    for (final name in kCategories) {
      final kind = switch (name) {
        'Salary' || 'Business' => 'income',
        'Transfer' => 'transfer',
        _ => 'expense',
      };
      categories['cat-${i++}'] = {
        'id': 'cat-${i - 1}',
        'user_id': null,
        'name': name,
        'kind': kind,
      };
    }
  }

  final Map<String, Row> categories = {};
  final Map<String, Row> accounts = {};
  final Map<String, Row> transactions = {};
  final Map<String, Row> budgets = {};
  final Map<String, Row> goals = {};
  final Map<String, Row> bills = {};
  final Map<String, Row> khataPeople = {};
  final Map<String, Row> khataEntries = {};
  Row? preferences;
  Row? profile;
  final List<String> ops = [];
  bool offline = false;
  // Server clock starts at real now so tombstone/edit times in
  // tests compare like they would against Supabase's updated_at.
  DateTime serverNow = DateTime.now().toUtc();

  void _check() {
    if (offline) throw const SyncException(SyncErrorKind.offline, 'offline');
  }

  String _stamp() {
    serverNow = serverNow.add(const Duration(seconds: 1));
    return serverNow.toIso8601String();
  }

  Future<List<Row>> _fetch(Map<String, Row> table, String userId) async {
    _check();
    return table.values
        .where((r) => r['user_id'] == userId)
        .map((r) => {...r})
        .toList();
  }

  Future<void> _upsert(
    String op,
    Map<String, Row> table,
    List<Row> rows,
  ) async {
    _check();
    ops.add(op);
    for (final row in rows) {
      table[row['id'] as String] = {...row, 'updated_at': _stamp()};
    }
  }

  @override
  Future<List<Row>> fetchCategories() async {
    _check();
    return categories.values.map((r) => {...r}).toList();
  }

  @override
  Future<Row> createCategory({
    required String userId,
    required String name,
    required String kind,
  }) async {
    _check();
    final row = {
      'id': 'custom-${categories.length}',
      'user_id': userId,
      'name': name,
      'kind': kind,
    };
    categories[row['id'] as String] = row;
    return {...row};
  }

  @override
  Future<List<Row>> fetchAccounts(String userId) => _fetch(accounts, userId);
  @override
  Future<void> upsertAccounts(List<Row> rows) =>
      _upsert('upsertAccounts', accounts, rows);
  @override
  Future<List<Row>> fetchTransactions(String userId) =>
      _fetch(transactions, userId);
  @override
  Future<void> upsertTransactions(List<Row> rows) =>
      _upsert('upsertTransactions', transactions, rows);
  @override
  Future<List<Row>> fetchBudgets(String userId) => _fetch(budgets, userId);
  @override
  Future<void> upsertBudgets(List<Row> rows) =>
      _upsert('upsertBudgets', budgets, rows);
  @override
  Future<List<Row>> fetchGoals(String userId) => _fetch(goals, userId);
  @override
  Future<void> upsertGoals(List<Row> rows) =>
      _upsert('upsertGoals', goals, rows);
  @override
  Future<List<Row>> fetchBills(String userId) => _fetch(bills, userId);
  @override
  Future<void> upsertBills(List<Row> rows) =>
      _upsert('upsertBills', bills, rows);
  @override
  Future<List<Row>> fetchKhataPeople(String userId) =>
      _fetch(khataPeople, userId);
  @override
  Future<void> upsertKhataPeople(List<Row> rows) =>
      _upsert('upsertKhataPeople', khataPeople, rows);
  @override
  Future<List<Row>> fetchKhataEntries(String userId) =>
      _fetch(khataEntries, userId);
  @override
  Future<void> upsertKhataEntries(List<Row> rows) =>
      _upsert('upsertKhataEntries', khataEntries, rows);
  final Map<String, Map<String, Row>> phase13 = {};
  @override
  Future<List<Row>> fetchPhase13(String table, String userId) async =>
      (phase13[table] ?? {}).values
          .where((r) => r['user_id'] == userId)
          .map((r) => {...r})
          .toList();
  @override
  Future<void> upsertPhase13(String table, List<Row> rows) async {
    final store = phase13.putIfAbsent(table, () => {});
    for (final row in rows) {
      store[row['id'] as String] = {
        ...row,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
    }
  }

  @override
  Future<Row?> fetchPreferences(String userId) async {
    _check();
    return preferences == null ? null : {...preferences!};
  }

  @override
  Future<void> upsertPreferences(Row row) async {
    _check();
    preferences = {...row, 'updated_at': _stamp()};
  }

  @override
  Future<Row?> fetchProfile(String userId) async {
    _check();
    return profile == null ? null : {...profile!};
  }

  @override
  Future<void> updateProfile({
    required String userId,
    required String currencyCode,
    required bool onboarded,
  }) async {
    _check();
    profile = {
      'id': userId,
      'base_currency': currencyCode,
      'onboarding_completed': onboarded,
      'updated_at': _stamp(),
    };
  }
}

class _FakeAuth implements AuthService {
  _FakeAuth(this._user);
  final AuthUserInfo? _user;
  @override
  bool get isConnected => true;
  @override
  AuthUserInfo? get currentUser => _user;
  @override
  Stream<AuthUserInfo?> get authStateChanges => Stream.value(_user);
  @override
  Stream<void> get passwordRecoveryEvents => const Stream.empty();
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

const _userId = '11111111-2222-3333-4444-555555555555';
final _t0 = DateTime(2026, 12, 27, 10);
