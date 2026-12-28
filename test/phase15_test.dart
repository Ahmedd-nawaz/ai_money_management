// Phase 15: fixed header, chat keyboard, cash-only merge,
// AI app manual/help, alive Home, notification actions copy.
import 'dart:convert';

import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/app/strings.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/calculations.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/app_manual.dart';
import 'package:ai_money_management/features/ai/gemini_service.dart';
import 'package:ai_money_management/features/home/alive.dart';
import 'package:ai_money_management/features/zakat/metal_rates.dart';
import 'package:ai_money_management/features/ai/zakat_chat.dart';
import 'package:ai_money_management/features/insights/ai_assistant_service.dart';
import 'package:ai_money_management/features/notifications/reminder_plan.dart';
import 'package:ai_money_management/features/sync/sync_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Row;
import 'package:shared_preferences/shared_preferences.dart';

Account _cash({int opening = 0}) => Account(
  id: 'cash-1',
  name: 'Cash',
  type: AccountType.cash,
  preset: 'cash',
  openingBalanceMinor: opening,
);

Transaction _tx(
  String id,
  String accountId,
  int minor,
  TxType type, {
  String? toAccountId,
  TxStatus status = TxStatus.posted,
}) => Transaction(
  id: id,
  name: 'Tx $id',
  amountMinor: minor,
  type: type,
  category: 'Other',
  accountId: accountId,
  toAccountId: toAccountId,
  date: DateTime(2026, 12, 28),
  status: status,
);

class FakeRemote implements RemoteStore {
  final Map<String, Row> categories = {};
  final Map<String, Row> accounts = {};
  final Map<String, Row> transactions = {};
  final Map<String, Map<String, Row>> phase13 = {};
  Row? preferences;

  FakeRemote() {
    var i = 0;
    for (final name in kCategories) {
      categories['cat-$i'] = {
        'id': 'cat-${i++}',
        'user_id': null,
        'name': name,
        'kind': name == 'Salary' || name == 'Business'
            ? 'income'
            : name == 'Transfer'
            ? 'transfer'
            : 'expense',
      };
    }
  }

  List<Row> _rows(Map<String, Row> m) =>
      m.values.map((r) => Map<String, dynamic>.of(r)).toList();
  void _upsert(Map<String, Row> m, List<Row> rows) {
    for (final r in rows) {
      m[r['id'] as String] = Map<String, dynamic>.of(r);
    }
  }

  @override
  Future<List<Row>> fetchCategories() async => _rows(categories);
  @override
  Future<Row> createCategory({
    required String userId,
    required String name,
    required String kind,
  }) async {
    final row = {
      'id': 'cat-new-${categories.length}',
      'user_id': userId,
      'name': name,
      'kind': kind,
    };
    categories[row['id'] as String] = row;
    return row;
  }

  @override
  Future<List<Row>> fetchAccounts(String userId) async => _rows(accounts);
  @override
  Future<void> upsertAccounts(List<Row> rows) async => _upsert(accounts, rows);
  @override
  Future<List<Row>> fetchTransactions(String userId) async =>
      _rows(transactions);
  @override
  Future<void> upsertTransactions(List<Row> rows) async =>
      _upsert(transactions, rows);
  @override
  Future<List<Row>> fetchBudgets(String userId) async => [];
  @override
  Future<void> upsertBudgets(List<Row> rows) async {}
  @override
  Future<List<Row>> fetchGoals(String userId) async => [];
  @override
  Future<void> upsertGoals(List<Row> rows) async {}
  @override
  Future<List<Row>> fetchBills(String userId) async => [];
  @override
  Future<void> upsertBills(List<Row> rows) async {}
  @override
  Future<List<Row>> fetchKhataPeople(String userId) async => [];
  @override
  Future<void> upsertKhataPeople(List<Row> rows) async {}
  @override
  Future<List<Row>> fetchKhataEntries(String userId) async => [];
  @override
  Future<void> upsertKhataEntries(List<Row> rows) async {}
  @override
  Future<List<Row>> fetchPhase13(String table, String userId) async =>
      _rows(phase13[table] ?? {});
  @override
  Future<void> upsertPhase13(String table, List<Row> rows) async =>
      _upsert(phase13.putIfAbsent(table, () => {}), rows);
  @override
  Future<Row?> fetchPreferences(String userId) async => preferences;
  @override
  Future<void> upsertPreferences(Row row) async => preferences = row;
  @override
  Future<Row?> fetchProfile(String userId) async => null;
  @override
  Future<void> updateProfile({
    required String userId,
    required String currencyCode,
    required bool onboarded,
  }) async {}
}

