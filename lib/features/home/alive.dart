// ignore_for_file: prefer_interpolation_to_compose_strings
import '../../core/calculations.dart';
import '../../app/strings.dart';
import '../../core/models.dart';
import '../../core/money.dart';

/// Phase 15 "alive" Home (Ahmed: app mein jaan ho, interact karne
/// ka dil kare — mashooqa ke WhatsApp message ki tarah foran khule).
/// Research: docs/RESEARCH_PHASE15_ALIVE.md. The ethical version:
/// personal relevance (real name/amount/date), one useful insight,
/// forgiving consistency instead of a fragile streak, warm dost
/// copy — never shame, fake urgency or guilt.

/// Time-of-day Roman Urdu greeting with the user's first name.
String aliveGreeting(DateTime now, String? displayName) {
  final first = (displayName ?? '').trim().split(' ').first;
  final name = first.isEmpty ? tr('friend') : first;
  final hour = now.hour;
  final salam = switch (hour) {
    >= 5 && < 12 => 'Good morning',
    >= 12 && < 17 => 'Assalamualaikum',
    >= 17 && < 21 => 'Good evening',
    _ => 'Assalamualaikum',
  };
  return trTemplate('{salam}, {name} 👋', {'salam': tr(salam), 'name': name});
}

/// Forgiving consistency: distinct days with an entry in the last
/// 7 days (today included). Rest days never punish — no fragile
/// streak to break, no reset-to-zero shame.
int activeDaysThisWeek(AppData data, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final days = <DateTime>{};
  for (final t in data.transactions) {
    final day = DateTime(t.date.year, t.date.month, t.date.day);
    if (!day.isBefore(today.subtract(const Duration(days: 6))) &&
        !day.isAfter(today)) {
      days.add(day);
    }
  }
  return days.length;
}

String consistencyLine(int activeDays) => switch (activeDays) {
  0 => tr('Make your first entry today and your records come alive'),
  1 => tr('Updated your records 1 day this week — a good start'),
  >= 5 => trTemplate(
    'Updated your records {days} days this week — great consistency 🔥',
    {'days': '$activeDays'},
  ),
  _ => trTemplate('Updated your records {days} days this week', {
    'days': '$activeDays',
  }),
};

/// One living insight, ranked by real urgency (research: one card
/// that answers what changed, why it matters, what to do — random
/// rotating tips teach users to ignore it).
({String title, String detail}) aliveInsight(AppData data, DateTime now) {
  final currency = data.settings.currencyCode;
  String fmt(int minor) => Money.format(minor, currency);

  // 1. Khata due today / overdue.
  final due = data.khataCommitments.where((c) => c.isPending).toList()
    ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  for (final c in due) {
    final person = data.khataPeople
        .where((p) => p.id == c.personId)
        .firstOrNull;
    final name = person?.name ?? tr('Someone');
    final dueDay = DateTime(c.dueAt.year, c.dueAt.month, c.dueAt.day);
    final today = DateTime(now.year, now.month, now.day);
    if (!dueDay.isAfter(today)) {
      return (
        title: c.direction == CommitmentDirection.pay
            ? trTemplate('Today is the day to pay {name} {amount}, friend 💸', {
                'name': name,
                'amount': fmt(c.amountMinor),
              })
            : trTemplate(
                'Today is the day to receive {amount} from {name}, friend',
                {'name': name, 'amount': fmt(c.amountMinor)},
              ),
        detail: tr(
          'Confirm in Menu (☰) → Udhar Khata and your records update themselves.',
        ),
      );
    }
    if (dueDay.difference(today).inDays <= 2) {
      return (
        title: c.direction == CommitmentDirection.pay
            ? trTemplate('Pay {name} {amount} {when}', {
                'name': name,
                'amount': fmt(c.amountMinor),
                'when': tr(
                  dueDay.difference(today).inDays == 1
                      ? 'tomorrow'
                      : 'day after tomorrow',
                ),
              })
            : trTemplate('Receive {amount} from {name} {when}', {
                'name': name,
                'amount': fmt(c.amountMinor),
                'when': tr(
                  dueDay.difference(today).inDays == 1
                      ? 'tomorrow'
                      : 'day after tomorrow',
                ),
              }),
        detail: tr('I will remind you in time, do not worry.'),
      );
    }
    break;
  }

  // 2. Committee qist / bari this month.
  for (final committee in data.committees) {
    final next = Calc.committeeNextMonth(data, committee);
    if (next == null) continue;
    if (next == committee.myTurn) {
      return (
        title: tr('This month is your committee turn 🎉'),
        detail: trTemplate('The {name} pot of {amount} is coming your way.', {
          'name': committee.name,
          'amount': fmt(committee.potMinor),
        }),
      );
    }
    return (
      title: trTemplate('{name} instalment {amount}', {
        'name': committee.name,
        'amount': fmt(committee.installmentMinor),
      }),
      detail: trTemplate(
        'Month {month} instalment is due — tell the AI "committee ki qist de di" and I will note it.',
        {'month': '$next'},
      ),
    );
  }

  // 3. Goal near completion.
  for (final goal in data.goals) {
    if (goal.status == GoalStatus.archived || goal.targetMinor <= 0) continue;
    final remaining = goal.targetMinor - goal.currentMinor;
    if (remaining > 0 && remaining <= goal.targetMinor * 0.25) {
      return (
        title: trTemplate('{name} is only {amount} away 🎯', {
          'name': goal.name,
          'amount': fmt(remaining),
        }),
        detail: tr('A little more and the goal is complete.'),
      );
    }
  }

  // 4. This month's spending snapshot (real numbers only).
  final (start, end) = Calc.periodRange(ReportPeriod.monthly, now);
  final spent = Calc.spentBetween(data, start, end);
  if (spent > 0) {
    final categories = Calc.categoryBreakdown(data, start, end);
    final top = categories.isEmpty ? null : categories.first;
    return (
      title: trTemplate('Spent {amount} so far this month', {
        'amount': fmt(spent),
      }),
      detail: top == null
          ? tr('Ask the AI "where did this month\'s money go?"')
          : trTemplate(
              'Most on {category} ({amount}). Details are in Insights.',
              {'category': tr(top.$1), 'amount': fmt(top.$2)},
            ),
    );
  }

  // 5. Gentle start.
  return (
    title: tr('Start today\'s records, friend'),
    detail: tr(
      'Tap the AI button and just say — "500 ka khana khaya" — I will add the entry myself.',
    ),
  );
}
