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

  // Ahmed 2026-12-27: keep example chips few and small.
  static const List<String> suggestedQuestions = [
    'Is mahine khana par kitna kharcha hua?',
    'How much can I safely spend?',
    'Which bills are coming up?',
  ];

  @override
  AiAnswer answer(String question, AppData data, DateTime now) {
    final q = question.toLowerCase();
    final currency = data.settings.currencyCode;
    String fmt(int minor) => Money.format(minor, currency);

    // Udhar Khata balance question, e.g. "Ahmed ko kitne dene hain?"
    if (q.contains('dene') ||
        q.contains('lene') ||
        q.contains('udhar') ||
        q.contains('khata')) {
      for (final person in data.khataPeople) {
        if (q.contains(person.name.toLowerCase())) {
          final balance = Calc.khataBalance(data, person.id);
          final text = balance > 0
              ? '${person.name} ko ${fmt(balance)} dene hain.'
              : balance < 0
              ? '${person.name} se ${fmt(-balance)} lene hain.'
              : '${person.name} ke saath hisaab barabar hai — '
                    'kuch dena lena nahi.';
          return AiAnswer(text: text, dateRangeLabel: 'Udhar Khata');
        }
      }
      final (dene, lene) = Calc.khataTotals(data);
      return AiAnswer(
        text:
            'Udhar Khata: kul ${fmt(dene)} dene hain aur '
            '${fmt(lene)} lene hain.',
        dateRangeLabel: 'Udhar Khata',
      );
    }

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
    this.note = '',
    this.date,
    this.khataAction,
    this.personName,
  });

  final TxType type;
  final int amountMinor;
  final String name;
  final String category;
  final String note;
  final DateTime? date;

  /// Udhar direction when the phrase is about a person:
  /// 'borrowed' | 'lent' | 'repaid_given' | 'repaid_received' |
  /// 'given' | 'received'. The last two are generic ("Ahmed ko
  /// 2000 de diye") and resolve against the person's current
  /// khata balance via [resolveKhataKind].
  final String? khataAction;
  final String? personName;
}

/// Resolves a generic khata action against the person's current
/// balance (positive = I owe them). "Ahmed ko de diye" repays when
/// I owe Ahmed, otherwise it is a new loan out. "Ahmed ne diye /
/// se milay" is a repayment received when Ahmed owes me, otherwise
/// plain income (null = not a khata entry).
KhataKind? resolveKhataKind(String? action, int personBalanceMinor) {
  return switch (action) {
    'borrowed' => KhataKind.borrowed,
    'lent' => KhataKind.lent,
    'repaid_given' => KhataKind.repaidGiven,
    'repaid_received' => KhataKind.repaidReceived,
    'given' => personBalanceMinor > 0 ? KhataKind.repaidGiven : KhataKind.lent,
    'received' => personBalanceMinor < 0 ? KhataKind.repaidReceived : null,
    _ => null,
  };
}

/// True when the message reads as a question about records rather
/// than a transaction to add.
bool isQuestionLike(String input) {
  final q = input.toLowerCase();
  return q.contains('?') ||
      RegExp(
        r'\b(kitna|kitne|kitni|how much|how many|kab|kya|report|'
        r'summary|balance|dene hain|lene hain|baki|baqi|where|which|'
        r'can i|am i)\b',
      ).hasMatch(q);
}

const Set<String> _notPersonNames = {
  'aaj',
  'kal',
  'parso',
  'mene',
  'maine',
  'mein',
  'main',
  'us',
  'uss',
  'un',
  'woh',
  'yeh',
  'bank',
  'cash',
  'easypaisa',
  'jazzcash',
  'account',
  'ghar',
  'doston',
  'dost',
};

String? _personBefore(String lower, String marker) {
  final match = RegExp(r'([a-z]+)\s+' + marker + r'\b').firstMatch(lower);
  if (match == null) return null;
  final name = match.group(1)!;
  if (_notPersonNames.contains(name) || name.length < 2) return null;
  return name[0].toUpperCase() + name.substring(1);
}