void main() {
  group('cash-only merge (Phase 15)', () {
    test('banks/wallets merge into Cash, total + history preserved', () {
      final data = AppData(
        accounts: [
          _cash(opening: 100000),
          const Account(
            id: 'easy-1',
            name: 'Easypaisa',
            type: AccountType.wallet,
            preset: 'easypaisa',
            openingBalanceMinor: 50000,
          ),
          const Account(
            id: 'hbl-1',
            name: 'HBL',
            type: AccountType.checking,
            preset: 'hbl',
            openingBalanceMinor: 200000,
            includedInOverview: false, // excluded: total must not jump
          ),
        ],
        transactions: [
          _tx('t1', 'easy-1', 20000, TxType.expense),
          _tx('t2', 'hbl-1', 80000, TxType.income),
          _tx('t3', 'cash-1', 10000, TxType.expense),
          _tx('t4', 'cash-1', 30000, TxType.transfer, toAccountId: 'easy-1'),
          _tx('t5', 'easy-1', 5000, TxType.expense, status: TxStatus.pending),
        ],
        settings: const AppSettings(startingBalanceMinor: 7000),
      );
      final before = Calc.totalBalance(data);
      final result = mergeAccountsIntoCash(data, now: DateTime(2026, 12, 29));
      final merged = result.data;
      expect(merged.accounts, hasLength(1));
      expect(merged.accounts.single.name, 'Cash');
      expect(Calc.totalBalance(merged), before, reason: 'total preserved');
      expect(merged.transactions, hasLength(5), reason: 'history kept');
      expect(merged.transactions.every((t) => t.accountId == 'cash-1'), isTrue);
      final t1 = merged.transactions.firstWhere((t) => t.id == 't1');
      expect(t1.note, contains('via Easypaisa'));
      expect(t1.tags, contains('merged-account:easypaisa'));
      expect(result.mergedAccounts.map((a) => a.id), ['easy-1', 'hbl-1']);
      // Idempotent: merging again changes nothing.
      final again = mergeAccountsIntoCash(merged);
      expect(again.changed, isFalse);
      expect(Calc.totalBalance(again.data), before);
    });

    test('single non-cash account converts to Cash in place', () {
      final data = AppData(
        accounts: const [
          Account(
            id: 'easy-1',
            name: 'Easypaisa',
            type: AccountType.wallet,
            preset: 'easypaisa',
            openingBalanceMinor: 50000,
          ),
        ],
        transactions: [_tx('t1', 'easy-1', 20000, TxType.expense)],
      );
      final result = mergeAccountsIntoCash(data);
      expect(result.data.accounts.single.name, 'Cash');
      expect(result.data.accounts.single.id, 'easy-1');
      expect(result.mergedAccounts, isEmpty);
      expect(Calc.totalBalance(result.data), 30000);
    });

    test('merge sync round-trip: tombstones archive cloud accounts', () async {
      final remote = FakeRemote();
      final userId = 'user-1';
      // Cloud has Cash + Easypaisa with a transaction (old app).
      final cloudData = AppData(
        accounts: [
          _cash(opening: 100000),
          const Account(
            id: 'easy-1',
            name: 'Easypaisa',
            type: AccountType.wallet,
            preset: 'easypaisa',
            openingBalanceMinor: 50000,
          ),
        ],
        transactions: [_tx('t1', 'easy-1', 20000, TxType.expense)],
      );
      // Seed remote via a first sync of the old data.
      final seedMeta = SyncMeta(
        dirtyAccountIds: {'cash-1', 'easy-1'},
        dirtyTransactionIds: {'t1'},
      );
      await SyncEngine(remote).sync(
        local: cloudData,
        meta: seedMeta,
        userId: userId,
        now: DateTime(2026, 12, 28),
      );
      expect(remote.accounts.length, 2);

      // New app: merge locally, queue tombstone + dirty, sync.
      final merge = mergeAccountsIntoCash(
        cloudData,
        now: DateTime(2026, 12, 29),
      );
      final meta = SyncMeta(
        dirtyAccountIds: {'cash-1'},
        dirtyTransactionIds: merge.changedTransactionIds,
        accountTombstones: {
          for (final a in merge.mergedAccounts)
            a.id: AccountTombstone(
              account: a,
              deletedAt: DateTime(2026, 12, 29),
            ),
        },
        knownAccountIds: {'cash-1', 'easy-1'},
        knownTransactionIds: {'t1'},
      );
      final outcome = await SyncEngine(remote).sync(
        local: merge.data,
        meta: meta,
        userId: userId,
        now: DateTime(2026, 12, 29),
      );
      // Easypaisa archived in cloud, tx now points at Cash.
      expect(remote.accounts['easy-1']?['archived_at'], isNotNull);
      expect(remote.transactions['t1']?['account_id'], 'cash-1');
      expect(outcome.data.accounts.map((a) => a.name), ['Cash']);
      expect(Calc.totalBalance(outcome.data), 130000);
    });

    test('"easypaisa se 500 bheje" is a cash expense, note kept', () {
      final parsed = parseQuickAdd(
        'easypaisa se 500 bheje',
        now: DateTime(2026, 12, 29),
      );
      expect(parsed, isNotNull);
      expect(parsed!.type, TxType.expense);
      expect(parsed.amountMinor, 50000);
      expect(parsed.note.toLowerCase(), contains('easypaisa'));
    });
  });

  group('AI manual + help (Phase 15)', () {
    test('manual covers menu, Plan contents, cash-only, limits', () {
      for (final needle in [
        'Udhar Khata',
        'Committee/BC',
        'Zakat',
        'Cash-only',
        'Easypaisa se 500 bheje',
        'not a financial adviser',
        'Trash',
        'Roman Urdu',
      ]) {
        expect(kAppManual, contains(needle), reason: needle);
      }
    });

    test('local help answers where/how, ignores entries', () {
      currentAppLanguage = 'roman';
      expect(localAppHelpAnswer('khata kahan hai'), contains('☰'));
      expect(
        localAppHelpAnswer('committee kaise banau'),
        contains('10 banday'),
      );
      expect(
        localAppHelpAnswer('easypaisa account kaise add karun'),
        contains('sirf cash'),
      );
      expect(localAppHelpAnswer('500 ka khana khaya'), isNull);
    });

    test('gemini context is cash-only', () {
      final context = buildAiContext(
        AppData(accounts: [_cash(opening: 1000)]),
        DateTime(2026, 12, 29),
      );
      expect(context, contains('cashHisaab'));
      expect(context, isNot(contains('"accounts"')));
    });
  });

  group('gold/silver live rate (Phase 15)', () {
    // Real XAUS response shape captured 28 Dec 2026.
    const xausBody =
        '{"xau":{"price":31903.4619,"currency":"PKR","unit":"gram"},'
        '"spot_usd_oz":3587.03,"silver_usd_oz":41.714001,'
        '"fx_rate":276.637937,"updated_at":"2026-12-28T19:05:25.392Z",'
        '"stale":false}';

    test('primary parse: per gram/tola 24K 22K silver + source/date', () {
      final rates = parseXausRates(xausBody)!;
      expect(rates.gold24PerGramPkr, closeTo(31903.46, 0.01));
      expect(rates.gold24PerTolaPkr, closeTo(372116, 5));
      expect(rates.gold22PerTolaPkr, closeTo(341106, 5));
      expect(rates.silverPerTolaPkr, closeTo(4327, 3));
      expect(rates.source, contains('xaus.com'));
      expect(rates.fromCache, isFalse);
    });

    test('fallback parse: gold-api + er-api conversion', () {
      final rates = parseFallbackRates(
        '{"price":3585.21,"symbol":"XAU"}',
        '{"price":41.71,"symbol":"XAG"}',
        '{"rates":{"PKR":276.64}}',
        now: DateTime(2026, 12, 28),
      )!;
      expect(rates.gold24PerGramPkr, closeTo(31887, 5));
      expect(rates.silverPerGramPkr, closeTo(371, 2));
    });

    test('junk/out-of-range responses rejected, never invented', () {
      expect(parseXausRates('not json'), isNull);
      expect(
        parseXausRates(
          '{"xau":{"price":10,"currency":"PKR","unit":"gram"},'
          '"silver_usd_oz":41.7,"fx_rate":276.6}',
        ),
        isNull,
      );
      expect(parseFallbackRates('{}', '{}', '{}'), isNull);
    });

    test('zakat flow auto-uses fetched rate with source label', () {
      final rates = parseXausRates(xausBody)!;
      var state = const ZakatChatState();
      final data = AppData.initial();
      (state, _) = advanceZakatChat(state, '2 tola 22 karat', data);
      final (atRate, _) = advanceZakatChat(state, 'nahi hai', data);
      expect(atRate.step, ZakatChatStep.goldRate);
      final done = applyFetchedRates(atRate, rates);
      expect(done.step, ZakatChatStep.done);
      expect(done.rateSource, contains('xaus.com'));
      final computed = computeZakatFromChat(done, data, DateTime(2026, 12, 28));
      expect(computed.reply, contains('Rate main ne khud liya tha'));
      expect(computed.reply, contains('xaus.com'));
      expect(computed.result.goldValueMinor, greaterThan(0));
    });

    test('rate question detection + answer carries source/date', () {
      expect(isMetalRateQuestion('aaj sona ka rate kitna hai'), isTrue);
      expect(isMetalRateQuestion('chandi ka bhao batao'), isTrue);
      expect(isMetalRateQuestion('zakat kitni banti hai'), isFalse);
      final answer = metalRateAnswer(parseXausRates(xausBody)!, 'PKR');
      expect(answer, contains('per tola'));
      expect(answer, contains('xaus.com'));
      expect(answer, contains('sarafa'));
    });
  });

  group('alive Home (Phase 15)', () {
    test('greeting by time and name', () {
      expect(
        aliveGreeting(DateTime(2026, 12, 29, 9), 'Ahmed Nawaz'),
        contains('Ahmed'),
      );
      expect(
        aliveGreeting(DateTime(2026, 12, 29, 9), null),
        contains('Subah bakhair'),
      );
      expect(
        aliveGreeting(DateTime(2026, 12, 29, 19), null),
        contains('Shaam bakhair'),
      );
    });

    test('weekly consistency is forgiving', () {
      final now = DateTime(2026, 12, 29);
      final data = AppData(
        transactions: [
          _tx('a', 'cash-1', 100, TxType.expense),
          Transaction(
            id: 'b',
            name: 'x',
            amountMinor: 100,
            type: TxType.expense,
            category: 'Other',
            accountId: 'cash-1',
            date: now,
          ),
        ],
      );
      expect(activeDaysThisWeek(data, now), 2);
      expect(consistencyLine(0), contains('pehli entry'));
      expect(consistencyLine(6), contains('zabardast'));
    });

    test('insight ranks khata due first with person + amount', () {
      final now = DateTime(2026, 12, 29);
      final data = AppData(
        accounts: [_cash()],
        khataPeople: const [KhataPerson(id: 'p1', name: 'Asim')],
        khataCommitments: [
          KhataCommitment(
            id: 'c1',
            personId: 'p1',
            direction: CommitmentDirection.pay,
            amountMinor: 100000,
            dueAt: DateTime(2026, 12, 30),
          ),
        ],
      );
      final insight = aliveInsight(data, now);
      expect(insight.title, contains('Asim'));
      expect(insight.title, contains('1,000'));
      expect(insight.title, contains('kal'));
    });

    test('notification copy is personal, not generic', () {
      final now = DateTime(2026, 12, 29, 8);
      final data = AppData(
        accounts: [_cash()],
        khataPeople: const [KhataPerson(id: 'p1', name: 'Asim')],
        khataCommitments: [
          KhataCommitment(
            id: 'c1',
            personId: 'p1',
            direction: CommitmentDirection.pay,
            amountMinor: 100000,
            dueAt: DateTime(2026, 12, 30),
          ),
        ],
      );
      final plan = buildReminderPlan(data, now);
      final titles = plan.scheduled.map((n) => n.title).join(' ');
      expect(titles, contains('Asim ko kal'));
      expect(titles, contains('dost'));
      expect(
        plan.scheduled.any((n) => n.payload.startsWith('commitment:')),
        isTrue,
      );
    });
  });

  group('fixed header (Phase 15)', () {
    Future<void> pumpShell(
      WidgetTester tester, {
      String language = 'en',
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            initialDataProvider.overrideWithValue(
              AppData.initial().copyWith(
                settings: AppSettings(onboarded: true, language: language),
              ),
            ),
          ],
          child: const MoneyApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('menu fixed; Home app name bold, tabs show tab name', (
      tester,
    ) async {
      await pumpShell(tester);
      double? homeSize;
      for (final tab in ['Home', 'Activity', 'Insights', 'Profile']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('app_menu_button')), findsOneWidget);
        final name = tester.widget<Text>(
          find.byKey(const ValueKey('app_header_name')),
        );
        if (tab == 'Home') {
          expect(name.data, 'AI Money Management');
          expect(name.style?.fontWeight, FontWeight.w700);
          homeSize = name.style?.fontSize;
        } else {
          expect(name.data, tab);
          expect(name.style!.fontSize!, lessThan(homeSize!));
        }
        // Header does not scroll away.
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -400));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('app_header_name')), findsOneWidget);
      }
    });

    testWidgets('Urdu RTL header still shows menu + name', (tester) async {
      await pumpShell(tester, language: 'ur');
      expect(find.byKey(const ValueKey('app_menu_button')), findsOneWidget);
      expect(find.byKey(const ValueKey('app_header_name')), findsOneWidget);
      final direction = Directionality.of(
        tester.element(find.byKey(const ValueKey('app_header_name'))),
      );
      expect(direction, TextDirection.rtl);
    });

    testWidgets('chat keyboard: last message rides above keyboard', (
      tester,
    ) async {
      final history = jsonEncode([
        for (var i = 0; i < 30; i++)
          {'isUser': i.isEven, 'text': 'Message number $i'},
      ]);
      SharedPreferences.setMockInitialValues({'ai_chat_guest': history});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            initialDataProvider.overrideWithValue(
              AppData.initial().copyWith(
                settings: const AppSettings(onboarded: true),
              ),
            ),
          ],
          child: const MoneyApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ai_chat_fab')));
      await tester.pumpAndSettle();
      expect(find.text('Message number 29'), findsOneWidget);

      // Keyboard opens (300dp inset): composer rides up and the
      // last message stays visible above it, not under keyboard.
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      final lastRect = tester.getRect(find.text('Message number 29'));
      final inputRect = tester.getRect(
        find.byKey(const ValueKey('ai_chat_input')),
      );
      expect(lastRect.bottom, lessThanOrEqualTo(inputRect.top + 24));
      expect(inputRect.bottom, lessThan(600)); // above 300dp keyboard

      // Keyboard closes: everything settles back down, still visible.
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(find.text('Message number 29'), findsOneWidget);
      addTearDown(() => tester.view.viewInsets = FakeViewPadding.zero);
    });

    testWidgets('Profile: no cash box (Phase 16), no add account', (
      tester,
    ) async {
      await pumpShell(tester);
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('cash_hisaab_tile')), findsNothing);
      expect(find.text('Cash hisaab'), findsNothing);
      expect(find.text('Starting balance'), findsNothing);
      expect(find.text('Add account'), findsNothing);
    });
  });
}
