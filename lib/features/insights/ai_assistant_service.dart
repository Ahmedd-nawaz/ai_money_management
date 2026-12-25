import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';

/// AI assistant boundary.
///
/// Phase 0 uses [LocalAiAssistantService]: a deterministic engine that
/// answers only from recorded data, states the date range, and shows
/// the figures behind every claim. No external AI API key ships in the
/// app. A later phase can add a backend AI implementation behind this
/// interface (keys stay on the server) without changing the UI.
abstract interface class AiAssistantService {
  AiAnswer answer(String question, AppData data, DateTime now);
}

class AiAnswer {
  const AiAnswer({
    required this.text,
    required this.dateRangeLabel,
    this.evidence = const [],
  });

  final String text;
  final String dateRangeLabel;

  /// Supporting figures/transactions behind the answer.
  final List<String> evidence;
}

class LocalAiAssistantService implements AiAssistantService {
  const LocalAiAssistantService();

  static const List<String> suggestedQuestions = [
    'Where did I spend the most this month?',
    'How much did I spend this week?',
    'Give me my monthly report',
    'Which bills are coming up?',
    'How much can I safely spend?',
    'Am I on track with my budgets?',
    'How are my savings goals doing?',
  ];

  @override
  AiAnswer answer(String question, AppData data, DateTime now) {
    final q = question.toLowerCase();
    final currency = data.settings.currencyCode;
    String fmt(int minor) => Money.format(minor, currency);

    if (data.transactions.isEmpty &&
        !q.contains('bill') &&
        !q.contains('goal') &&
        !q.contains('budget')) {
      return const AiAnswer(
        text:
            'I do not have any recorded transactions yet, so I cannot '
            'answer from your data. Add income or an expense first and '
            'ask me again — I only ever use figures you recorded.',
        dateRangeLabel: 'No data recorded yet',
      );
    }

    // Category-specific spending, e.g. "how much on groceries".
    for (final category in kCategories) {
      final key = category.toLowerCase().split(' ').first;
      if (q.contains(key) && (q.contains('spend') || q.contains('spent'))) {
        final period = q.contains('week')
            ? ReportPeriod.weekly
            : q.contains('year')
            ? ReportPeriod.yearly
            : ReportPeriod.monthly;
        final (start, end) = Calc.periodRange(period, now);
        final spent = Calc.spentBetween(data, start, end, category: category);
        final matches =
            data.transactions
                .where(
                  (t) =>
                      t.category == category &&
                      t.status == TxStatus.posted &&
                      !t.date.isBefore(start) &&
                      t.date.isBefore(end),
                )
                .toList()
              ..sort((a, b) => b.date.compareTo(a.date));
        return AiAnswer(
          text:
              'You spent ${fmt(spent)} on $category '
              '${Calc.periodLabel(period).toLowerCase()} (net of refunds).',
          dateRangeLabel:
              '${formatDate(start)} – ${formatDate(end.subtract(const Duration(days: 1)))}',
          evidence: matches
              .take(5)
              .map(
                (t) =>
                    '${formatDate(t.date)} · ${t.name} · ${fmt(t.signedMinor)}',
              )
              .toList(),
        );
      }
    }

    if (q.contains('where') ||
        q.contains('most') ||
        q.contains('top') ||
        q.contains('biggest')) {
      final (start, end) = Calc.periodRange(ReportPeriod.monthly, now);
      final categories = Calc.categoryBreakdown(data, start, end);
      if (categories.isEmpty) {
        return const AiAnswer(
          text: 'No spending recorded this month yet.',
          dateRangeLabel: 'This month',
        );
      }
      final total = categories.fold<int>(0, (s, e) => s + e.$2);
      final (topCategory, topAmount) = categories.first;
      final share = total > 0
          ? (topAmount / total * 100).toStringAsFixed(0)
          : '0';
      return AiAnswer(
        text:
            '$topCategory is where most of your money went this month: '
            '${fmt(topAmount)}, about $share% of net spending.',
        dateRangeLabel: 'This month',
        evidence: categories
            .take(5)
            .map((e) => '${e.$1} · ${fmt(e.$2)}')
            .toList(),
      );
    }

    if (q.contains('report') ||
        q.contains('summary') ||
        q.contains('summarize') ||
        q.contains('summarise')) {
      final period = q.contains('week')
          ? ReportPeriod.weekly
          : q.contains('year')
          ? ReportPeriod.yearly
          : ReportPeriod.monthly;
      final income = Calc.incomeForPeriod(data, period, now);
      final spent = Calc.spentForPeriod(data, period, now);
      final net = income - spent;
      final rate = income > 0
          ? ' Savings rate: ${(net / income * 100).toStringAsFixed(0)}% of income.'
          : '';
      return AiAnswer(
        text:
            '${Calc.periodLabel(period)} you earned ${fmt(income)} and '
            'spent ${fmt(spent)} (net of refunds), a difference of '
            '${fmt(net)}.$rate',
        dateRangeLabel: Calc.periodLabel(period),
        evidence: [
          'Income · ${fmt(income)}',
          'Spending (expenses − refunds) · ${fmt(spent)}',
          'Difference · ${fmt(net)}',
        ],
      );
    }

    if (q.contains('bill') || q.contains('due') || q.contains('upcoming')) {
      final bills = Calc.upcomingBills(data, now);
      if (bills.isEmpty) {
        return const AiAnswer(
          text:
              'No confirmed bills are due in the next 30 days. Add '
              'recurring bills in Plan and I will track them here.',
          dateRangeLabel: 'Next 30 days',
        );
      }
      final total = bills.fold<int>(0, (s, b) => s + b.amountMinor);
      return AiAnswer(
        text:
            '${bills.length} confirmed bill(s) totalling ${fmt(total)} '
            'are due in the next 30 days.',
        dateRangeLabel: 'Next 30 days',
        evidence: bills
            .map(
              (b) =>
                  '${b.name} · ${fmt(b.amountMinor)} · due ${formatDate(b.dueDate)}',
            )
            .toList(),
      );
    }

    if (q.contains('safely') ||
        q.contains('available') ||
        q.contains('can i spend')) {
      final a = Calc.availableToSpend(data, now);
      return AiAnswer(
        text:
            'You can safely spend about ${fmt(a.availableMinor)} right '
            'now, after confirmed bills, goal pace, and your buffer.',
        dateRangeLabel: 'Today, bills due in next 30 days',
        evidence: [
          'Total balance · ${fmt(a.balanceMinor)}',
          'Upcoming confirmed bills (${a.billCount}) · −${fmt(a.upcomingBillsMinor)}',
          'Savings goal pace · −${fmt(a.goalPaceMinor)}',
          'Safety buffer · −${fmt(a.bufferMinor)}',
          'Available to spend · ${fmt(a.availableMinor)}',
        ],
      );
    }

    if (q.contains('budget')) {
      if (data.budgets.isEmpty) {
        return const AiAnswer(
          text:
              'You have no budgets yet. Create one in Plan and I will '
              'report progress against it here.',
          dateRangeLabel: 'This month',
        );
      }
      final lines = data.budgets.map((b) {
        final spent = Calc.budgetSpent(data, b, now);
        final effective = Calc.effectiveBudget(data, b, now);
        return '${b.title} · ${fmt(spent)} of ${fmt(effective)}';
      }).toList();
      final over = data.budgets
          .where((b) => Calc.budgetRemaining(data, b, now) < 0)
          .length;
      return AiAnswer(
        text: over == 0
            ? 'All budgets are within their limits this month.'
            : '$over budget(s) are over their limit this month.',
        dateRangeLabel: 'This month',
        evidence: lines,
      );
    }

    if (q.contains('goal') || q.contains('saving')) {
      if (data.goals.isEmpty) {
        return const AiAnswer(
          text:
              'You have no savings goals yet. Add one in Plan with a '
              'target amount and date and I will track the pace.',
          dateRangeLabel: 'Today',
        );
      }
      final lines = data.goals.map((g) {
        final pace = Calc.goalMonthlyPace(g, now);
        final paceText = pace == null ? '' : ' · pace ${fmt(pace)}/month';
        return '${g.name} · ${fmt(g.currentMinor)} of '
            '${fmt(g.targetMinor)}$paceText';
      }).toList();
      return AiAnswer(
        text: 'Here is where your savings goals stand.',
        dateRangeLabel: 'Today',
        evidence: lines,
      );
    }

    if (q.contains('balance') || q.contains('how much do i have')) {
      final balance = Calc.totalBalance(data);
      final included = data.accounts.where((a) => a.includedInOverview).length;
      return AiAnswer(
        text: 'Your total balance is ${fmt(balance)}.',
        dateRangeLabel: 'Today',
        evidence: [
          'Starting balance · ${fmt(data.settings.startingBalanceMinor)}',
          'Included accounts · $included of ${data.accounts.length}',
          'Pending transactions are excluded until posted.',
        ],
      );
    }

    if (q.contains('week')) {
      final spent = Calc.spentForPeriod(data, ReportPeriod.weekly, now);
      final income = Calc.incomeForPeriod(data, ReportPeriod.weekly, now);
      return AiAnswer(
        text:
            'This week you earned ${fmt(income)} and spent '
            '${fmt(spent)} (net of refunds).',
        dateRangeLabel: 'This week (Mon–Sun)',
        evidence: ['Income · ${fmt(income)}', 'Spending · ${fmt(spent)}'],
      );
    }

    return const AiAnswer(
      text:
          'I can answer questions about your recorded spending, income, '
          'bills, budgets, goals, balance, and available-to-spend. '
          'Try one of the suggested questions — I never guess figures '
          'that are not in your records.',
      dateRangeLabel: 'Your recorded data',
    );
  }
}

