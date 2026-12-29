// ignore_for_file: prefer_interpolation_to_compose_strings
/// Pure reminder-plan builder (Phase 12 local notifications).
///
/// Given the current [AppData] and `now`, produces the complete set
/// of notifications that should exist. The app re-runs this on start
/// and after every data change and hands the plan to a
/// [NotificationService] (see notification_service.dart), which
/// replaces all pending scheduled notifications with the plan's
/// scheduled items and shows the plan's immediate items once each.
/// Keeping this pure makes every rule unit-testable without a device.
///
/// Rules:
/// * Bills (settings.notifyBills): confirmed, unpaid, expense bills
///   get a reminder the day before the due date and on the due date,
///   both at 09:00 local. Paid bills and expected-income entries
///   never remind. Detected (unconfirmed) bills do not remind.
/// * Khata (settings.notifyKhata): one reminder pair per person —
///   day before + due date at 09:00 — using the earliest due date
///   among their borrowed/lent entries that matches the direction
///   of the current balance, with the current balance as the amount
///   ("Aaj Ahmed k PKR 1,000 dene hain"). A settled (zero) balance
///   never reminds, whatever due dates old entries carry.
/// * Overdue bill/khata (due date reached, 09:00 slot already past,
///   still unpaid/owed): one reminder at the next 09:00. Because
///   the plan is rebuilt on every app open/data change, this acts
///   as a daily 09:00 nag until the bill is paid / balance settles,
///   instead of firing immediately on every app open.
/// * Budgets (settings.notifyBudgets): immediate alert when this
///   month's spending crosses 80% and again at 100% of the effective
///   budget. Checked on every reschedule (app start + data change),
///   so crossing while the app is open alerts at once and crossing
///   while it is closed alerts on next open. The service shows each
///   immediate id once (id includes budget + month + threshold), so
///   it never repeats within the month.
/// * Goals (settings.notifyGoals, default off): immediate alert at
///   the highest milestone reached (50% / 75% / 100%), shown once
///   per goal + milestone by the same dedup.
/// * Quiet hours (settings.quietHours): scheduled reminders are at
///   09:00, already outside the 22:00–07:00 quiet window, so they
///   are never shifted. Immediate budget/goal alerts are suppressed
///   inside the window (not marked shown) and fire on the first
///   reschedule after 07:00 if still crossed.
///
/// Notification ids are deterministic (FNV-1a hash of a stable key),
/// so rescheduling replaces the same OS notification instead of
/// piling up duplicates.
library;

import '../../core/calculations.dart';
import '../../app/strings.dart';
import '../../core/models.dart';
import '../../core/money.dart';

enum ReminderKind { bill, khata, budget, goal, commitment, committee, zakat }

class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.payload,
    this.scheduledAt,
  });

  /// Deterministic OS notification id (see [reminderId]).
  final int id;
  final ReminderKind kind;
  final String title;
  final String body;

  /// e.g. `bill:<id>`, `khata:<personId>` — for future tap routing;
  /// tapping currently just opens the app.
  final String payload;

  /// Local time to fire. Null means "show immediately (once)".
  final DateTime? scheduledAt;

  bool get isImmediate => scheduledAt == null;

  @override
  String toString() =>
      'PlannedNotification($id, $kind, "$title", at: $scheduledAt)';
}

class ReminderPlan {
  const ReminderPlan({required this.scheduled, required this.immediate});

  final List<PlannedNotification> scheduled;
  final List<PlannedNotification> immediate;

  bool get isEmpty => scheduled.isEmpty && immediate.isEmpty;
}