/// Udhar direction detection (Ahmed's examples):
/// - "Ahmed se 5000 udhar liye hain aaj" -> borrowed, Ahmed
/// - "Ahmed ko 2000 de diye hain" -> given, Ahmed
/// - "Ahmed ko 2000 wapas kar diye" -> repaid_given
/// - "Ahmed ne 2000 wapas kar diye" -> repaid_received
(String, String)? detectKhataAction(String lower) {
  final hasWapas = lower.contains('wapas');
  final hasUdhar = lower.contains('udhar') || lower.contains('qarz');
  final koPerson = _personBefore(lower, 'ko');
  final sePerson = _personBefore(lower, 'se');
  final nePerson = _personBefore(lower, 'ne');
  final gave = RegExp(
    r'\b(de diye|de diya|de di|diye hain|diya hai|diye|diya)\b',
  ).hasMatch(lower);
  final took = RegExp(r'\b(liye hain|liya hai|liye|liya|li)\b').hasMatch(lower);
  final got = RegExp(r'\b(milay|mile|mil gaye|mil gaya|mil gayi)\b')
      .hasMatch(lower);

  if (hasWapas && koPerson != null && (gave || lower.contains('kar'))) {
    return ('repaid_given', koPerson);
  }
  if (hasWapas && (nePerson != null || sePerson != null)) {
    return ('repaid_received', (nePerson ?? sePerson)!);
  }
  if (hasWapas && got && sePerson != null) {
    return ('repaid_received', sePerson);
  }
  if (hasUdhar && took && sePerson != null) return ('borrowed', sePerson);
  if (hasUdhar && gave && koPerson != null) return ('lent', koPerson);
  if (took && sePerson != null && !lower.contains('khana')) {
    return ('borrowed', sePerson);
  }
  if (gave && koPerson != null) return ('given', koPerson);
  if ((gave && nePerson != null) || (got && sePerson != null)) {
    return ('received', (nePerson ?? sePerson)!);
  }
  return null;
}

