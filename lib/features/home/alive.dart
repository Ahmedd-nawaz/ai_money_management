import '../../core/calculations.dart';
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
  final name = first.isEmpty ? 'dost' : first;
  final hour = now.hour;
  final salam = switch (hour) {
    >= 5 && < 12 => 'Subah bakhair',
    >= 12 && < 17 => 'Assalamualaikum',
    >= 17 && < 21 => 'Shaam bakhair',
    _ => 'Assalamualaikum',
  };
  return '$salam, $name 👋';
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
  0 => 'Aaj pehli entry kar dein, hisaab zinda ho jayega',
  1 => 'Is haftay 1 din hisaab update kiya — shuruaat ho gayi',
  >= 5 => 'Is haftay $activeDays din hisaab update — zabardast consistency 🔥',
  _ => 'Is haftay $activeDays din hisaab update kiya',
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
    final name = person?.name ?? 'Kisi';
    final dueDay = DateTime(c.dueAt.year, c.dueAt.month, c.dueAt.day);
    final today = DateTime(now.year, now.month, now.day);
    if (!dueDay.isAfter(today)) {
      return (
        title: c.direction == CommitmentDirection.pay
            ? '$name ko ${fmt(c.amountMinor)} dene ka din hai dost 💸'
            : '$name se ${fmt(c.amountMinor)} lene ka din hai dost',
        detail:
            'Menu (☰) → Udhar Khata mein confirm kar dein, '
            'hisaab khud update ho jayega.',
      );
    }
    if (dueDay.difference(today).inDays <= 2) {
      return (
        title: c.direction == CommitmentDirection.pay
            ? '$name ko ${fmt(c.amountMinor)} dene hain, '
                  '${dueDay.difference(today).inDays == 1 ? 'kal' : 'parso'}'
            : '$name se ${fmt(c.amountMinor)} lene hain, '
                  '${dueDay.difference(today).inDays == 1 ? 'kal' : 'parso'}',
        detail: 'Waqt par yaad dila dunga, fikar na karein.',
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
        title: 'Is mahine aapki committee ki bari hai 🎉',
        detail:
            '${committee.name} ka pot ${fmt(committee.potMinor)} '
            'milne wala hai.',
      );
    }
    return (
      title: '${committee.name} ki qist ${fmt(committee.installmentMinor)}',
      detail:
          'Month $next ki qist baqi hai — AI ko bol dein '
          '"committee ki qist de di", main note kar dunga.',
    );
  }

  // 3. Goal near completion.
  for (final goal in data.goals) {
    if (goal.status == GoalStatus.archived || goal.targetMinor <= 0) continue;
    final remaining = goal.targetMinor - goal.currentMinor;
    if (remaining > 0 && remaining <= goal.targetMinor * 0.25) {
      return (
        title: '${goal.name} sirf ${fmt(remaining)} door hai 🎯',
        detail: 'Thora sa aur, hadaf mukammal ho jayega.',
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
      title: 'Is mahine ab tak ${fmt(spent)} kharch',
      detail: top == null
          ? 'AI se poochhein "is mahine kharch kahan gaya?"'
          : 'Sab se zyada ${top.$1} par (${fmt(top.$2)}). '
                'Tafseel Insights mein hai.',
    );
  }

  // 5. Gentle start.
  return (
    title: 'Aaj ka hisaab shuru karein dost',
    detail:
        'AI button dabaa kar bas bol dein — "500 ka khana khaya" — '
        'entry main khud add kar dunga.',
  );
}