/// Result of parsing a quick-add phrase like "spent 1200 on groceries".
class QuickAddParse {
  const QuickAddParse({
    required this.type,
    required this.amountMinor,
    required this.name,
    required this.category,
  });

  final TxType type;
  final int amountMinor;
  final String name;
  final String category;
}

/// Deterministic quick-add parser. Returns null when the phrase does
/// not clearly contain an amount and a description.
QuickAddParse? parseQuickAdd(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final lower = text.toLowerCase();

  final amountMatch = RegExp(r'(\d[\d,]*\.?\d*)').firstMatch(lower);
  if (amountMatch == null) return null;
  final amountMinor = Money.parseToMinor(amountMatch.group(1)!);
  if (amountMinor == null) return null;

  var type = TxType.expense;
  if (RegExp(r'\b(earned|received|income|salary|got paid)\b').hasMatch(lower)) {
    type = TxType.income;
  } else if (RegExp(r'\b(refund|refunded)\b').hasMatch(lower)) {
    type = TxType.refund;
  }

  // Description: text after "on"/"for", else the words around the amount.
  var description = '';
  final onMatch = RegExp(r'\b(?:on|for)\s+(.+)$').firstMatch(lower);
  if (onMatch != null) {
    description = onMatch.group(1)!.trim();
  } else {
    description = lower
        .replaceAll(amountMatch.group(0)!, ' ')
        .replaceAll(
          RegExp(
            r'\b(spent|paid|bought|earned|received|income|refund|refunded|pkr|rs\.?|usd|eur|gbp)\b',
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
  if (description.isEmpty) return null;

  final name = description[0].toUpperCase() + description.substring(1);
  return QuickAddParse(
    type: type,
    amountMinor: amountMinor,
    name: name,
    category: guessCategory(description, type),
  );
}

String guessCategory(String description, TxType type) {
  final d = description.toLowerCase();
  if (type == TxType.income) {
    if (d.contains('salary')) return 'Salary';
    return 'Business';
  }
  const hints = <String, List<String>>{
    'Groceries': ['grocer', 'supermarket', 'vegetable', 'fruit', 'milk'],
    'Food & Dining': [
      'coffee',
      'restaurant',
      'lunch',
      'dinner',
      'breakfast',
      'food',
      'pizza',
      'burger',
      'tea',
    ],
    'Transport': ['taxi', 'uber', 'fuel', 'petrol', 'bus', 'train', 'ride'],
    'Rent & Home': ['rent', 'home', 'furniture'],
    'Bills & Utilities': [
      'electric',
      'water',
      'internet',
      'phone bill',
      'utility',
      'gas bill',
    ],
    'Shopping': ['shopping', 'clothes', 'shoes', 'amazon'],
    'Health': ['medicine', 'doctor', 'pharmacy', 'hospital'],
    'Education': ['course', 'book', 'school', 'tuition'],
    'Entertainment': ['movie', 'game', 'netflix', 'concert'],
    'Travel': ['flight', 'hotel', 'airport', 'trip'],
  };
  for (final entry in hints.entries) {
    if (entry.value.any(d.contains)) return entry.key;
  }
  return 'Other';
}
