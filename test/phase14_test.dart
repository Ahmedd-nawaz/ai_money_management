// Phase 14: mark-paid resurrect fix + due confirm, back
// navigation, language (en/roman/ur RTL), splash config,
// skeletons, guided zakat chat, hamburger menu.
import 'dart:io';

import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/app/strings.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/calculations.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/gemini_service.dart';
import 'package:ai_money_management/features/ai/voice_input.dart';
import 'package:ai_money_management/features/ai/zakat_chat.dart';
import 'package:ai_money_management/features/auth/auth_providers.dart';
import 'package:ai_money_management/features/auth/auth_service.dart';
import 'package:ai_money_management/features/notifications/reminder_plan.dart';
import 'package:ai_money_management/features/sync/sync_coordinator.dart';
import 'package:ai_money_management/features/sync/sync_engine.dart';
import 'package:ai_money_management/shared/skeleton.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Row;
import 'package:shared_preferences/shared_preferences.dart';

class FakeRemoteStore implements RemoteStore {
  FakeRemoteStore() {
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
  DateTime serverNow = DateTime.utc(2026, 12, 27, 12);

  void _check() {
    if (offline) {
      throw const SyncException(SyncErrorKind.offline, 'offline');
    }
  }

  String _stamp() {
    serverNow = serverNow.add(const Duration(seconds: 1));
    return serverNow.toIso8601String();
  }

  @override
  Future<List<Row>> fetchCategories() async {
    _check();
    ops.add('fetchCategories');
    return categories.values.map((r) => {...r}).toList();
  }

  @override
  Future<Row> createCategory({
    required String userId,
    required String name,
    required String kind,
  }) async {
    _check();
    ops.add('createCategory');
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
  Future<List<Row>> fetchAccounts(String userId) async {
    _check();
    ops.add('fetchAccounts');
    return accounts.values
        .where((r) => r['user_id'] == userId)
        .map((r) => {...r})
        .toList();
  }

  @override
  Future<void> upsertAccounts(List<Row> rows) async {
    _check();
    ops.add('upsertAccounts');
    for (final row in rows) {
      accounts[row['id'] as String] = {...row, 'updated_at': _stamp()};
    }
  }

  @override
  Future<List<Row>> fetchTransactions(String userId) async {
    _check();
    ops.add('fetchTransactions');
    return transactions.values
        .where((r) => r['user_id'] == userId)
        .map((r) => {...r})
        .toList();
  }

  @override
  Future<void> upsertTransactions(List<Row> rows) async {
    _check();
    ops.add('upsertTransactions');
    for (final row in rows) {
      transactions[row['id'] as String] = {...row, 'updated_at': _stamp()};
    }
  }

  Future<List<Row>> _fetchPlanning(
    Map<String, Row> table,
    String userId,
  ) async {
    _check();
    return table.values
        .where((r) => r['user_id'] == userId)
        .map((r) => {...r})
        .toList();
  }

  void _upsertPlanning(String op, Map<String, Row> table, List<Row> rows) {
    _check();
    ops.add(op);
    for (final row in rows) {
      table[row['id'] as String] = {...row, 'updated_at': _stamp()};
    }
  }

  @override
  Future<List<Row>> fetchBudgets(String userId) =>
      _fetchPlanning(budgets, userId);

  @override
  Future<void> upsertBudgets(List<Row> rows) async =>
      _upsertPlanning('upsertBudgets', budgets, rows);

  @override
  Future<List<Row>> fetchGoals(String userId) => _fetchPlanning(goals, userId);

  @override
  Future<void> upsertGoals(List<Row> rows) async =>
      _upsertPlanning('upsertGoals', goals, rows);

  @override
  Future<List<Row>> fetchBills(String userId) => _fetchPlanning(bills, userId);

  @override
  Future<void> upsertBills(List<Row> rows) async =>
      _upsertPlanning('upsertBills', bills, rows);

  @override
  Future<List<Row>> fetchKhataPeople(String userId) =>
      _fetchPlanning(khataPeople, userId);

  @override
  Future<void> upsertKhataPeople(List<Row> rows) async =>
      _upsertPlanning('upsertKhataPeople', khataPeople, rows);

  @override
  Future<List<Row>> fetchKhataEntries(String userId) =>
      _fetchPlanning(khataEntries, userId);

  @override
  Future<void> upsertKhataEntries(List<Row> rows) async =>
      _upsertPlanning('upsertKhataEntries', khataEntries, rows);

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
    ops.add('upsertPreferences');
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

class _UnconfiguredAi implements AiService {
  @override
  bool get isConfigured => false;
  @override
  Future<AiParseResult> parseQuickAdd({
    required String input,
    required AppData data,
    required DateTime now,
    List<(bool, String)> history = const [],
  }) => throw const AiException(AiErrorKind.notConfigured, 'not configured');
  @override
  Future<String> ask({
    required String question,
    required AppData data,
    required DateTime now,
    List<(bool, String)> history = const [],
  }) => throw const AiException(AiErrorKind.notConfigured, 'not configured');
}

class _NoVoice implements VoiceInputService {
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

AppData seedDue({DateTime? due}) {
  return AppData(
    accounts: [
      Account(
        id: 'cash',
        name: 'Cash',
        type: AccountType.cash,
        preset: 'cash',
        openingBalanceMinor: 1000000,
      ),
    ],
    khataPeople: [KhataPerson(id: 'asim', name: 'Asim')],
    khataEntries: [
      KhataEntry(
        id: 'e1',
        personId: 'asim',
        kind: KhataKind.borrowed,
        amountMinor: 250000,
        dateTime: DateTime(2026, 12, 20),
        accountId: 'cash',
      ),
    ],
    khataCommitments: [
      KhataCommitment(
        id: 'c1',
        personId: 'asim',
        direction: CommitmentDirection.pay,
        amountMinor: 100000,
        dueAt: due ?? DateTime.now().subtract(const Duration(days: 1)),
      ),
    ],
    settings: const AppSettings(onboarded: true),
  );
}

Future<ProviderContainer> pumpApp(
  WidgetTester tester,
  AppData data, {
  FakeRemoteStore? remote,
  bool signedIn = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      initialDataProvider.overrideWithValue(data),
      sharedPreferencesProvider.overrideWithValue(prefs),
      aiServiceProvider.overrideWithValue(_UnconfiguredAi()),
      voiceInputProvider.overrideWithValue(_NoVoice()),
      if (remote != null) remoteStoreProvider.overrideWithValue(remote),
      if (signedIn)
        authUserProvider.overrideWith(
          (ref) => Stream.value(
            const AuthUserInfo(
              id: _userId,
              email: 'ahmed@example.com',
              emailConfirmed: true,
              providers: ['email'],
            ),
          ),
        ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const MoneyApp()),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('mark paid does not resurrect (Ahmed Phase 14 bug)', () {
    testWidgets('tap Mark paid, sync round-trip, stays paid/gone', (
      tester,
    ) async {
      final remote = FakeRemoteStore();
      final container = await pumpApp(
        tester,
        seedDue(due: DateTime.now().add(const Duration(days: 3))),
        remote: remote,
        signedIn: true,
      );
      // Initial sync uploads the pending commitment.
      await container.read(syncCoordinatorProvider).syncNow();
      await tester.pumpAndSettle();
      final commitmentId = container
          .read(appDataProvider)
          .khataCommitments
          .single
          .id;
      expect(
        remote.phase13['khata_commitments']?[commitmentId]?['status'],
        'pending',
      );
      // Tap path: menu -> khata -> Asim -> Upcoming menu -> Mark paid.
      await tester.tap(find.byKey(const ValueKey('app_menu_button')).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Udhar Khata').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Asim').last);
      await tester.pumpAndSettle();
      expect(find.textContaining('Upcoming'), findsWidgets);
      await tester.scrollUntilVisible(find.textContaining('to pay').last, 200);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byIcon(Icons.more_vert).at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PopupMenuButton<String>).at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark paid'));
      await tester.pumpAndSettle();
      var data = container.read(appDataProvider);
      expect(data.khataCommitments.single.status, CommitmentStatus.paid);
      expect(Calc.khataBalance(data, data.khataPeople.single.id), 150000);
      expect(find.textContaining('Upcoming (to pay'), findsNothing);
      // Sync: paid status must push (coordinator queues recordIds).
      await container.read(syncCoordinatorProvider).syncNow();
      await tester.pumpAndSettle();
      expect(
        remote.phase13['khata_commitments']?[commitmentId]?['status'],
        'paid',
      );
      data = container.read(appDataProvider);
      expect(data.khataCommitments.single.status, CommitmentStatus.paid);
      expect(Calc.commitmentsFor(data, data.khataPeople.single.id), isEmpty);
      // Second sync (relogin pull) must not resurrect it.
      await container.read(syncCoordinatorProvider).syncNow();
      await tester.pumpAndSettle();
      data = container.read(appDataProvider);
      expect(data.khataCommitments.single.status, CommitmentStatus.paid);
      expect(Calc.khataBalance(data, data.khataPeople.single.id), 150000);
    });
  });

  group('due-date confirm', () {
    testWidgets('app open asks de diye; Abhi nahi snoozes, no change', (
      tester,
    ) async {
      final container = await pumpApp(tester, seedDue());
      expect(find.textContaining('Asim'), findsWidgets);
      expect(find.text('Yes, paid'), findsOneWidget);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      final data = container.read(appDataProvider);
      expect(data.khataCommitments.single.isPending, isTrue);
      expect(data.khataCommitments.single.snoozedUntil, isNotNull);
      expect(Calc.khataBalance(data, 'asim'), 250000);
      expect(
        data.khataCommitments.single.needsDueConfirmation(DateTime.now()),
        isFalse,
      );
    });

    testWidgets('Haan de diye creates entry and ends commitment', (
      tester,
    ) async {
      final container = await pumpApp(tester, seedDue());
      await tester.tap(find.text('Yes, paid'));
      await tester.pumpAndSettle();
      final data = container.read(appDataProvider);
      expect(data.khataCommitments.single.status, CommitmentStatus.paid);
      expect(Calc.khataBalance(data, data.khataPeople.single.id), 150000);
      expect(data.khataEntries, hasLength(2));
    });

    test('snoozed commitment has no overdue nag in reminder plan', () {
      final data = seedDue().copyWith(
        khataCommitments: [
          seedDue().khataCommitments.single.copyWith(
            snoozedUntil: DateTime.now().add(const Duration(days: 1)),
          ),
        ],
      );
      final plan = buildReminderPlan(data, DateTime.now());
      expect(
        plan.scheduled.where((n) => n.payload == 'commitment:c1'),
        isEmpty,
      );
    });
  });

  group('back navigation', () {
    testWidgets('tab back goes Home, menu back closes, screen back pops', (
      tester,
    ) async {
      await pumpApp(
        tester,
        seedDue(due: DateTime.now().add(const Duration(days: 3))),
      );
      // Go to Activity, system back -> Home (app does not close).
      await tester.tap(find.text('Activity').last);
      await tester.pumpAndSettle();
      expect(find.text('Search transactions'), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Total balance'), findsOneWidget);
      // Drawer open, back closes drawer.
      await tester.tap(find.byKey(const ValueKey('app_menu_button')).first);
      await tester.pumpAndSettle();
      expect(find.text('Committee / BC'), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Total balance'), findsOneWidget);
      // Pushed screen back pops to shell.
      await tester.tap(find.byKey(const ValueKey('app_menu_button')).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Udhar Khata').first);
      await tester.pumpAndSettle();
      expect(find.text('Total to pay'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Total balance'), findsOneWidget);
    });

    testWidgets('dirty form back asks Save entry / Delete / Keep', (
      tester,
    ) async {
      final container = await pumpApp(
        tester,
        AppData.initial().copyWith(
          settings: const AppSettings(onboarded: true),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('app_menu_button')).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Monthly amount'),
        '20000',
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Save this entry?'), findsOneWidget);
      await tester.tap(find.text('Save entry'));
      await tester.pumpAndSettle();
      expect(find.text('Add budget'), findsNothing);
      expect(container.read(appDataProvider).budgets, hasLength(1));
      expect(
        container.read(appDataProvider).budgets.single.amountMinor,
        2000000,
      );
    });
  });

  group('hamburger menu / Plan contents', () {
    testWidgets('menu has khata/committee/zakat; Plan does not', (
      tester,
    ) async {
      await pumpApp(
        tester,
        AppData.initial().copyWith(
          settings: const AppSettings(onboarded: true),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('app_menu_button')).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Plan'));
      await tester.pumpAndSettle();
      expect(find.text('Budgets'), findsWidgets);
      await tester.scrollUntilVisible(find.text('Savings goals'), 200);
      await tester.scrollUntilVisible(find.text('Bills and recurring'), 200);
      await tester.scrollUntilVisible(find.textContaining('Cash flow'), 200);
      expect(find.text('Udhar Khata'), findsNothing);
      expect(find.text('Committee / BC'), findsNothing);
      expect(find.text('Zakat calculator'), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('app_menu_button')).first);
      await tester.pumpAndSettle();
      expect(find.text('Udhar Khata'), findsWidgets);
      expect(find.text('Committee / BC'), findsWidgets);
      expect(find.text('Zakat calculator'), findsWidgets);
    });
  });

  group('language', () {
    test('strings en/roman/ur + direction', () {
      expect(const AppStrings('en').udharKhata, 'Udhar Khata');
      expect(const AppStrings('roman').availableToSpend, contains('Kharch'));
      expect(const AppStrings('ur').udharKhata, 'ادھار کھاتہ');
      expect(const AppStrings('ur').direction, TextDirection.rtl);
      expect(const AppStrings('roman').direction, TextDirection.ltr);
      expect(
        AppSettings.fromJson(const AppSettings(language: 'ur').toJson())
            .language,
        'ur',
      );
    });

    testWidgets('Urdu mode: RTL, Urdu nav, Nastaliq theme', (tester) async {
      await pumpApp(
        tester,
        AppData.initial().copyWith(
          settings: const AppSettings(onboarded: true, language: 'ur'),
        ),
      );
      expect(find.text('ہوم'), findsWidgets);
      expect(find.text('منصوبہ'), findsNothing); // Plan in menu now
      final context = tester.element(find.text('ہوم').first);
      expect(Directionality.of(context), TextDirection.rtl);
      expect(
        Theme.of(context).textTheme.bodyMedium?.fontFamily,
        'NotoNastaliqUrdu',
      );
    });

    testWidgets('language selector switches to Roman Urdu', (tester) async {
      final container = await pumpApp(
        tester,
        AppData.initial().copyWith(
          settings: const AppSettings(onboarded: true),
        ),
      );
      await tester.tap(find.text('Profile').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('language_selector')),
        200,
      );
      await tester.ensureVisible(find.text('Roman Urdu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Roman Urdu'));
      await tester.pumpAndSettle();
      expect(container.read(appDataProvider).settings.language, 'roman');
    });
  });

  group('splash + skeleton config', () {
    test('native splash/icon files are branded, no Flutter logo refs', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('android:label="AI Money Management"'));
      final v31 = File('android/app/src/main/res/values-v31/styles.xml')
          .readAsStringSync();
      expect(v31, contains('windowSplashScreenAnimatedIcon'));
      expect(v31, contains('@drawable/splash_icon'));
      expect(
        File('android/app/src/main/res/drawable/splash_icon.png').existsSync(),
        isTrue,
      );
      expect(
        File('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml')
            .existsSync(),
        isTrue,
      );
      for (final f in [
        'android/app/src/main/res/drawable/launch_background.xml',
        'android/app/src/main/res/drawable-night/launch_background.xml',
        'android/app/src/main/res/drawable-v21/launch_background.xml',
        'android/app/src/main/res/drawable-night-v21/launch_background.xml',
      ]) {
        final xml = File(f).readAsStringSync();
        expect(xml, contains('@drawable/splash_icon'), reason: f);
        // No raw hex as drawable (Phase 10 build failure).
        expect(xml, isNot(contains('android:drawable="#')), reason: f);
      }
      final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard')
          .readAsStringSync();
      expect(storyboard, contains('AI Money Management'));
      expect(
        File('assets/fonts/NotoNastaliqUrdu.ttf').lengthSync(),
        greaterThan(100000),
      );
    });

    testWidgets('skeleton renders blocks, reduced motion static', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(body: TabSkeleton()),
          ),
        ),
      );
      expect(find.byType(SkeletonBlock), findsWidgets);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  });

  group('guided zakat chat', () {
    test('weight/karat/rate parsing', () {
      expect(parseWeightGrams('2 tola'), closeTo(23.3276, 0.001));
      expect(parseWeightGrams('10 gram'), 10);
      expect(parseWeightGrams('nahi hai'), 0);
      expect(parseWeightGrams('dhai tola'), closeTo(29.1595, 0.001));
      expect(parseKarat('2 tola 22 karat'), 22);
      expect(parseRatePerTolaMinor('382536'), 38253600);
      expect(parseRatePerTolaMinor('3 lakh 82 hazar'), 38200000);
      expect(parseRatePerTolaMinor('4652 per tola'), 465200);
    });

    test('full guided flow computes + saves record values', () {
      // Roman Urdu mode: replies are Roman Urdu (Phase 17 zero leakage).
      currentAppLanguage = 'roman';
      addTearDown(() => currentAppLanguage = 'en');
      final data = seedDue();
      var state = const ZakatChatState();
      var reply = zakatOpeningQuestion(data);
      expect(reply, contains('sona kitna hai'));
      (state, reply) = advanceZakatChat(state, '2 tola 22 karat', data);
      expect(reply, contains('chandi'));
      (state, reply) = advanceZakatChat(state, 'nahi hai', data);
      expect(reply, contains('sarafa'));
      expect(reply, contains('11.6638'));
      (state, reply) = advanceZakatChat(state, '382536', data);
      expect(reply, contains('chandi ka'));
      (state, reply) = advanceZakatChat(state, '4652', data);
      expect(state.step, ZakatChatStep.done);
      final computed = computeZakatFromChat(
        state,
        data,
        DateTime(2026, 12, 28),
      );
      // Pure gold = 2 tola x 22/24 = 21.3836g at 382536/11.6638 per g.
      expect(computed.result.goldValueMinor, greaterThan(70000000));
      expect(computed.reply, contains('fatwa nahi'));
      expect(computed.reply, contains('382,536'));
      expect(computed.record.basis, 'silver');
    });

    testWidgets('chat zakat flow asks, computes, saves, undo removes', (
      tester,
    ) async {
      final container = await pumpApp(
        tester,
        seedDue(due: DateTime.now().add(const Duration(days: 3))),
      );
      await tester.tap(find.byKey(const ValueKey('ai_chat_fab')));
      await tester.pumpAndSettle();
      Future<void> send(String text) async {
        await tester.enterText(
          find.byKey(const ValueKey('ai_chat_input')),
          text,
        );
        await tester.tap(find.byKey(const ValueKey('ai_chat_send')));
        await tester.pumpAndSettle();
      }

      await send('zakat kitni banti hai');
      expect(find.textContaining('how much gold'), findsWidgets);
      await send('nahi hai');
      await send('nahi hai');
      expect(find.textContaining('silver rate'), findsWidgets);
      await send('4652');
      final data = container.read(appDataProvider);
      expect(data.zakatRecords, hasLength(1));
      expect(find.textContaining('Calculation done'), findsWidgets);
      await tester.tap(find.text('Undo').last);
      await tester.pumpAndSettle();
      expect(container.read(appDataProvider).zakatRecords, isEmpty);
    });
  });
}