/// Deterministic 31-bit positive id from a stable key (FNV-1a).
/// Same record + same slot always maps to the same OS notification.
int reminderId(String key) {
  var hash = 0x811c9dc5;
  for (final unit in key.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  final id = hash & 0x7fffffff;
  return id == 0 ? 1 : id;
}

/// The khata due date that currently matters for one person: the
/// earliest [KhataEntry.dueAt] among borrowed entries when the
/// balance says "dene hain" (positive), or among lent entries when
/// it says "lene hain" (negative). Null when settled or no entry in
/// the owed direction carries a due date. Shared by the reminder
/// plan and the khata UI highlight so both always agree.
DateTime? khataDueFor(AppData data, String personId) {
  final balance = Calc.khataBalance(data, personId);
  if (balance == 0) return null;
  final kind = balance > 0 ? KhataKind.borrowed : KhataKind.lent;
  DateTime? earliest;
  for (final entry in data.khataEntries) {
    if (entry.personId != personId || entry.kind != kind) continue;
    final due = entry.dueAt;
    if (due == null) continue;
    if (earliest == null || due.isBefore(earliest)) earliest = due;
  }
  return earliest;
}

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime _nineAm(DateTime d) => DateTime(d.year, d.month, d.day, 9);

/// Next 09:00 strictly after [now] (today's if still ahead).
DateTime _nextNineAm(DateTime now) {
  final today = _nineAm(now);
  return today.isAfter(now) ? today : today.add(const Duration(days: 1));
}

bool _inQuietWindow(DateTime now) => now.hour >= 22 || now.hour < 7;

String _shortDate(DateTime d) => '${d.day} ${monthName(d.month)}';

/// Day-before + due-day 09:00 slots for [dueDate] that are still in
/// the future. Empty when both slots have passed (overdue handling
/// is the caller's job).
List<({String slot, DateTime at})> _dueSlots(DateTime dueDate, DateTime now) {
  final due = _day(dueDate);
  return [
    for (final (slot, at) in [
      ('before', _nineAm(due.subtract(const Duration(days: 1)))),
      ('due', _nineAm(due)),
    ])
      if (at.isAfter(now)) (slot: slot, at: at),
  ];
}

ReminderPlan buildReminderPlan(AppData data, DateTime now) {
  final settings = data.settings;
  final currency = settings.currencyCode;
  final scheduled = <PlannedNotification>[];
  final immediate = <PlannedNotification>[];

  // ---- Bills ------------------------------------------------------
  if (settings.notifyBills) {
    for (final bill in data.bills) {
      if (bill.isIncome || bill.state != BillState.confirmed) continue;
      final amount = Money.format(bill.amountMinor, currency);
      final slots = _dueSlots(bill.dueDate, now);
      for (final (:slot, :at) in slots) {
        scheduled.add(
          PlannedNotification(
            id: reminderId('bill:${bill.id}:$slot'),
            kind: ReminderKind.bill,
            title: tr(
              slot == 'before' ? 'Bill due tomorrow' : 'Bill due today',
            ),
            body: slot == 'before'
                ? trTemplate('{name} — {amount} is due tomorrow ({date}).', {
                    'name': bill.name,
                    'amount': amount,
                    'date': _shortDate(bill.dueDate),
                  })
                : trTemplate('{name} — {amount} is due today.', {
                    'name': bill.name,
                    'amount': amount,
                  }),
            payload: 'bill:${bill.id}',
            scheduledAt: at,
          ),
        );
      }
      if (slots.isEmpty && !_day(bill.dueDate).isAfter(_day(now))) {
        scheduled.add(
          PlannedNotification(
            id: reminderId('bill:${bill.id}:overdue'),
            kind: ReminderKind.bill,
            title: tr('Bill overdue hai'),
            body: trTemplate(
              '{name} — {amount} was due on {date}. Mark it paid.',
              {
                'name': bill.name,
                'amount': amount,
                'date': _shortDate(bill.dueDate),
              },
            ),
            payload: 'bill:${bill.id}',
            scheduledAt: _nextNineAm(now),
          ),
        );
      }
    }
  }

  // ---- Udhar Khata -------------------------------------------------
  if (settings.notifyKhata) {
    for (final person in data.khataPeople) {
      final balance = Calc.khataBalance(data, person.id);
      final due = khataDueFor(data, person.id);
      if (balance == 0 || due == null) continue;
      final amount = Money.format(balance.abs(), currency);
      final dene = balance > 0;
      final slots = _dueSlots(due, now);
      for (final (:slot, :at) in slots) {
        scheduled.add(
          PlannedNotification(
            id: reminderId(
              'khata:${person.id}:$slot:${_day(due).toIso8601String()}',
            ),
            kind: ReminderKind.khata,
            title: tr('Udhar wapsi yaad dehani'),
            body: switch ((slot, dene)) {
              ('before', true) => trTemplate(
                'Tomorrow ({date}) you have to pay {name} {amount}.',
                {
                  'date': _shortDate(due),
                  'name': person.name,
                  'amount': amount,
                },
              ),
              ('before', false) => trTemplate(
                'Tomorrow ({date}) you have to receive {amount} from {name}.',
                {
                  'date': _shortDate(due),
                  'name': person.name,
                  'amount': amount,
                },
              ),
              (_, true) => trTemplate(
                'Today you have to pay {name} {amount}.',
                {'name': person.name, 'amount': amount},
              ),
              (_, false) => trTemplate(
                'Today you have to receive {amount} from {name}.',
                {'name': person.name, 'amount': amount},
              ),
            },
            payload: 'khata:${person.id}',
            scheduledAt: at,
          ),
        );
      }
      if (slots.isEmpty && !_day(due).isAfter(_day(now))) {
        scheduled.add(
          PlannedNotification(
            id: reminderId(
              'khata:${person.id}:overdue:${_day(due).toIso8601String()}',
            ),
            kind: ReminderKind.khata,
            title: tr('Udhar overdue hai'),
            body: dene
                ? trTemplate(
                    'You had to pay {name} {amount} on {date} — it is overdue.',
                    {
                      'name': person.name,
                      'amount': amount,
                      'date': _shortDate(due),
                    },
                  )
                : trTemplate(
                    'You had to receive {amount} from {name} on {date} — it is overdue.',
                    {
                      'name': person.name,
                      'amount': amount,
                      'date': _shortDate(due),
                    },
                  ),
            payload: 'khata:${person.id}',
            scheduledAt: _nextNineAm(now),
          ),
        );
      }
    }
  }

  // ---- Phase 13 commitments (independent of current balance) ----
  if (settings.notifyKhata) {
    for (final c in data.khataCommitments.where((c) => c.isPending)) {
      final person = data.khataPeople
          .where((p) => p.id == c.personId)
          .firstOrNull;
      if (person == null) continue;
      final amount = Money.format(c.amountMinor, currency);
      final pay = c.direction == CommitmentDirection.pay;
      final slots = _dueSlots(c.dueAt, now);
      for (final (:slot, :at) in slots) {
        scheduled.add(
          PlannedNotification(
            id: reminderId('commitment:${c.id}:$slot'),
            kind: ReminderKind.commitment,
            // Phase 15 alive copy: person + amount + dost tone,
            // like a message you open at once — never generic.
            title: switch ((slot, pay)) {
              ('before', true) => trTemplate(
                'Tomorrow you pay {name} {amount}, friend 💸',
                {'name': person.name, 'amount': amount},
              ),
              ('before', false) => trTemplate(
                'Tomorrow you receive {amount} from {name}, friend',
                {'name': person.name, 'amount': amount},
              ),
              (_, true) => trTemplate(
                'Today is the day to pay {name} {amount}, friend 💸',
                {'name': person.name, 'amount': amount},
              ),
              (_, false) => trTemplate(
                'Today is the day to receive {amount} from {name}, friend',
                {'name': person.name, 'amount': amount},
              ),
            },
            body: pay
                ? trTemplate(
                    'You have to pay {name} {amount} — do not forget, friend. Tap Mark paid here and I will update your records.',
                    {'name': person.name, 'amount': amount},
                  )
                : trTemplate(
                    'You have to receive {amount} from {name} — confirm here when it arrives and I will update your records.',
                    {'name': person.name, 'amount': amount},
                  ),
            payload: 'commitment:${c.id}',
            scheduledAt: at,
          ),
        );
      }
      // Phase 14: "abhi nahi" snooze silences the overdue nag
      // until the snooze date; then it asks again.
      final snoozed =
          c.snoozedUntil != null && _day(c.snoozedUntil!).isAfter(_day(now));
      if (!snoozed && slots.isEmpty && !_day(c.dueAt).isAfter(_day(now))) {
        scheduled.add(
          PlannedNotification(
            id: reminderId('commitment:${c.id}:overdue'),
            kind: ReminderKind.commitment,
            title: pay
                ? trTemplate('You had to pay {name} {amount}, friend', {
                    'name': person.name,
                    'amount': amount,
                  })
                : trTemplate(
                    'You had to receive {amount} from {name}, friend',
                    {'name': person.name, 'amount': amount},
                  ),
            body: pay
                ? tr('Paid it? Confirm in one tap and your records are clear.')
                : tr(
                    'Received it? Confirm in one tap and your records are clear.',
                  ),
            payload: 'commitment:${c.id}',
            scheduledAt: _nextNineAm(now),
          ),
        );
      }
    }
  }

  // ---- Phase 13 committee ----
  if (settings.notifyCommittee) {
    for (final committee in data.committees) {
      final next = Calc.committeeNextMonth(data, committee);
      if (next != null) {
        final due = committee.dueDateForMonth(next);
        final amount = Money.format(committee.installmentMinor, currency);
        final slots = _dueSlots(due, now);
        for (final (:slot, :at) in slots) {
          scheduled.add(
            PlannedNotification(
              id: reminderId('committee:${committee.id}:$next:$slot'),
              kind: ReminderKind.committee,
              title: slot == 'before'
                  ? tr('Committee qist tomorrow')
                  : tr('Committee qist today'),
              body: trTemplate(
                '{name} month {month} instalment {amount} is due {when}.',
                {
                  'name': committee.name,
                  'month': '$next',
                  'amount': amount,
                  'when': slot == 'before'
                      ? trTemplate('tomorrow ({date})', {
                          'date': _shortDate(due),
                        })
                      : tr('today'),
                },
              ),
              payload: 'committee:${committee.id}',
              scheduledAt: at,
            ),
          );
        }
        if (slots.isEmpty && !_day(due).isAfter(_day(now))) {
          scheduled.add(
            PlannedNotification(
              id: reminderId('committee:${committee.id}:$next:overdue'),
              kind: ReminderKind.committee,
              title: tr('Committee qist overdue hai'),
              body: trTemplate(
                '{name} month {month} instalment {amount} was due on {date}.',
                {
                  'name': committee.name,
                  'month': '$next',
                  'amount': Money.format(committee.installmentMinor, currency),
                  'date': _shortDate(due),
                },
              ),
              payload: 'committee:${committee.id}',
              scheduledAt: _nextNineAm(now),
            ),
          );
        }
      }
      if (!Calc.committeePotReceived(data, committee.id)) {
        final turn = committee.turnDate;
        for (final (:slot, :at) in _dueSlots(turn, now)) {
          scheduled.add(
            PlannedNotification(
              id: reminderId('committee:${committee.id}:turn:$slot'),
              kind: ReminderKind.committee,
              title: tr('Committee ki bari!'),
              body: slot == 'before'
                  ? trTemplate(
                      'Tomorrow ({date}) is your turn in {name} — you will receive the pot {amount}.',
                      {
                        'date': _shortDate(turn),
                        'name': committee.name,
                        'amount': Money.format(committee.potMinor, currency),
                      },
                    )
                  : trTemplate(
                      'Today is your turn in {name} — you will receive the pot {amount}.',
                      {
                        'name': committee.name,
                        'amount': Money.format(committee.potMinor, currency),
                      },
                    ),
              payload: 'committee:${committee.id}',
              scheduledAt: at,
            ),
          );
        }
      }
    }
  }

  // ---- Phase 13 zakat anniversary ----
  final zakat = data.zakatRecords
      .where((z) => z.anniversary != null)
      .firstOrNull;
  if (zakat != null) {
    var anniversary = DateTime(
      now.year,
      zakat.anniversary!.month,
      zakat.anniversary!.day,
    );
    if (_day(anniversary).isBefore(_day(now))) {
      anniversary = DateTime(
        now.year + 1,
        zakat.anniversary!.month,
        zakat.anniversary!.day,
      );
    }
    for (final (:slot, :at) in _dueSlots(anniversary, now)) {
      scheduled.add(
        PlannedNotification(
          id: reminderId('zakat:${zakat.id}:$slot:${anniversary.year}'),
          kind: ReminderKind.zakat,
          title: tr('Zakat ka waqt qareeb hai'),
          body: slot == 'before'
              ? trTemplate(
                  'Tomorrow ({date}) is your zakat anniversary — calculate it in the calculator.',
                  {'date': _shortDate(anniversary)},
                )
              : tr(
                  'Today is your zakat anniversary — calculate it in the calculator.',
                ),
          payload: 'zakat:${zakat.id}',
          scheduledAt: at,
        ),
      );
    }
  }

  // ---- Budgets + goals (immediate, shown once) ---------------------
  final quietNow = settings.quietHours && _inQuietWindow(now);
  if (!quietNow) {
    if (settings.notifyBudgets) {
      final monthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      for (final budget in data.budgets) {
        final effective = Calc.effectiveBudget(data, budget, now);
        if (effective <= 0) continue;
        final spent = Calc.budgetSpent(data, budget, now);
        final ratio = spent / effective;
        final threshold = ratio >= 1
            ? 100
            : ratio >= 0.8
            ? 80
            : null;
        if (threshold == null) continue;
        immediate.add(
          PlannedNotification(
            id: reminderId('budget:${budget.id}:$monthKey:$threshold'),
            kind: ReminderKind.budget,
            title: threshold == 100
                ? tr('Budget finished')
                : tr('Budget 80% used'),
            body: threshold == 100
                ? trTemplate(
                    '{title}: {spent} / {limit} this month — over the limit.',
                    {
                      'title': budget.title,
                      'spent': Money.format(spent, currency),
                      'limit': Money.format(effective, currency),
                    },
                  )
                : trTemplate('{title}: {spent} / {limit} this month.', {
                    'title': budget.title,
                    'spent': Money.format(spent, currency),
                    'limit': Money.format(effective, currency),
                  }),
            payload: 'budget:${budget.id}',
          ),
        );
      }
    }
    if (settings.notifyGoals) {
      for (final goal in data.goals) {
        if (goal.status != GoalStatus.active || goal.targetMinor <= 0) {
          continue;
        }
        final progress = goal.progress;
        final milestone = progress >= 1
            ? 100
            : progress >= 0.75
            ? 75
            : progress >= 0.5
            ? 50
            : null;
        if (milestone == null) continue;
        immediate.add(
          PlannedNotification(
            id: reminderId('goal:${goal.id}:$milestone'),
            kind: ReminderKind.goal,
            title: milestone == 100
                ? tr('Goal complete ho gaya')
                : trTemplate('Goal {pct}% complete', {'pct': '$milestone'}),
            body: trTemplate('{name}: {saved} / {target} saved.', {
              'name': goal.name,
              'saved': Money.format(goal.currentMinor, currency),
              'target': Money.format(goal.targetMinor, currency),
            }),
            payload: 'goal:${goal.id}',
          ),
        );
      }
    }
  }

  scheduled.sort((a, b) => a.scheduledAt!.compareTo(b.scheduledAt!));
  return ReminderPlan(scheduled: scheduled, immediate: immediate);
}
