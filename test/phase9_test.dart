// Phase 9: sync graceful degradation (migration 09 missing must
// not block core sync), AI chat auto-add + udhar direction, and
// Udhar Khata (balance math, linked transactions, reports
// exclusion, guest merge, sync round-trip, migration-missing).
import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/calculations.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/gemini_service.dart';
import 'package:ai_money_management/features/ai/voice_input.dart';
import 'package:ai_money_management/features/insights/ai_assistant_service.dart';
import 'package:ai_money_management/features/sync/sync_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Row;
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRemote implements RemoteStore {
  _FakeRemote() {
    var i = 0;
    for (final name in [...kCategories, kUdharCategory]) {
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

  /// Simulates migration 09 not applied (deleted_at missing).
  bool planningSchemaMissing = false;

  /// Simulates migration 10 not applied (khata tables missing).
  bool khataSchemaMissing = false;

  DateTime serverNow = DateTime.now().toUtc();

  String _stamp() {
    serverNow = serverNow.add(const Duration(seconds: 1));
    return serverNow.toIso8601String();
  }

  Future<List<Row>> _fetch(Map<String, Row> table, String userId) async => table
      .values
      .where((r) => r['user_id'] == userId)
      .map((r) => {...r})
      .toList();

  Future<void> _upsert(Map<String, Row> table, List<Row> rows) async {
    for (final row in rows) {
      table[row['id'] as String] = {...row, 'updated_at': _stamp()};
    }
  }

  void _planningCheck() {
    if (planningSchemaMissing) {
      throw const SyncException(
        SyncErrorKind.schema,
        'column budgets.deleted_at does not exist',
        code: '42703',
      );
    }
  }

  void _khataCheck() {
    if (khataSchemaMissing) {
      throw const SyncException(
        SyncErrorKind.schema,
        'relation khata_people does not exist',
        code: '42P01',
      );
    }
  }

  @override
  Future<List<Row>> fetchCategories() async =>
      categories.values.map((r) => {...r}).toList();
  @override
  Future<Row> createCategory({
    required String userId,
    required String name,
    required String kind,
  }) async {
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
  Future<void> upsertAccounts(List<Row> rows) => _upsert(accounts, rows);
  @override
  Future<List<Row>> fetchTransactions(String userId) =>
      _fetch(transactions, userId);
  @override
  Future<void> upsertTransactions(List<Row> rows) =>
      _upsert(transactions, rows);
  @override
  Future<List<Row>> fetchBudgets(String userId) async {
    _planningCheck();
    return _fetch(budgets, userId);
  }

  @override
  Future<void> upsertBudgets(List<Row> rows) async {
    _planningCheck();
    await _upsert(budgets, rows);
  }

  @override
  Future<List<Row>> fetchGoals(String userId) async {
    _planningCheck();
    return _fetch(goals, userId);
  }

  @override
  Future<void> upsertGoals(List<Row> rows) async {
    _planningCheck();
    await _upsert(goals, rows);
  }

  @override
  Future<List<Row>> fetchBills(String userId) async {
    _planningCheck();
    return _fetch(bills, userId);
  }

  @override
  Future<void> upsertBills(List<Row> rows) async {
    _planningCheck();
    await _upsert(bills, rows);
  }

  @override
  Future<List<Row>> fetchKhataPeople(String userId) async {
    _khataCheck();
    return _fetch(khataPeople, userId);
  }

  @override
  Future<void> upsertKhataPeople(List<Row> rows) async {
    _khataCheck();
    await _upsert(khataPeople, rows);
  }

  @override
  Future<List<Row>> fetchKhataEntries(String userId) async {
    _khataCheck();
    return _fetch(khataEntries, userId);
  }

  @override
  Future<void> upsertKhataEntries(List<Row> rows) async {
    _khataCheck();
    await _upsert(khataEntries, rows);
  }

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
  Future<Row?> fetchPreferences(String userId) async =>
      preferences == null ? null : {...preferences!};
  @override
  Future<void> upsertPreferences(Row row) async =>
      preferences = {...row, 'updated_at': _stamp()};
  @override
  Future<Row?> fetchProfile(String userId) async =>
      profile == null ? null : {...profile!};
  @override
  Future<void> updateProfile({
    required String userId,
    required String currencyCode,
    required bool onboarded,
  }) async => profile = {
    'id': userId,
    'base_currency': currencyCode,
    'onboarding_completed': onboarded,
    'updated_at': _stamp(),
  };
}

class _FakeVoice implements VoiceInputService {
  @override
  bool get isListening => false;
  @override
  Future<bool> start({
    required void Function(String, bool) onWords,
    void Function(String)? onError,
  }) async => false;
  @override
  Future<void> stop() async {}
}

const _userId = '11111111-2222-3333-4444-555555555555';
final _now = DateTime(2026, 12, 27, 15, 30);

AppData _seedWithKhata() {
  final account = Account(id: newId(), name: 'Cash', type: AccountType.cash);
  return AppData(
    accounts: [account],
    settings: const AppSettings(onboarded: true),
  );
}

void main() {
  // ---- Udhar direction (local parser) -------------------------------

  test('direction: Ahmed se 5000 udhar liye = borrowed, money in', () {
    final parsed = parseQuickAdd(
      'Ahmed se 5000 udhar liye hain aaj',
      now: _now,
    )!;
    expect(parsed.khataAction, 'borrowed');
    expect(parsed.personName, 'Ahmed');
    expect(parsed.amountMinor, 500000);
    expect(parsed.type, TxType.income);
    expect(resolveKhataKind(parsed.khataAction, 0), KhataKind.borrowed);
  });

  test('direction: Ahmed ko 2000 de diye = given, money out', () {
    final parsed = parseQuickAdd('Ahmed ko 2000 de diye hain', now: _now)!;
    expect(parsed.khataAction, 'given');
    expect(parsed.personName, 'Ahmed');
    expect(parsed.type, TxType.expense);
    // Owe Ahmed 5000 -> repayment; owe nothing -> new loan out.
    expect(resolveKhataKind('given', 500000), KhataKind.repaidGiven);
    expect(resolveKhataKind('given', 0), KhataKind.lent);
  });

  test('direction: wapas variants both ways', () {
    expect(
      parseQuickAdd('Ahmed ko 2000 wapas kar diye', now: _now)!.khataAction,
      'repaid_given',
    );
    expect(
      parseQuickAdd('Ahmed ne 2000 wapas kar diye', now: _now)!.khataAction,
      'repaid_received',
    );
    expect(
      parseQuickAdd('Ahmed se 2000 wapas milay', now: _now)!.khataAction,
      'repaid_received',
    );
    expect(
      parseQuickAdd('Ahmed ko 5000 udhar diye', now: _now)!.khataAction,
      'lent',
    );
    // Received with no outstanding loan = plain income, not khata.
    expect(resolveKhataKind('received', 0), isNull);
    expect(resolveKhataKind('received', -300000), KhataKind.repaidReceived);
  });

  test('gemini JSON khata fields validate into Udhar category', () {
    final result = decodeParseResult(
      '{"transactions":[{"type":"income","amount":5000,'
      '"name":"Udhar liye","category":"Other","confidence":0.9,'
      '"khataAction":"borrowed","personName":"Ahmed"}]}',
      data: _seedWithKhata(),
      now: _now,
    );
    final tx = result.transactions.single;
    expect(tx.khataAction, 'borrowed');
    expect(tx.personName, 'Ahmed');
    expect(tx.category, kUdharCategory);
  });

  // ---- Khata math + linked transactions -----------------------------

  test('khata: 5000 borrowed, 2000 repaid, 3000 dene hain', () async {
    final container = ProviderContainer(
      overrides: [initialDataProvider.overrideWithValue(_seedWithKhata())],
    );
    addTearDown(container.dispose);
    final controller = container.read(appDataProvider.notifier);

    controller.addKhataEntry(
      personName: 'Ahmed',
      kind: KhataKind.borrowed,
      amountMinor: 500000,
      dateTime: _now,
    );
    var data = container.read(appDataProvider);
    final person = data.khataPeople.single;
    expect(Calc.khataBalance(data, person.id), 500000);
    // Account balance moved in; reports exclude principal.
    expect(Calc.totalBalance(data), 500000);
    final (start, end) = Calc.periodRange(ReportPeriod.monthly, _now);
    expect(Calc.incomeBetween(data, start, end), 0);
    expect(Calc.spentBetween(data, start, end), 0);
    expect(Calc.categoryBreakdown(data, start, end), isEmpty);

    controller.addKhataEntry(
      personName: 'ahmed', // same person, case-insensitive
      kind: KhataKind.repaidGiven,
      amountMinor: 200000,
      dateTime: _now.add(const Duration(hours: 2)),
    );
    data = container.read(appDataProvider);
    expect(data.khataPeople, hasLength(1));
    expect(Calc.khataBalance(data, person.id), 300000);
    expect(Calc.khataTotals(data), (300000, 0));
    expect(Calc.totalBalance(data), 300000);

    // Settle fully, then overpay flips to lene hain.
    controller.addKhataEntry(
      personName: 'Ahmed',
      kind: KhataKind.repaidGiven,
      amountMinor: 300000,
    );
    data = container.read(appDataProvider);
    expect(Calc.khataBalance(data, person.id), 0);
    controller.addKhataEntry(
      personName: 'Ahmed',
      kind: KhataKind.lent,
      amountMinor: 100000,
    );
    data = container.read(appDataProvider);
    expect(Calc.khataBalance(data, person.id), -100000);
    expect(Calc.khataTotals(data), (0, 100000));
  });

  test('khata edit/delete keeps linked transaction consistent', () {
    final container = ProviderContainer(
      overrides: [initialDataProvider.overrideWithValue(_seedWithKhata())],
    );
    addTearDown(container.dispose);
    final controller = container.read(appDataProvider.notifier);
    final entry = controller.addKhataEntry(
      personName: 'Ahmed',
      kind: KhataKind.borrowed,
      amountMinor: 500000,
    );
    expect(container.read(appDataProvider).transactions, hasLength(1));

    controller.updateKhataEntry(entry.copyWith(amountMinor: 600000));
    var data = container.read(appDataProvider);
    expect(data.transactions.single.amountMinor, 600000);
    expect(Calc.totalBalance(data), 600000);

    // Editing the linked transaction updates the entry back.
    final tx = data.transactions.single;
    controller.updateTransaction(tx.copyWith(amountMinor: 550000));
    data = container.read(appDataProvider);
    expect(data.khataEntries.single.amountMinor, 550000);

    // Deleting the entry removes the transaction; undo restores.
    final storedEntry = data.khataEntries.single;
    final storedTx = data.transactions.single;
    controller.deleteKhataEntry(storedEntry.id);
    data = container.read(appDataProvider);
    expect(data.khataEntries, isEmpty);
    expect(data.transactions, isEmpty);
    controller.restoreKhataEntry(storedEntry, storedTx);
    data = container.read(appDataProvider);
    expect(data.khataEntries, hasLength(1));
    expect(data.transactions, hasLength(1));

    // Deleting the linked transaction removes the entry (no orphan).
    controller.deleteTransaction(storedTx.id);
    data = container.read(appDataProvider);
    expect(data.khataEntries, isEmpty);
    expect(data.transactions, isEmpty);
  });

  test('khata question answered from records', () {
    final container = ProviderContainer(
      overrides: [initialDataProvider.overrideWithValue(_seedWithKhata())],
    );
    addTearDown(container.dispose);
    final controller = container.read(appDataProvider.notifier);
    controller.addKhataEntry(
      personName: 'Ahmed',
      kind: KhataKind.borrowed,
      amountMinor: 500000,
    );
    controller.addKhataEntry(
      personName: 'Ahmed',
      kind: KhataKind.repaidGiven,
      amountMinor: 200000,
    );
    final answer = const LocalAiAssistantService().answer(
      'Ahmed ko kitne dene hain?',
      container.read(appDataProvider),
      _now,
    );
    expect(answer.text, contains('3,000'));
    expect(answer.text, contains('You have to pay'));
    expect(isQuestionLike('Ahmed ko kitne dene hain?'), isTrue);
    expect(isQuestionLike('Ahmed se 5000 udhar liye hain'), isFalse);
  });

  // ---- Sync: graceful degradation + khata round-trip ----------------

  test(
    'sync: missing migration 09 pauses planning, core still syncs',
    () async {
      final remote = _FakeRemote()
        ..planningSchemaMissing = true
        ..khataSchemaMissing = true;
      final account = Account(
        id: newId(),
        name: 'Cash',
        type: AccountType.cash,
      );
      final tx = Transaction(
        id: newId(),
        name: 'Khana',
        amountMinor: 200000,
        type: TxType.expense,
        category: 'Food & Dining',
        accountId: account.id,
        date: _now,
      );
      final budget = Budget(id: newId(), amountMinor: 1000000);
      final person = KhataPerson(id: newId(), name: 'Ahmed');
      final entry = KhataEntry(
        id: newId(),
        personId: person.id,
        kind: KhataKind.borrowed,
        amountMinor: 500000,
        dateTime: _now,
        accountId: account.id,
      );
      final local = AppData(
        accounts: [account],
        transactions: [tx],
        budgets: [budget],
        khataPeople: [person],
        khataEntries: [entry],
        settings: const AppSettings(onboarded: true),
      );
      final meta = SyncMeta(
        dirtyAccountIds: {account.id},
        dirtyTransactionIds: {tx.id},
        dirtyBudgetIds: {budget.id},
        dirtyKhataPersonIds: {person.id},
        dirtyKhataEntryIds: {entry.id},
      );

      final outcome = await SyncEngine(remote)
          .sync(local: local, meta: meta, userId: _userId, now: _now);
      // Core pushed despite planning/khata schema errors.
      expect(remote.transactions.containsKey(tx.id), isTrue);
      expect(remote.accounts.containsKey(account.id), isTrue);
      expect(outcome.pausedSections, {'planning', 'khata'});
      // Planning/khata kept locally and still queued.
      expect(outcome.data.budgets, hasLength(1));
      expect(outcome.data.khataEntries, hasLength(1));
      expect(meta.dirtyBudgetIds, contains(budget.id));
      expect(meta.dirtyKhataEntryIds, contains(entry.id));

      // Migration applied -> next sync recovers automatically.
      remote.planningSchemaMissing = false;
      remote.khataSchemaMissing = false;
      final outcome2 = await SyncEngine(remote)
          .sync(local: outcome.data, meta: meta, userId: _userId, now: _now);
      expect(outcome2.pausedSections, isEmpty);
      expect(remote.budgets.containsKey(budget.id), isTrue);
      expect(remote.khataPeople.containsKey(person.id), isTrue);
      expect(remote.khataEntries.containsKey(entry.id), isTrue);
      expect(meta.dirtyBudgetIds, isEmpty);
      expect(meta.dirtyKhataEntryIds, isEmpty);
    },
  );

  test(
    'khata sync round-trip: pull on fresh cache, delete propagates',
    () async {
      final remote = _FakeRemote();
      final account = Account(
        id: newId(),
        name: 'Cash',
        type: AccountType.cash,
      );
      final container = ProviderContainer(
        overrides: [initialDataProvider.overrideWithValue(_seedWithKhata())],
      );
      addTearDown(container.dispose);
      final controller = container.read(appDataProvider.notifier);
      // Use the seed account for the linked transaction.
      final entry = controller.addKhataEntry(
        personName: 'Ahmed',
        kind: KhataKind.borrowed,
        amountMinor: 500000,
        dateTime: _now,
      );
      final local = container.read(appDataProvider);
      final meta = SyncMeta(
        dirtyAccountIds: local.accounts.map((a) => a.id).toSet(),
        dirtyTransactionIds: local.transactions.map((t) => t.id).toSet(),
        dirtyKhataPersonIds: local.khataPeople.map((p) => p.id).toSet(),
        dirtyKhataEntryIds: {entry.id},
      );
      await SyncEngine(remote)
          .sync(local: local, meta: meta, userId: _userId, now: _now);
      expect(remote.khataEntries[entry.id]!['kind'], 'borrowed');
      expect(
        remote.khataEntries[entry.id]!['transaction_id'],
        entry.transactionId,
      );

      // Fresh device: empty cache pulls khata + linked transaction.
      final fresh = AppData(
        accounts: [account],
        settings: const AppSettings(onboarded: true),
      );
      final freshMeta = SyncMeta();
      final pulled = await SyncEngine(remote)
          .sync(local: fresh, meta: freshMeta, userId: _userId, now: _now);
      expect(pulled.data.khataPeople.single.name, 'Ahmed');
      expect(pulled.data.khataEntries.single.amountMinor, 500000);
      expect(
        Calc.khataBalance(pulled.data, pulled.data.khataPeople.single.id),
        500000,
      );

      // Delete on device 1 propagates as soft delete.
      final meta2 = SyncMeta.fromJson(meta.toJson());
      meta2.khataEntryTombstones[entry.id] = KhataEntryTombstone(
        entry: entry,
        deletedAt: DateTime.now(),
      );
      final afterDelete = local.copyWith(khataEntries: const []);
      await SyncEngine(remote)
          .sync(local: afterDelete, meta: meta2, userId: _userId, now: _now);
      expect(remote.khataEntries[entry.id]!['deleted_at'], isNotNull);
    },
  );

  test('guest khata merges by person name, no duplicates', () {
    final account = Account(
      id: 'guest-cash',
      name: 'Cash',
      type: AccountType.cash,
    );
    final guestPerson = KhataPerson(id: 'guest-person', name: 'Ahmed');
    final guestEntry = KhataEntry(
      id: 'guest-entry',
      personId: 'guest-person',
      kind: KhataKind.borrowed,
      amountMinor: 500000,
      dateTime: _now,
      accountId: 'guest-cash',
      transactionId: 'guest-tx',
    );
    final guest = AppData(
      accounts: [account],
      transactions: [
        Transaction(
          id: 'guest-tx',
          name: 'Udhar liye — Ahmed',
          amountMinor: 500000,
          type: TxType.income,
          category: kUdharCategory,
          accountId: 'guest-cash',
          date: _now,
        ),
      ],
      khataPeople: [guestPerson],
      khataEntries: [guestEntry],
    );
    final existingPerson = KhataPerson(id: newId(), name: 'ahmed');
    final existing = AppData(
      accounts: [
        Account(id: newId(), name: 'Bank', type: AccountType.checking),
      ],
      khataPeople: [existingPerson],
    );
    final merge = mergeGuestIntoUser(
      guest: guest,
      existing: existing,
      userId: _userId,
    );
    expect(merge.data.khataPeople, hasLength(1));
    expect(merge.data.khataEntries.single.personId, existingPerson.id);
    expect(Calc.khataBalance(merge.data, existingPerson.id), 500000);
    // Re-merge is idempotent.
    final merge2 = mergeGuestIntoUser(
      guest: guest,
      existing: merge.data,
      userId: _userId,
    );
    expect(merge2.data.khataEntries, hasLength(1));
    expect(merge2.dirtyKhataEntryIds, isEmpty);
  });

  // ---- Chat auto-add widget flow --------------------------------------

  testWidgets('chat: udhar message auto-adds khata, wapas updates balance', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialDataProvider.overrideWithValue(_seedWithKhata()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          voiceInputProvider.overrideWithValue(_FakeVoice()),
        ],
        child: const MoneyApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('ai_chat_fab')));
    await tester.pumpAndSettle();
    expect(find.text('Preview'), findsNothing);
    // Few example chips only.
    expect(find.byType(ActionChip), findsNWidgets(2));

    Future<void> send(String text) async {
      await tester.enterText(find.byType(TextField).last, text);
      await tester.tap(find.byKey(const ValueKey('ai_chat_send')));
      await tester.pumpAndSettle();
    }

    await send('Ahmed se 5000 udhar liye hain aaj');
    expect(find.textContaining('Added'), findsOneWidget);
    expect(find.textContaining('5,000 to pay'), findsWidgets);

    await send('Ahmed ko 2000 de diye hain');
    expect(find.textContaining('3,000 to pay'), findsWidgets);

    // Question: answered, nothing added.
    await send('Ahmed ko kitne dene hain?');
    expect(find.textContaining('3,000 to pay'), findsWidgets);

    // Ambiguous: clarification, nothing added.
    await send('Ahmed ko paise de diye');
    expect(find.textContaining('nothing added'), findsWidgets);

    // Undo on the last confirmation card removes that entry.
    await tester.tap(find.text('Undo').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('(undone)'), findsWidgets);
  });

  testWidgets(
    'menu: Udhar Khata shows totals and person (moved out of Plan Phase 14)',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final seed = _seedWithKhata();
      final person = KhataPerson(id: newId(), name: 'Ahmed');
      final data = seed.copyWith(
        khataPeople: [person],
        khataEntries: [
          KhataEntry(
            id: newId(),
            personId: person.id,
            kind: KhataKind.borrowed,
            amountMinor: 500000,
            dateTime: _now,
          ),
          KhataEntry(
            id: newId(),
            personId: person.id,
            kind: KhataKind.repaidGiven,
            amountMinor: 200000,
            dateTime: _now.add(const Duration(hours: 1)),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialDataProvider.overrideWithValue(data),
            sharedPreferencesProvider.overrideWithValue(prefs),
            voiceInputProvider.overrideWithValue(_FakeVoice()),
          ],
          child: const MoneyApp(),
        ),
      );
      await tester.pumpAndSettle();
      // Phase 14: khata lives in the hamburger menu, not Plan.
      await tester.tap(find.byKey(const ValueKey('app_menu_button')).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Udhar Khata').first);
      await tester.pumpAndSettle();
      expect(find.text('Total to pay'), findsOneWidget);
      expect(find.textContaining('3,000 to pay'), findsWidgets);

      await tester.tap(find.text('Ahmed').last);
      await tester.pumpAndSettle();
      expect(find.text('Ledger history'), findsOneWidget);
      expect(find.textContaining('Borrowed'), findsWidgets);
      expect(find.textContaining('Repaid'), findsWidgets);
    },
  );
}