/// Deterministic quick-add parser. Returns null when the phrase does
/// not clearly contain an amount and a description.
QuickAddParse? parseQuickAdd(String input, {DateTime? now}) {
  final text = input.trim();
  if (text.isEmpty) return null;
  final lower = text.toLowerCase();
  final today = now ?? DateTime.now();

  // Amount with optional multiplier: 2000, 2k, 2 hazar, 1.5 lakh.
  final amountMatch = RegExp(r'(\d[\d,]*\.?\d*)\s*(k|hazar|hazaar|lakh|lac)?\b')
      .firstMatch(lower);
  if (amountMatch == null) return null;
  var amountMinor = Money.parseToMinor(amountMatch.group(1)!);
  if (amountMinor == null) return null;
  final multiplier = switch (amountMatch.group(2)) {
    'k' || 'hazar' || 'hazaar' => 1000,
    'lakh' || 'lac' => 100000,
    _ => 1,
  };
  amountMinor *= multiplier;

  // Udhar Khata direction first: "Ahmed se 5000 udhar liye" is
  // money in from Ahmed, "Ahmed ko 2000 de diye" is money out.
  final khata = detectKhataAction(lower);
  if (khata != null) {
    final (action, person) = khata;
    final moneyIn =
        action == 'borrowed' ||
        action == 'repaid_received' ||
        action == 'received';
    var khataDate = DateTime(today.year, today.month, today.day);
    if (RegExp(r'\bparso\b').hasMatch(lower)) {
      khataDate = khataDate.subtract(const Duration(days: 2));
    } else if (RegExp(r'\bkal\b').hasMatch(lower)) {
      khataDate = khataDate.subtract(const Duration(days: 1));
    }
    return QuickAddParse(
      type: moneyIn ? TxType.income : TxType.expense,
      amountMinor: amountMinor,
      name: switch (action) {
        'borrowed' => 'Udhar liye — $person',
        'lent' => 'Udhar diye — $person',
        'repaid_given' => 'Udhar wapas kiye — $person',
        'repaid_received' => 'Udhar wapas milay — $person',
        'given' => '$person ko diye',
        _ => '$person se milay',
      },
      category: kUdharCategory,
      note: text,
      date: khataDate,
      khataAction: action,
      personName: person,
    );
  }

  var type = TxType.expense;
  if (RegExp(
    r'\b(earned|received|income|salary|got paid|tankhwa|tankhwah|mil gayi|mil gaye|milay|mile|kamaye|aayi|aaye)\b',
  ).hasMatch(lower)) {
    type = TxType.income;
  } else if (RegExp(r'\b(refund|refunded|wapas mil)\b').hasMatch(lower)) {
    type = TxType.refund;
  } else if (RegExp(r'\b(transfer|bheje|bheja)\b').hasMatch(lower) &&
      lower.contains('account')) {
    type = TxType.transfer;
  }

  // Date cues (Roman Urdu): aaj = today, kal/parso in past context.
  var date = DateTime(today.year, today.month, today.day);
  if (RegExp(r'\bparso\b').hasMatch(lower)) {
    date = date.subtract(const Duration(days: 2));
  } else if (RegExp(r'\bkal\b').hasMatch(lower)) {
    date = date.subtract(const Duration(days: 1));
  }

  // Description: text after "on"/"for", else the words around the
  // amount with filler (English + Roman Urdu) removed.
  var description = '';
  final onMatch = RegExp(r'\b(?:on|for)\s+(.+)$').firstMatch(lower);
  if (onMatch != null) {
    description = onMatch.group(1)!.trim();
  } else {
    description = lower
        .replaceAll(amountMatch.group(0)!, ' ')
        .replaceAll(
          RegExp(
            r'\b(spent|paid|bought|earned|received|income|refund|refunded|pkr|rs\.?|rupay|rupaye|usd|eur|gbp|aaj|kal|parso|mene|maine|mein|ne|ka|ki|ke|ko|par|se|tha|thi|thay|hai|hain|liya|liye|li|diya|diye|di|khaya|khaye|khana|kha)\b',
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
  // Category from the full sentence (khana -> Food & Dining even
  // when the cleaned description lost the keyword).
  final category = type == TxType.transfer
      ? 'Transfer'
      : guessCategory(lower, type);
  if (description.isEmpty) {
    if (category == 'Other') return null;
    description = category;
  }

  final name = description[0].toUpperCase() + description.substring(1);
  return QuickAddParse(
    type: type,
    amountMinor: amountMinor,
    name: name,
    category: category,
    note: text,
    date: date,
  );
}

String guessCategory(String description, TxType type) {
  final d = description.toLowerCase();
  if (type == TxType.income) {
    if (d.contains('salary') || d.contains('tankhwa')) return 'Salary';
    return 'Business';
  }
  const hints = <String, List<String>>{
    'Groceries': [
      'grocer',
      'supermarket',
      'vegetable',
      'fruit',
      'milk',
      'rashan',
      'sabzi',
    ],
    'Food & Dining': [
      'coffee',
      'khana',
      'treat',
      'chai',
      'biryani',
      'nashta',
      'restaurant',
      'lunch',
      'dinner',
      'breakfast',
      'food',
      'pizza',
      'burger',
      'tea',
    ],
    'Transport': [
      'taxi',
      'uber',
      'fuel',
      'petrol',
      'bus',
      'train',
      'ride',
      'rickshaw',
      'careem',
    ],
    'Rent & Home': ['rent', 'home', 'furniture', 'kiraya'],
    'Bills & Utilities': [
      'electric',
      'water',
      'internet',
      'phone bill',
      'utility',
      'gas bill',
      'bijli',
      'bill bhara',
    ],
    'Shopping': ['shopping', 'clothes', 'shoes', 'amazon'],
    'Health': ['medicine', 'doctor', 'pharmacy', 'hospital', 'dawaai', 'dawai'],
    'Education': ['course', 'book', 'school', 'tuition'],
    'Entertainment': ['movie', 'game', 'netflix', 'concert'],
    'Travel': ['flight', 'hotel', 'airport', 'trip'],
  };
  for (final entry in hints.entries) {
    if (entry.value.any(d.contains)) return entry.key;
  }
  return 'Other';
}
