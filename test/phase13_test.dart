// Phase 13: future khata commitments (Ahmed's Asim bug), committee
// tracker, zakat calculator, 30-day trash, sync section.
import 'dart:convert';

import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/app/strings.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/calculations.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/gemini_service.dart';
import 'package:ai_money_management/features/ai/voice_input.dart';
import 'package:ai_money_management/features/insights/ai_assistant_service.dart';
import 'package:ai_money_management/features/notifications/reminder_plan.dart';
import 'package:ai_money_management/features/sync/sync_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

AppData seedAsim() {
  final cash = Account(
    id: 'cash',
    name: 'Cash',
    type: AccountType.cash,
    preset: 'cash',
  );
  return AppData(
    accounts: [cash],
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
    settings: const AppSettings(onboarded: true, language: 'roman'),
  );
}

void main() {
  final now = DateTime(2026, 12, 27);

  group('future khata obligation parser', () {
    test('30 dec ko asim ko 1000 dene hain = commitment_pay', () {
      final parsed = parseQuickAdd(
        '30 dec ko asim ko 1000 dene hain',
        now: now,
      )!;
      expect(parsed.khataAction, 'commitment_pay');
      expect(parsed.personName, 'Asim');
      expect(parsed.amountMinor, 100000);
      expect(parsed.dueAt, DateTime(2026, 12, 30));
    });

    test('30 dec ko asim se 1000 lene hain = commitment_receive', () {
      final parsed = parseQuickAdd(
        '30 dec ko asim se 1000 lene hain',
        now: now,
      )!;
      expect(parsed.khataAction, 'commitment_receive');
      expect(parsed.dueAt, DateTime(2026, 12, 30));
    });

    test('past tense de diye stays repaid now', () {
      final parsed = parseQuickAdd('asim ko 1000 de diye hain', now: now)!;
      expect(parsed.khataAction, 'given');
      expect(
        resolveKhataKind(parsed.khataAction, 250000),
        KhataKind.repaidGiven,
      );
    });

    test('already taken + wapas karne hain = borrowed with due', () {
      final parsed = parseQuickAdd(
        'asim se 1000 liye thay, 30 dec ko wapas karne hain',
        now: now,
      )!;
      expect(parsed.khataAction, 'borrowed');
      expect(parsed.dueAt, DateTime(2026, 12, 30));
    });

    test('Gemini repaid answer is overridden by commitment guard', () {
      final result = decodeParseResult(
        jsonEncode({
          'transactions': [
            {
              'type': 'expense',
              'amount': 1000,
              'name': 'Repaid — Asim',
              'category': 'Udhar',
              'khataAction': 'repaid_given',
              'personName': 'Asim',
              'dueDate': '2026-12-30',
              'confidence': 0.95,
            },
          ],
        }),
        data: seedAsim(),
        now: now,
        input: '30 dec ko asim ko 1000 dene hain',
      );
      expect(result.transactions.single.khataAction, 'commitment_pay');
      expect(result.transactions.single.amountMinor, 100000);
      expect(result.transactions.single.dueAt, DateTime(2026, 12, 30));
    });
  });

  group('Asim scenario end to end (controller)', () {
    test('balance stays 2500, mark paid -> 1500', () {
      currentAppLanguage = 'roman';
      final container = ProviderContainer(
        overrides: [initialDataProvider.overrideWithValue(seedAsim())],
      );
      addTearDown(container.dispose);
      final controller = container.read(appDataProvider.notifier);
      expect(
        Calc.khataBalance(container.read(appDataProvider), 'asim'),
        250000,
      );

      final commitment = controller.addKhataCommitment(
        personName: 'Asim',
        direction: CommitmentDirection.pay,
        amountMinor: 100000,
        dueAt: DateTime(2026, 12, 30),
      );
      var data = container.read(appDataProvider);
      // No entry, no transaction, balance unchanged.
      expect(data.khataEntries, hasLength(1));
      expect(data.transactions, isEmpty);
      expect(Calc.khataBalance(data, 'asim'), 250000);
      expect(Calc.commitmentsFor(data, 'asim'), hasLength(1));

      // Reminder scheduled day-before + due day.
      final plan = buildReminderPlan(data, DateTime(2026, 12, 27, 10));
      final commitmentReminders = plan.scheduled
          .where((n) => n.kind == ReminderKind.commitment)
          .toList();
      expect(commitmentReminders, hasLength(2));
      expect(commitmentReminders.first.body, contains('Asim ko'));
      expect(commitmentReminders.first.body, contains('dene hain'));

      final entry = controller.markCommitmentPaid(commitment.id);
      expect(entry, isNotNull);
      expect(entry!.kind, KhataKind.repaidGiven);
      data = container.read(appDataProvider);
      expect(Calc.khataBalance(data, 'asim'), 150000);
      expect(data.transactions, hasLength(1));
      expect(data.khataCommitments.single.status, CommitmentStatus.paid);
      // Paid commitment no longer reminds.
      final planAfter = buildReminderPlan(data, DateTime(2026, 12, 27, 10));
      expect(
        planAfter.scheduled.where((n) => n.kind == ReminderKind.commitment),
        isEmpty,
      );
    });

    test('no existing balance: still scheduled payable, balance 0', () {
      final container = ProviderContainer(
        overrides: [initialDataProvider.overrideWithValue(AppData.initial())],
      );
      addTearDown(container.dispose);
      final controller = container.read(appDataProvider.notifier);
      controller.addKhataCommitment(
        personName: 'Asim',
        direction: CommitmentDirection.pay,
        amountMinor: 100000,
        dueAt: DateTime(2026, 12, 30),
      );
      final data = container.read(appDataProvider);
      final person = data.khataPeople.single;
      expect(Calc.khataBalance(data, person.id), 0);
      expect(Calc.commitmentsFor(data, person.id), hasLength(1));
    });
  });

  group('chat Asim scenario', () {
    testWidgets('confirmation says note kar liya, balance unchanged', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          initialDataProvider.overrideWithValue(seedAsim()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          aiServiceProvider.overrideWithValue(_UnconfiguredAi()),
          voiceInputProvider.overrideWithValue(_NoVoice()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MoneyApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ai_chat_fab')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('ai_chat_input')),
        '30 dec ko asim ko 1000 dene hain',
      );
      await tester.tap(find.byKey(const ValueKey('ai_chat_send')));
      await tester.pumpAndSettle();

      final data = container.read(appDataProvider);
      expect(data.khataCommitments, hasLength(1));
      expect(data.khataEntries, hasLength(1)); // only original borrowed
      expect(Calc.khataBalance(data, 'asim'), 250000);
      expect(find.textContaining('Note kar liya dost'), findsWidgets);
      expect(find.textContaining('dene hain, yaad dila dunga'), findsWidgets);
      expect(find.textContaining('Repaid'), findsNothing);

      await tester.tap(find.text('Wapas karein'));
      await tester.pumpAndSettle();
      expect(container.read(appDataProvider).khataCommitments, isEmpty);
      expect(
        Calc.khataBalance(container.read(appDataProvider), 'asim'),
        250000,
      );
    });

    testWidgets('committee create + qist via chat', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          initialDataProvider.overrideWithValue(
            AppData.initial().copyWith(
              settings: const AppSettings(onboarded: true, language: 'roman'),
            ),
          ),
          sharedPreferencesProvider.overrideWithValue(prefs),
          aiServiceProvider.overrideWithValue(_UnconfiguredAi()),
          voiceInputProvider.overrideWithValue(_NoVoice()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MoneyApp(),
        ),
      );
      await tester.pumpAndSettle();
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

      await send(
        'committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai',
      );
      var data = container.read(appDataProvider);
      expect(data.committees, hasLength(1));
      expect(data.committees.single.members, 10);
      expect(data.committees.single.installmentMinor, 500000);
      expect(data.committees.single.myTurn, 6);
      expect(data.committees.single.potMinor, 5000000);
      expect(data.transactions, isEmpty);

      await send('committee ki qist de di');
      data = container.read(appDataProvider);
      expect(data.committeePayments, hasLength(1));
      expect(data.transactions.single.category, kCommitteeCategory);
      // Savings-like: not spending.
      final (start, end) = Calc.periodRange(
        ReportPeriod.monthly,
        DateTime.now(),
      );
      expect(Calc.spentBetween(data, start, end), 0);
    });
  });

  group('committee', () {
    test('schedule, pot, paid count, reminders', () {
      final committee = Committee(
        id: 'c1',
        name: 'Ghar committee',
        members: 10,
        installmentMinor: 500000,
        startDate: DateTime(2027, 1),
        paymentDay: 5,
        myTurn: 6,
      );
      expect(committee.durationMonths, 10);
      expect(committee.potMinor, 5000000);
      expect(committee.dueDateForMonth(1), DateTime(2027, 1, 5));
      expect(committee.turnDate, DateTime(2027, 6, 5));
      expect(committee.endDate, DateTime(2027, 10, 5));

      final data = AppData(
        accounts: [
          Account(
            id: 'cash',
            name: 'Cash',
            type: AccountType.cash,
            preset: 'cash',
          ),
        ],
        committees: [committee],
        settings: const AppSettings(onboarded: true, language: 'roman'),
      );
      final plan = buildReminderPlan(data, DateTime(2027, 1, 1, 10));
      expect(
        plan.scheduled.where((n) => n.kind == ReminderKind.committee),
        isNotEmpty,
      );
    });

    test('mark instalment + pot moves balance, not reports', () {
      final container = ProviderContainer(
        overrides: [
          initialDataProvider.overrideWithValue(
            AppData(
              accounts: [
                Account(
                  id: 'cash',
                  name: 'Cash',
                  type: AccountType.cash,
                  preset: 'cash',
                ),
              ],
              committees: [
                Committee(
                  id: 'c1',
                  name: 'Committee',
                  members: 10,
                  installmentMinor: 500000,
                  startDate: DateTime(2026, 12),
                  paymentDay: 1,
                  myTurn: 6,
                ),
              ],
              settings: const AppSettings(onboarded: true, language: 'roman'),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      final controller = container.read(appDataProvider.notifier);
      controller.markCommitteePayment(
        'c1',
        monthIndex: 1,
        kind: CommitteePaymentKind.instalment,
      );
      // Duplicate mark is idempotent.
      controller.markCommitteePayment(
        'c1',
        monthIndex: 1,
        kind: CommitteePaymentKind.instalment,
      );
      var data = container.read(appDataProvider);
      expect(data.committeePayments, hasLength(1));
      expect(Calc.totalBalance(data), -500000);
      controller.markCommitteePayment(
        'c1',
        monthIndex: 6,
        kind: CommitteePaymentKind.pot,
      );
      data = container.read(appDataProvider);
      expect(Calc.totalBalance(data), 4500000);
      final (start, end) = Calc.periodRange(
        ReportPeriod.monthly,
        DateTime.now(),
      );
      expect(Calc.incomeBetween(data, start, end), 0);
      expect(Calc.spentBetween(data, start, end), 0);
    });

    test('parseCommitteeIntent', () {
      final intent = parseCommitteeIntent(
        'committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai',
      )!;
      expect(intent.members, 10);
      expect(intent.installmentMinor, 500000);
      expect(intent.myTurn, 6);
      expect(
        parseCommitteeIntent('committee ki qist de di')!.isPayment,
        isTrue,
      );
      expect(parseCommitteeIntent('aaj khana khaya'), isNull);
    });
  });

  group('zakat', () {
    ZakatResult calc({
      int cash = 0,
      int bank = 0,
      double goldGrams = 0,
      int goldRate = 0,
      double silverGrams = 0,
      int silverRate = 0,
      int inventory = 0,
      int receivables = 0,
      int investments = 0,
      int debts = 0,
      String basis = 'silver',
    }) => Calc.zakat(
      cashMinor: cash,
      bankMinor: bank,
      goldGrams: goldGrams,
      goldRateMinorPerGram: goldRate,
      silverGrams: silverGrams,
      silverRateMinorPerGram: silverRate,
      inventoryMinor: inventory,
      receivablesMinor: receivables,
      investmentsMinor: investments,
      debtsMinor: debts,
      basis: basis,
    );

    test('silver nisab: above -> 2.5% of whole net', () {
      // Silver rate PKR 300/g -> nisab 612.36*300 = 183,708.
      final r = calc(cash: 100000000, silverRate: 30000);
      expect(r.nisabMinor, 18370800);
      expect(r.eligible, isTrue);
      expect(r.zakatMinor, 2500000); // PKR 25,000 on PKR 1,000,000
    });

    test('below nisab -> no zakat', () {
      final r = calc(cash: 10000000, silverRate: 30000);
      expect(r.eligible, isFalse);
      expect(r.zakatMinor, 0);
    });

    test('gold nisab 87.48g', () {
      // Gold rate PKR 25,000/g -> nisab 87.48*25000 = 2,187,000.
      final r = calc(cash: 300000000, goldRate: 2500000, basis: 'gold');
      expect(r.nisabMinor, 218700000);
      expect(r.eligible, isTrue);
      expect(r.zakatMinor, 7500000);
    });

    test('debts deducted, gold/silver value included, rounding', () {
      final r = calc(
        cash: 50000000,
        goldGrams: 10,
        goldRate: 2500000, // +250,000
        silverGrams: 100,
        silverRate: 30000, // +30,000
        receivables: 10000000, // +100,000 khata lene
        debts: 20000000, // -200,000 khata dene
        basis: 'silver',
      );
      expect(r.grossMinor, 50000000 + 25000000 + 3000000 + 10000000);
      expect(r.netMinor, 68000000);
      expect(r.zakatMinor, 1700000);
    });

    test('missing rate -> nisab 0, no zakat claimed', () {
      final r = calc(cash: 100000000);
      expect(r.nisabMinor, 0);
      expect(r.eligible, isFalse);
      expect(r.zakatMinor, 0);
    });

    test('AI zakat answer grounded + disclaimer', () {
      final answer = const LocalAiAssistantService().answer(
        'zakat kitni banti hai',
        seedAsim(),
        now,
      );
      expect(answer.text, contains('fatwa nahi'));
      expect(answer.text, contains('2,500'));
    });
  });

  group('trash', () {
    test('deleted transaction restores within 30 days', () {
      final container = ProviderContainer(
        overrides: [initialDataProvider.overrideWithValue(AppData.initial())],
      );
      addTearDown(container.dispose);
      final controller = container.read(appDataProvider.notifier);
      final accountId = container.read(appDataProvider).accounts.first.id;
      controller.addTransaction(
        Transaction(
          id: 'tx1',
          name: 'Khana',
          amountMinor: 50000,
          type: TxType.expense,
          category: 'Food & Dining',
          accountId: accountId,
          date: DateTime.now(),
        ),
      );
      controller.deleteTransaction('tx1');
      var data = container.read(appDataProvider);
      expect(data.transactions, isEmpty);
      expect(data.trash, hasLength(1));
      controller.restoreTrash(data.trash.single.id);
      data = container.read(appDataProvider);
      expect(data.transactions, hasLength(1));
      expect(data.trash, isEmpty);
    });
  });

  group('sync phase13 rows', () {
    test('row converters round trip', () {
      final commitment = KhataCommitment(
        id: 'id1',
        personId: 'p1',
        direction: CommitmentDirection.pay,
        amountMinor: 100000,
        dueAt: DateTime(2026, 12, 30),
      );
      final row = commitmentToRow(
        commitment,
        userId: 'u1',
        currencyCode: 'PKR',
        personInCloud: true,
      );
      expect(row['direction'], 'pay');
      final back = commitmentFromRow({
        ...row,
        'updated_at': '2026-12-27T00:00:00Z',
      });
      expect(back.amountMinor, 100000);
      expect(back.direction, CommitmentDirection.pay);

      final committee = Committee(
        id: 'c1',
        name: 'BC',
        members: 10,
        installmentMinor: 500000,
        startDate: DateTime(2027, 1),
        paymentDay: 5,
        myTurn: 6,
      );
      final crow = committeeToRow(committee, userId: 'u1', currencyCode: 'PKR');
      expect(committeeFromRow(crow).potMinor, 5000000);

      final zakat = ZakatRecord(
        id: 'z1',
        createdAt: DateTime(2026, 12, 27),
        netMinor: 100000000,
        nisabMinor: 18370800,
        zakatMinor: 2500000,
      );
      final zrow = zakatToRow(zakat, userId: 'u1', currencyCode: 'PKR');
      expect(zakatFromRow(zrow).zakatMinor, 2500000);
    });

    test('guest merge remaps phase13 records', () {
      final guest = AppData(
        accounts: [
          Account(
            id: 'cash',
            name: 'Cash',
            type: AccountType.cash,
            preset: 'cash',
          ),
        ],
        khataPeople: [KhataPerson(id: 'p1', name: 'Asim')],
        khataCommitments: [
          KhataCommitment(
            id: 'cm1',
            personId: 'p1',
            direction: CommitmentDirection.pay,
            amountMinor: 100000,
            dueAt: DateTime(2026, 12, 30),
          ),
        ],
        committees: [
          Committee(
            id: 'c1',
            name: 'BC',
            members: 10,
            installmentMinor: 500000,
            startDate: DateTime(2027, 1),
            myTurn: 6,
          ),
        ],
        zakatRecords: [
          ZakatRecord(id: 'z1', createdAt: DateTime(2026, 12, 27)),
        ],
      );
      final merge = mergeGuestIntoUser(
        guest: guest,
        existing: null,
        userId: 'u1',
      );
      expect(merge.data.khataCommitments, hasLength(1));
      expect(merge.data.committees, hasLength(1));
      expect(merge.data.zakatRecords, hasLength(1));
      expect(merge.dirtyRecordIds, hasLength(3));
      // Commitment person points at remapped person.
      expect(
        merge.data.khataCommitments.single.personId,
        merge.data.khataPeople.single.id,
      );
    });
  });
}
