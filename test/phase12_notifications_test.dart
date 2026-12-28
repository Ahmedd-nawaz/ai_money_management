// Phase 12: local notification reminder plan, khata due dates,
// and Phase 12 sync columns (preset / due_at / notify_khata).
import 'package:ai_money_management/app/strings.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/khata/khata_screens.dart';
import 'package:ai_money_management/features/notifications/notification_service.dart';
import 'package:ai_money_management/features/notifications/reminder_plan.dart';
import 'package:ai_money_management/features/sync/supabase_remote_store.dart';
import 'package:ai_money_management/features/sync/sync_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  setUp(() => currentAppLanguage = 'roman');
  tearDown(() => currentAppLanguage = 'en');
  final now = DateTime(2026, 12, 27, 10); // 10:00 local

  Bill bill({
    String id = 'bill-1',
    DateTime? dueDate,
    BillState state = BillState.confirmed,
    bool isIncome = false,
  }) => Bill(
    id: id,
    name: 'Electricity',
    amountMinor: 500000,
    dueDate: dueDate ?? DateTime(2026, 12, 30),
    state: state,
    isIncome: isIncome,
  );

  KhataPerson person({String id = 'p1', String name = 'Ahmed'}) =>
      KhataPerson(id: id, name: name);

  KhataEntry entry({
    String id = 'e1',
    String personId = 'p1',
    KhataKind kind = KhataKind.borrowed,
    int amountMinor = 100000,
    DateTime? dueAt,
  }) => KhataEntry(
    id: id,
    personId: personId,
    kind: kind,
    amountMinor: amountMinor,
    dateTime: DateTime(2026, 12, 20),
    dueAt: dueAt,
  );

  group('bill reminders', () {
    test('day before + due day at 9am', () {
      final plan = buildReminderPlan(AppData(bills: [bill()]), now);
      expect(plan.scheduled, hasLength(2));
      expect(plan.scheduled[0].scheduledAt, DateTime(2026, 12, 29, 9));
      expect(plan.scheduled[0].title, 'Bill kal due hai');
      expect(plan.scheduled[0].body, contains('Electricity'));
      expect(plan.scheduled[0].body, contains('30 Dec'));
      expect(plan.scheduled[1].scheduledAt, DateTime(2026, 12, 30, 9));
      expect(plan.scheduled[1].title, 'Bill aaj due hai');
      expect(plan.immediate, isEmpty);
    });

    test('due today before 9am keeps only the due-day slot', () {
      final plan = buildReminderPlan(
        AppData(bills: [bill(dueDate: DateTime(2026, 12, 27))]),
        DateTime(2026, 12, 27, 8),
      );
      expect(plan.scheduled, hasLength(1));
      expect(plan.scheduled.single.scheduledAt, DateTime(2026, 12, 27, 9));
    });

    test('paid, income and detected bills never remind', () {
      final plan = buildReminderPlan(
        AppData(
          bills: [
            bill(id: 'paid', state: BillState.paid),
            bill(id: 'income', isIncome: true),
            bill(id: 'detected', state: BillState.detected),
          ],
        ),
        now,
      );
      expect(plan.isEmpty, isTrue);
    });

    test('notifyBills off means no bill reminders', () {
      final plan = buildReminderPlan(
        AppData(
          bills: [bill()],
          settings: const AppSettings(notifyBills: false),
        ),
        now,
      );
      expect(plan.scheduled, isEmpty);
    });

    test('overdue bill reminds at next 9am, not immediately', () {
      final plan = buildReminderPlan(
        AppData(bills: [bill(dueDate: DateTime(2026, 12, 25))]),
        now,
      );
      expect(plan.scheduled, hasLength(1));
      expect(plan.scheduled.single.scheduledAt, DateTime(2026, 12, 28, 9));
      expect(plan.scheduled.single.title, 'Bill overdue hai');
      expect(plan.scheduled.single.body, contains('25 Dec'));
      expect(plan.immediate, isEmpty);
    });
  });

  group('khata reminders', () {
    test('borrowed: day before + due day, dene hain with balance', () {
      final data = AppData(
        khataPeople: [person()],
        khataEntries: [
          entry(amountMinor: 150000, dueAt: DateTime(2026, 12, 30)),
          entry(id: 'e2', kind: KhataKind.repaidGiven, amountMinor: 50000),
        ],
      );
      final plan = buildReminderPlan(data, now);
      expect(plan.scheduled, hasLength(2));
      expect(plan.scheduled[0].scheduledAt, DateTime(2026, 12, 29, 9));
      expect(
        plan.scheduled[0].body,
        'Kal (30 Dec) Ahmed k PKR 1,000 dene hain.',
      );
      expect(plan.scheduled[1].scheduledAt, DateTime(2026, 12, 30, 9));
      expect(plan.scheduled[1].body, 'Aaj Ahmed k PKR 1,000 dene hain.');
    });

    test('lent: lene hain', () {
      final data = AppData(
        khataPeople: [person()],
        khataEntries: [
          entry(kind: KhataKind.lent, dueAt: DateTime(2026, 12, 30)),
        ],
      );
      final plan = buildReminderPlan(data, now);
      expect(plan.scheduled, hasLength(2));
      expect(plan.scheduled[1].body, 'Aaj Ahmed se PKR 1,000 lene hain.');
    });

    test('settled balance never reminds, even with a due date', () {
      final data = AppData(
        khataPeople: [person()],
        khataEntries: [
          entry(dueAt: DateTime(2026, 12, 30)),
          entry(id: 'e2', kind: KhataKind.repaidGiven),
        ],
      );
      expect(buildReminderPlan(data, now).isEmpty, isTrue);
      expect(khataDueFor(data, 'p1'), isNull);
    });

    test('overdue khata reminds at next 9am', () {
      final data = AppData(
        khataPeople: [person()],
        khataEntries: [entry(dueAt: DateTime(2026, 12, 26))],
      );
      final plan = buildReminderPlan(data, now);
      expect(plan.scheduled, hasLength(1));
      expect(plan.scheduled.single.scheduledAt, DateTime(2026, 12, 28, 9));
      expect(plan.scheduled.single.title, 'Udhar overdue hai');
      expect(plan.scheduled.single.body, contains('dene thay'));
    });

    test('earliest due date in the owed direction wins', () {
      final data = AppData(
        khataPeople: [person()],
        khataEntries: [
          entry(id: 'e1', dueAt: DateTime(2027, 1, 10)),
          entry(id: 'e2', dueAt: DateTime(2026, 12, 30)),
          // Lent entry due date is ignored while balance says dene.
          entry(
            id: 'e3',
            kind: KhataKind.lent,
            amountMinor: 10000,
            dueAt: DateTime(2026, 12, 28),
          ),
        ],
      );
      expect(khataDueFor(data, 'p1'), DateTime(2026, 12, 30));
    });

    test('notifyKhata off means no khata reminders', () {
      final data = AppData(
        khataPeople: [person()],
        khataEntries: [entry(dueAt: DateTime(2026, 12, 30))],
        settings: const AppSettings(notifyKhata: false),
      );
      expect(buildReminderPlan(data, now).scheduled, isEmpty);
    });
  });

  group('budget and goal immediate alerts', () {
    AppData budgetData(int spentMinor, {AppSettings? settings}) => AppData(
      budgets: [const Budget(id: 'b1', amountMinor: 1000000)],
      transactions: [
        Transaction(
          id: 't1',
          name: 'Groceries',
          amountMinor: spentMinor,
          type: TxType.expense,
          category: 'Groceries',
          accountId: 'a1',
          date: DateTime(2026, 12, 10),
        ),
      ],
      settings: settings ?? const AppSettings(),
    );

    test('80% and 100% thresholds', () {
      final at80 = buildReminderPlan(budgetData(850000), now);
      expect(at80.immediate, hasLength(1));
      expect(at80.immediate.single.title, 'Budget 80% use ho gaya');

      final at100 = buildReminderPlan(budgetData(1050000), now);
      expect(at100.immediate, hasLength(1));
      expect(at100.immediate.single.title, 'Budget khatam ho gaya');
      expect(at100.immediate.single.id, isNot(at80.immediate.single.id));

      expect(buildReminderPlan(budgetData(500000), now).immediate, isEmpty);
    });

    test('quiet hours suppress immediate alerts at night', () {
      final plan = buildReminderPlan(
        budgetData(850000, settings: const AppSettings(quietHours: true)),
        DateTime(2026, 12, 27, 23),
      );
      expect(plan.immediate, isEmpty);
    });

    test('goal milestone only when notifyGoals is on', () {
      const goal = SavingsGoal(
        id: 'g1',
        name: 'MacBook',
        targetMinor: 1000000,
        currentMinor: 800000,
      );
      expect(
        buildReminderPlan(const AppData(goals: [goal]), now).immediate,
        isEmpty,
      );
      final plan = buildReminderPlan(
        const AppData(goals: [goal], settings: AppSettings(notifyGoals: true)),
        now,
      );
      expect(plan.immediate, hasLength(1));
      expect(plan.immediate.single.title, 'Goal 75% complete ho gaya');
    });
  });

  group('deterministic ids and fake service', () {
    test('same data produces the same ids; ids are positive', () {
      final data = AppData(
        bills: [bill()],
        khataPeople: [person()],
        khataEntries: [entry(dueAt: DateTime(2026, 12, 30))],
      );
      final first = buildReminderPlan(data, now);
      final second = buildReminderPlan(data, now);
      expect(
        first.scheduled.map((n) => n.id).toList(),
        second.scheduled.map((n) => n.id).toList(),
      );
      for (final n in first.scheduled) {
        expect(n.id, greaterThan(0));
      }
      expect(reminderId('bill:x:due'), reminderId('bill:x:due'));
      expect(reminderId('bill:x:due'), isNot(reminderId('bill:x:before')));
    });

    test('fake shows each immediate alert once, replaces scheduled', () async {
      final fake = FakeNotificationService();
      final plan = buildReminderPlan(
        AppData(
          bills: [bill()],
          budgets: [const Budget(id: 'b1', amountMinor: 100000)],
          transactions: [
            Transaction(
              id: 't1',
              name: 'x',
              amountMinor: 90000,
              type: TxType.expense,
              category: 'Other',
              accountId: 'a1',
              date: DateTime(2026, 12, 5),
            ),
          ],
        ),
        now,
      );
      await fake.applyPlan(plan);
      await fake.applyPlan(plan);
      expect(fake.applyCount, 2);
      expect(fake.scheduled, hasLength(2));
      expect(fake.shownImmediate, hasLength(1));
      expect(await fake.requestPermission(), isTrue);
      expect(fake.permissionRequests, 1);
    });
  });

  group('khata due label', () {
    test('upcoming / today / tomorrow / overdue, both directions', () {
      expect(
        khataDueLabel(
          dueAt: DateTime(2026, 12, 30),
          balanceMinor: 100000,
          now: now,
        ),
        '30 Dec ko dene hain',
      );
      expect(
        khataDueLabel(
          dueAt: DateTime(2026, 12, 30),
          balanceMinor: -100000,
          now: now,
        ),
        '30 Dec ko lene hain',
      );
      expect(
        khataDueLabel(
          dueAt: DateTime(2026, 12, 27),
          balanceMinor: 100000,
          now: now,
        ),
        'Aaj dene hain',
      );
      expect(
        khataDueLabel(
          dueAt: DateTime(2026, 12, 28),
          balanceMinor: -100000,
          now: now,
        ),
        'Kal lene hain',
      );
      expect(
        khataDueLabel(
          dueAt: DateTime(2026, 12, 25),
          balanceMinor: 100000,
          now: now,
        ),
        'Overdue — 25 Dec ko dene thay',
      );
    });

    test('settled or no due date hides the label', () {
      expect(
        khataDueLabel(dueAt: DateTime(2026, 12, 25), balanceMinor: 0, now: now),
        isNull,
      );
      expect(khataDueLabel(dueAt: null, balanceMinor: 100, now: now), isNull);
    });
  });

  group('Phase 12 sync rows', () {
    test('account preset + wallet type round-trip', () {
      const account = Account(
        id: 'a1',
        name: 'Easypaisa',
        type: AccountType.wallet,
        preset: 'easypaisa',
      );
      final row = accountToRow(account, userId: 'u1', currencyCode: 'PKR');
      expect(row['preset'], 'easypaisa');
      expect(row['type'], 'wallet');
      final restored = accountFromRow(row);
      expect(restored.preset, 'easypaisa');
      expect(restored.type, AccountType.wallet);
    });

    test('khata due_at round-trip', () {
      final due = DateTime(2026, 12, 30);
      final row = khataEntryToRow(
        entry(dueAt: due),
        userId: 'u1',
        currencyCode: 'PKR',
        transactionInCloud: false,
        accountInCloud: false,
      );
      expect(row['due_at'], due.toUtc().toIso8601String());
      expect(khataEntryFromRow(row).dueAt, due);
    });

    test('rows without Phase 12 columns parse as null (old database)', () {
      final account = accountFromRow({
        'id': 'a1',
        'name': 'Cash',
        'type': 'cash',
        'opening_balance_minor': 0,
        'included_in_overview': true,
      });
      expect(account.preset, isNull);

      final restored = khataEntryFromRow({
        'id': 'e1',
        'person_id': 'p1',
        'kind': 'borrowed',
        'amount_minor': 100000,
        'occurred_at': '2026-12-20T00:00:00.000Z',
        'note': '',
      });
      expect(restored.dueAt, isNull);
    });

    test('stripPhase12Columns removes only Phase 12 keys', () {
      final stripped = stripPhase12Columns([
        {'id': 'a1', 'name': 'Cash', 'preset': 'cash'},
        {'id': 'e1', 'due_at': '2026-12-30', 'amount_minor': 5},
        {'user_id': 'u1', 'notify_khata': true, 'notify_bills': false},
      ]);
      expect(stripped[0], {'id': 'a1', 'name': 'Cash'});
      expect(stripped[1], {'id': 'e1', 'amount_minor': 5});
      expect(stripped[2], {'user_id': 'u1', 'notify_bills': false});
    });

    test('isMissingColumnError matches 42703 / PGRST204 only', () {
      expect(
        isMissingColumnError(
          const PostgrestException(message: 'x', code: '42703'),
        ),
        isTrue,
      );
      expect(
        isMissingColumnError(
          const PostgrestException(message: 'x', code: 'PGRST204'),
        ),
        isTrue,
      );
      expect(
        isMissingColumnError(
          const PostgrestException(message: 'x', code: '42501'),
        ),
        isFalse,
      );
      expect(isMissingColumnError(Exception('nope')), isFalse);
    });
  });
}
