import '../../app/strings.dart';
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
  static List<String> get suggestedQuestions => [
    tr('How much did I spend on food this month?'),
    tr('How much can I safely spend?'),
    tr('Which bills are coming up?'),
  ];

  @override
  AiAnswer answer(String question, AppData data, DateTime now) {
    final q = question.toLowerCase();
    final currency = data.settings.currencyCode;
    if (isGreeting(question)) {
      return AiAnswer(
        text: greetingReply(question),
        dateRangeLabel: tr('Chat'),
      );
    }
    String fmt(int minor) => Money.format(minor, currency);

    if (q.contains('zakat')) {
      final latest = data.zakatRecords.isEmpty ? null : data.zakatRecords.first;
      final (dene, lene) = Calc.khataTotals(data);
      final accountsTotal = Calc.totalBalance(data);
      if (latest == null) {
        return AiAnswer(
          text: trTemplate(
            'Zakat is calculated in the Zakat calculator in the menu (☰), friend — '
            "the app fetches today's gold/silver rate itself, I never invent a live rate. "
            'Right now your cash is {total}, to receive in the ledger {receivables} '
            'and to pay {debts} (debt is subtracted from zakatable wealth). '
            'These are prefilled in the calculator. This is only a calculator, not a fatwa — '
            'please confirm with a scholar.',
            {
              'total': fmt(accountsTotal),
              'receivables': fmt(lene),
              'debts': fmt(dene),
            },
          ),
          dateRangeLabel: tr('Zakat calculator'),
        );
      }
      return AiAnswer(
        text: trTemplate(
          'By your last saved zakat calculation, zakatable wealth was '
          '{net}, nisab {nisab} ({basis} basis), and zakat was {zakat}. '
          'Right now cash is {total}, to receive {receivables}, to pay {debts} — '
          'for a fresh calculation write here "how much zakat is due", I will ask gold/silver and calculate. '
          'This is only a calculator, not a fatwa — please confirm with a scholar.',
          {
            'net': fmt(latest.netMinor),
            'nisab': fmt(latest.nisabMinor),
            'basis': tr(latest.basis),
            'zakat': fmt(latest.zakatMinor),
            'total': fmt(accountsTotal),
            'receivables': fmt(lene),
            'debts': fmt(dene),
          },
        ),
        dateRangeLabel: tr('Zakat calculator'),
      );
    }
    if (q.contains('committee') || q.contains('bc ')) {
      if (data.committees.isEmpty) {
        return AiAnswer(
          text: tr(
            'There is no committee record yet, friend. Create one from the menu (☰), or write: "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai".',
          ),
          dateRangeLabel: tr('Committee'),
        );
      }
      final lines = [
        for (final c in data.committees)
          trTemplate(
            '{name}: {members} members, {instalment} every month, pot {pot}, my turn month {turn} ({date}), {paid}/{members} instalments paid.',
            {
              'name': c.name,
              'members': '${c.members}',
              'instalment': fmt(c.installmentMinor),
              'pot': fmt(c.potMinor),
              'turn': '${c.myTurn}',
              'date': formatDate(c.turnDate),
              'paid': '${Calc.committeePaidCount(data, c.id)}',
            },
          ),
      ];
      return AiAnswer(text: lines.join('\n'), dateRangeLabel: tr('Committee'));
    }

    // Udhar Khata balance question, e.g. "Ahmed ko kitne dene hain?"
    if (q.contains('dene') ||
        q.contains('lene') ||
        q.contains('udhar') ||
        q.contains('khata')) {
      for (final person in data.khataPeople) {
        if (q.contains(person.name.toLowerCase())) {
          final balance = Calc.khataBalance(data, person.id);
          final text = balance > 0
              ? trTemplate('You have to pay {name} {amount}.', {
                  'name': person.name,
                  'amount': fmt(balance),
                })
              : balance < 0
              ? trTemplate('You have to receive {amount} from {name}.', {
                  'name': person.name,
                  'amount': fmt(-balance),
                })
              : trTemplate(
                  'You are settled up with {name} — nothing to pay or receive.',
                  {'name': person.name},
                );
          return AiAnswer(text: text, dateRangeLabel: tr('Udhar Khata'));
        }
      }
      final (dene, lene) = Calc.khataTotals(data);
      return AiAnswer(
        text: trTemplate(
          'Udhar Khata: {pay} to pay in total and {receive} to receive.',
          {'pay': fmt(dene), 'receive': fmt(lene)},
        ),
        dateRangeLabel: tr('Udhar Khata'),
      );
    }

    if (data.transactions.isEmpty &&
        !q.contains('bill') &&
        !q.contains('goal') &&
        !q.contains('budget')) {
      return AiAnswer(
        text: tr(
          'I do not have any recorded transactions yet, so I cannot answer from your data. Add your first income or expense, then I will answer from your own numbers, promise! I never invent figures.',
        ),
        dateRangeLabel: tr('No data recorded yet'),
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
          text: trTemplate(
            'You spent {amount} on {category} {period} (net of refunds).',
            {
              'amount': fmt(spent),
              'category': tr(category),
              'period': Calc.periodLabel(period).toLowerCase(),
            },
          ),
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
        return AiAnswer(
          text: tr('No spending recorded this month yet.'),
          dateRangeLabel: tr('This month'),
        );
      }
      final total = categories.fold<int>(0, (s, e) => s + e.$2);
      final (topCategory, topAmount) = categories.first;
      final share = total > 0
          ? (topAmount / total * 100).toStringAsFixed(0)
          : '0';
      return AiAnswer(
        text: trTemplate(
          '{category} is where most of your money went this month: {amount}, about {share}% of net spending.',
          {
            'category': tr(topCategory),
            'amount': fmt(topAmount),
            'share': share,
          },
        ),
        dateRangeLabel: tr('This month'),
        evidence: categories
            .take(5)
            .map((e) => '${tr(e.$1)} · ${fmt(e.$2)}')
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
          ? trTemplate(' Savings rate: {pct}% of income.', {
              'pct': (net / income * 100).toStringAsFixed(0),
            })
          : '';
      return AiAnswer(
        text:
            trTemplate(
              '{period} you earned {income} and spent {spent} (net of refunds), a difference of {net}.',
              {
                'period': Calc.periodLabel(period),
                'income': fmt(income),
                'spent': fmt(spent),
                'net': fmt(net),
              },
            ) +
            rate,
        dateRangeLabel: Calc.periodLabel(period),
        evidence: [
          trTemplate('Income · {amount}', {'amount': fmt(income)}),
          trTemplate('Spending (expenses − refunds) · {amount}', {
            'amount': fmt(spent),
          }),
          trTemplate('Difference · {amount}', {'amount': fmt(net)}),
        ],
      );
    }

    if (q.contains('bill') || q.contains('due') || q.contains('upcoming')) {
      final bills = Calc.upcomingBills(data, now);
      if (bills.isEmpty) {
        return AiAnswer(
          text: tr(
            'No confirmed bills are due in the next 30 days. Add recurring bills in Plan and I will track them here.',
          ),
          dateRangeLabel: tr('Next 30 days'),
        );
      }
      final total = bills.fold<int>(0, (s, b) => s + b.amountMinor);
      return AiAnswer(
        text: trTemplate(
          '{count} confirmed bill(s) totalling {total} are due in the next 30 days.',
          {'count': '${bills.length}', 'total': fmt(total)},
        ),
        dateRangeLabel: tr('Next 30 days'),
        evidence: bills
            .map(
              (b) => trTemplate('{name} · {amount} · due {date}', {
                'name': b.name,
                'amount': fmt(b.amountMinor),
                'date': formatDate(b.dueDate),
              }),
            )
            .toList(),
      );
    }

    if (q.contains('safely') ||
        q.contains('available') ||
        q.contains('can i spend')) {
      final a = Calc.availableToSpend(data, now);
      return AiAnswer(
        text: trTemplate(
          'You can safely spend about {amount} right now, after confirmed bills, goal pace, and your buffer.',
          {'amount': fmt(a.availableMinor)},
        ),
        dateRangeLabel: tr('Today, bills due in next 30 days'),
        evidence: [
          trTemplate('Total balance · {amount}', {
            'amount': fmt(a.balanceMinor),
          }),
          trTemplate('Upcoming confirmed bills ({count}) · −{amount}', {
            'count': '${a.billCount}',
            'amount': fmt(a.upcomingBillsMinor),
          }),
          trTemplate('Savings goal pace · −{amount}', {
            'amount': fmt(a.goalPaceMinor),
          }),
          trTemplate('Safety buffer · −{amount}', {
            'amount': fmt(a.bufferMinor),
          }),
          trTemplate('Available to spend · {amount}', {
            'amount': fmt(a.availableMinor),
          }),
        ],
      );
    }

    if (q.contains('budget')) {
      if (data.budgets.isEmpty) {
        return AiAnswer(
          text: tr(
            'You have no budgets yet. Create one in Plan and I will report progress against it here.',
          ),
          dateRangeLabel: tr('This month'),
        );
      }
      final lines = data.budgets.map((b) {
        final spent = Calc.budgetSpent(data, b, now);
        final effective = Calc.effectiveBudget(data, b, now);
        return trTemplate('{title} · {spent} of {limit}', {
          'title': b.title,
          'spent': fmt(spent),
          'limit': fmt(effective),
        });
      }).toList();
      final over = data.budgets
          .where((b) => Calc.budgetRemaining(data, b, now) < 0)
          .length;
      return AiAnswer(
        text: over == 0
            ? tr('All budgets are within their limits this month.')
            : trTemplate('{count} budget(s) are over their limit this month.', {
                'count': '$over',
              }),
        dateRangeLabel: tr('This month'),
        evidence: lines,
      );
    }

    if (q.contains('goal') || q.contains('saving')) {
      if (data.goals.isEmpty) {
        return AiAnswer(
          text: tr(
            'You have no savings goals yet. Add one in Plan with a target amount and date and I will track the pace.',
          ),
          dateRangeLabel: tr('Today'),
        );
      }
      final lines = data.goals.map((g) {
        final pace = Calc.goalMonthlyPace(g, now);
        final paceText = pace == null
            ? ''
            : trTemplate(' · pace {amount}/month', {'amount': fmt(pace)});
        return trTemplate('{name} · {saved} of {target}', {
              'name': g.name,
              'saved': fmt(g.currentMinor),
              'target': fmt(g.targetMinor),
            }) +
            paceText;
      }).toList();
      return AiAnswer(
        text: tr('Here is where your savings goals stand.'),
        dateRangeLabel: tr('Today'),
        evidence: lines,
      );
    }

    if (q.contains('balance') || q.contains('how much do i have')) {
      final balance = Calc.totalBalance(data);
      return AiAnswer(
        text: trTemplate('Your total balance is {amount}.', {
          'amount': fmt(balance),
        }),
        dateRangeLabel: tr('Today'),
        evidence: [
          trTemplate('Cash balance · {amount}', {'amount': fmt(balance)}),
          tr('Pending transactions are excluded until posted.'),
        ],
      );
    }

    if (q.contains('week')) {
      final spent = Calc.spentForPeriod(data, ReportPeriod.weekly, now);
      final income = Calc.incomeForPeriod(data, ReportPeriod.weekly, now);
      return AiAnswer(
        text: trTemplate(
          'This week you earned {income} and spent {spent} (net of refunds).',
          {'income': fmt(income), 'spent': fmt(spent)},
        ),
        dateRangeLabel: tr('This week (Mon–Sun)'),
        evidence: [
          trTemplate('Income · {amount}', {'amount': fmt(income)}),
          trTemplate('Spending · {amount}', {'amount': fmt(spent)}),
        ],
      );
    }

    return AiAnswer(
      text: tr(
        'I can answer about your recorded spending, income, bills, budgets, goals and balance, friend. '
        'Try asking something like: "how much did I spend on food this month?" — I never guess figures, I only use your own records.',
      ),
      dateRangeLabel: tr('Your recorded data'),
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
    this.dueAt,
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

  /// Khata repayment due date (Phase 12): "30 Dec ko Ahmed k
  /// 1000 dene hain" -> dueAt 30 Dec, entry itself dated today.
  final DateTime? dueAt;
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
  // "30 dec ko ahmed k 1000 dene hain" is an obligation to record,
  // not a question; "Ahmed ko kitne dene hain?" still is one
  // (kitne / ? below).
  return q.contains('?') ||
      RegExp(
        r'\b(kitna|kitne|kitni|how much|how many|kab|kya|report|'
        r'summary|balance|baki|baqi|where|which|can i|am i)\b',
      ).hasMatch(q);
}

/// Friendly greeting detection (Phase 12 personality): a short
/// salam/hello is a hello, never a clarification error.
bool isGreeting(String input) {
  final q = input.toLowerCase().trim().replaceAll(RegExp(r'[!.,]+$'), '');
  if (q.split(RegExp(r'\s+')).length > 5) return false;
  return RegExp(
    r'^(assalam|asalam|salam|hello|hi|hey|adab|good morning|'
    r'good evening|good afternoon)\b',
  ).hasMatch(q);
}

/// Warm Roman Urdu greeting reply, like a helpful friend.
String greetingReply(String input) {
  final q = input.toLowerCase();
  final hello = (q.contains('salam') || q.contains('assalam'))
      ? 'Wa alaikum assalam! 😊'
      : tr('Hello friend! 😊');
  return trTemplate(
    '{hello} How are you? I am here to help you keep track of your money. '
    'Add an expense or income, make a goal/budget plan, or ask about your records — just say it!',
    {'hello': hello},
  );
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
  'jan',
  'january',
  'feb',
  'february',
  'mar',
  'march',
  'apr',
  'april',
  'may',
  'jun',
  'june',
  'jul',
  'july',
  'aug',
  'august',
  'sep',
  'sept',
  'september',
  'oct',
  'october',
  'nov',
  'november',
  'dec',
  'december',
  'tareekh',
  'mahine',
  'month',
  'saal',
};

String? _personBefore(String lower, String marker) {
  // Skip excluded words and keep scanning: "30 dec ko asim ko
  // 1000 dene hain" — first "dec ko" is the date, Asim is the
  // person (Ahmed's Phase 13 sentence).
  for (final match in RegExp(
    r'([a-z]+)\s+' + marker + r'\b',
  ).allMatches(lower)) {
    final name = match.group(1)!;
    if (_notPersonNames.contains(name) || name.length < 2) continue;
    return name[0].toUpperCase() + name.substring(1);
  }
  return null;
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
  // "Rashid se hazar manga" = borrowed 1000 from Rashid (Ahmed,
  // Phase 11). manga/mangay/mangi after "se <person>" means the
  // user asked for and took the money. "<person> ne manga" alone
  // is only a request, not a completed loan, so it is not parsed.
  final manga = RegExp(r'\b(manga|mangay|mangi|maanga|maangay)\b')
      .hasMatch(lower);
  if (manga && sePerson != null) return ('borrowed', sePerson);

  // Phase 13 future obligations (Ahmed's correction): "30 dec ko
  // asim ko 1000 dene hain" = scheduled payable commitment, NOT
  // repaid now and NOT a new borrowed entry; balance must not
  // move until paid. Only when the money was ALREADY taken in
  // the same sentence ("ahmed se liye thay, 30 dec ko wapas
  // karne hain") is it a borrowed entry with a due date.
  final kPerson = () {
    final m = RegExp(r'\b([a-z]+)\s+(?:k|ke)\s+\d').firstMatch(lower);
    if (m == null) return null;
    final n = m.group(1)!;
    if (_notPersonNames.contains(n) || n.length < 2) return null;
    return n[0].toUpperCase() + n.substring(1);
  }();
  final deneHain = RegExp(
    r'\b(dene hain|dena hai|wapas karne hain|'
    r'wapas karna hai|wapas dene hain)\b',
  ).hasMatch(lower);
  if (deneHain) {
    final person = kPerson ?? koPerson ?? sePerson;
    if (person != null) {
      final alreadyTaken = RegExp(
        r'\b(liye thay|liya tha|udhar liye|qarz liye)\b',
      ).hasMatch(lower);
      return alreadyTaken ? ('borrowed', person) : ('commitment_pay', person);
    }
  }
  // "30 dec ko asim se 1000 lene hain" = scheduled receivable.
  if (RegExp(r'\b(lene hain|milne hain)\b').hasMatch(lower) &&
      sePerson != null) {
    final alreadyLent = RegExp(r'\b(diye thay|diya tha|udhar diye)\b')
        .hasMatch(lower);
    return alreadyLent ? ('lent', sePerson) : ('commitment_receive', sePerson);
  }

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

  // Amount: digits (2000, 2k, 2 hazar, 1.5 lakh) or Roman Urdu
  // words (hazar = 1000, paanch sau = 500, dhai hazar = 2500).
  // Dates are masked first: "30 dec ko ahmed k 1000 dene hain"
  // is 1000 due 30 Dec, never an amount of 30.
  final amount = extractAmount(maskDateSpans(lower));
  if (amount == null) return null;
  final amountMinor = amount.$1;
  final amountText = amount.$2;

  // Udhar Khata direction first: "Ahmed se 5000 udhar liye" is
  // money in from Ahmed, "Ahmed ko 2000 de diye" is money out.
  final khata = detectKhataAction(lower);
  if (khata != null) {
    final (action, person) = khata;
    final moneyIn =
        action == 'borrowed' ||
        action == 'repaid_received' ||
        action == 'received' ||
        action == 'commitment_receive';
    var khataDate = DateTime(today.year, today.month, today.day);
    if (RegExp(r'\bparso\b').hasMatch(lower)) {
      khataDate = khataDate.subtract(const Duration(days: 2));
    } else if (RegExp(r'\bkal\b').hasMatch(lower)) {
      khataDate = khataDate.subtract(const Duration(days: 1));
    }
    // Due date only for future obligations (dene hain / wapas
    // karne hain / lene hain); a past explicit date with past
    // tense ("30 dec ko diye thay") dates the entry instead.
    final explicit = extractExplicitDate(lower, today);
    final obligation = RegExp(
      r'\b(dene hain|dena hai|wapas karne hain|wapas karna hai|'
      r'lene hain|milne hain)\b',
    ).hasMatch(lower);
    // "kal asim ko 1000 dene hain": kal = tomorrow here (future),
    // unlike past-tense kal. Commitment due tomorrow.
    final tomorrowCue =
        action.startsWith('commitment') && RegExp(r'\bkal\b').hasMatch(lower);
    DateTime? dueAt;
    if (tomorrowCue) {
      dueAt = DateTime(today.year, today.month, today.day + 1);
    } else if (explicit != null &&
        obligation &&
        !explicit.isBefore(khataDate)) {
      dueAt = explicit;
    } else if (explicit != null &&
        !obligation &&
        explicit.isBefore(khataDate)) {
      khataDate = explicit;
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
        'commitment_pay' => '$person ko dene hain',
        'commitment_receive' => '$person se lene hain',
        _ => '$person se milay',
      },
      category: kUdharCategory,
      note: text,
      date: khataDate,
      khataAction: action,
      personName: person,
      dueAt: dueAt,
    );
  }

  var type = TxType.expense;
  if (RegExp(
    r'\b(earned|received|income|salary|got paid|tankhwa|tankhwah|mil gayi|mil gaye|milay|mile|kamaye|aayi|aaye)\b',
  ).hasMatch(lower)) {
    type = TxType.income;
  } else if (RegExp(r'\b(refund|refunded|wapas mil)\b').hasMatch(lower)) {
    type = TxType.refund;
  }
  // Phase 15 cash-only: "easypaisa se 500 bheje" is money out of
  // the cash hisaab (expense, note keeps the original words) —
  // there are no accounts to transfer between any more.

  // Date cues (Roman Urdu): aaj = today, kal/parso in past context.
  var date = DateTime(today.year, today.month, today.day);
  if (RegExp(r'\bparso\b').hasMatch(lower)) {
    date = date.subtract(const Duration(days: 2));
  } else if (RegExp(r'\bkal\b').hasMatch(lower)) {
    date = date.subtract(const Duration(days: 1));
  } else {
    final explicit = extractExplicitDate(lower, today);
    if (explicit != null && explicit.isBefore(date)) date = explicit;
  }

  // Description: text after "on"/"for", else the words around the
  // amount with filler (English + Roman Urdu) removed.
  var description = '';
  final onMatch = RegExp(r'\b(?:on|for)\s+(.+)$').firstMatch(lower);
  if (onMatch != null) {
    description = onMatch.group(1)!.trim();
  } else {
    description = lower
        .replaceAll(amountText, ' ')
        .replaceAll(
          RegExp(
            r'\b(spent|paid|bought|earned|received|income|refund|refunded|pkr|rs\.?|rupay|rupaye|usd|eur|gbp|aaj|kal|parso|mene|maine|mein|ne|ka|ki|ke|ko|par|se|tha|thi|thay|hai|hain|liya|liye|li|diya|diye|di|khaya|khaye|khana|kha|manga|mangay|mangi|udhar|qarz|hazar|hazaar|sau|lakh)\b',
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
  // Category from the full sentence (khana -> Food & Dining even
  // when the cleaned description lost the keyword).
  final category = guessCategory(lower, type);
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

/// Roman Urdu number words (Ahmed, Phase 11: "hazar manga" must
/// mean 1000). Values in major units.
const Map<String, num> _urduNumbers = {
  'aik': 1,
  'ek': 1,
  'do': 2,
  'teen': 3,
  'char': 4,
  'chaar': 4,
  'paanch': 5,
  'panch': 5,
  'chhe': 6,
  'chay': 6,
  'saat': 7,
  'aath': 8,
  'nau': 9,
  'das': 10,
  'gyarah': 11,
  'barah': 12,
  'bees': 20,
  'tees': 30,
  'chaalees': 40,
  'pachaas': 50,
  'saath': 60,
  'sattar': 70,
  'assi': 80,
  'nabbay': 90,
  'dedh': 1.5,
  'dhai': 2.5,
  'sawa': 1.25,
  'pauna': 0.75,
  'aadha': 0.5,
  'adha': 0.5,
};

/// Extracts an amount from digits or Roman Urdu words.
/// Returns (minorUnits, matchedText) or null. Handles composites
/// like "do hazar paanch sau" = 2500 and bare "hazar" = 1000.
(int, String)? extractAmount(String lower) {
  final digit = RegExp(r'(\d[\d,]*\.?\d*)\s*(k|hazar|hazaar|lakh|lac)?\b')
      .firstMatch(lower);
  if (digit != null) {
    final base = Money.parseToMinor(digit.group(1)!);
    if (base != null && base > 0) {
      final multiplier = switch (digit.group(2)) {
        'k' || 'hazar' || 'hazaar' => 1000,
        'lakh' || 'lac' => 100000,
        _ => 1,
      };
      return (base * multiplier, digit.group(0)!);
    }
  }
  // Word amounts: segments of [<number>] <scale>, summed.
  final segment = RegExp(
    r'\b(aik|ek|do|teen|char|chaar|paanch|panch|chhe|chay|saat|aath|nau|das|gyarah|barah|bees|tees|chaalees|pachaas|saath|sattar|assi|nabbay|dedh|dhai|sawa|pauna|aadha|adha)?\s*(hazar|hazaar|lakh|lac|sau)\b',
  );
  var total = 0.0;
  String? firstText;
  var end = 0;
  for (final m in segment.allMatches(lower)) {
    final scale = switch (m.group(2)) {
      'hazar' || 'hazaar' => 1000,
      'lakh' || 'lac' => 100000,
      _ => 100,
    };
    final n = m.group(1) == null ? 1 : _urduNumbers[m.group(1)]!;
    total += n * scale;
    firstText ??= m.group(0);
    end = m.end;
  }
  if (total > 0 && firstText != null) {
    return ((total * 100).round(), lower.substring(0, end).trim());
  }
  return null;
}

/// Partial intent remembered across chat turns (Phase 11): when a
/// message has a person but no amount, or an amount/action but no
/// person, the next short message completes it instead of the AI
/// forgetting ("rashid se hazar manga" -> "1000 liye hain" ->
/// "rashid se" must stay ONE borrowed-1000-from-Rashid entry).
class PartialIntent {
  const PartialIntent({
    this.personName,
    this.amountMinor,
    this.khataAction,
    this.rawText = '',
    this.planKind,
    this.planName,
    this.planAmountMinor,
    this.planCurrentMinor,
    this.planTargetDate,
    this.planCategory,
    this.planCadence,
    this.planDueDate,
    this.dueAt,
  });

  final String? personName;
  final int? amountMinor;
  final String? khataAction;
  final String rawText;

  /// Phase 12 pending plan (goal/budget/bill) being completed
  /// across turns: "macbook lena chahta hun" -> "10000, dec 2027".
  final String? planKind; // goal|budget|bill
  final String? planName;
  final int? planAmountMinor;
  final int? planCurrentMinor;
  final DateTime? planTargetDate;
  final String? planCategory;
  final String? planCadence;
  final DateTime? planDueDate;
  final DateTime? dueAt;

  bool get isEmpty =>
      personName == null &&
      amountMinor == null &&
      khataAction == null &&
      planKind == null;

  bool get hasPendingPlan => planKind != null;

  /// The remembered plan as a [PlanIntent], if one is pending.
  PlanIntent? toPlanIntent() {
    if (planKind == null) return null;
    return PlanIntent(
      kind: PlanIntentKind.values.byName(planKind!),
      name: planName ?? 'Savings goal',
      amountMinor: planAmountMinor ?? 0,
      currentMinor: planCurrentMinor ?? 0,
      targetDate: planTargetDate,
      category: planCategory,
      cadence: planCadence ?? 'Monthly',
      dueDate: planDueDate,
      confidence: 0.85,
      note: rawText,
    );
  }

  factory PartialIntent.fromPlanIntent(PlanIntent plan, String rawText) =>
      PartialIntent(
        rawText: rawText,
        planKind: plan.kind.name,
        planName: plan.name,
        planAmountMinor: plan.amountMinor == 0 ? null : plan.amountMinor,
        planCurrentMinor: plan.currentMinor,
        planTargetDate: plan.targetDate,
        planCategory: plan.category,
        planCadence: plan.cadence,
        planDueDate: plan.dueDate,
      );

  bool get isCompleteKhata =>
      personName != null && amountMinor != null && khataAction != null;

  PartialIntent merge(PartialIntent newer) => PartialIntent(
    personName: newer.personName ?? personName,
    amountMinor: newer.amountMinor ?? amountMinor,
    khataAction: newer.khataAction ?? khataAction,
    rawText: [rawText, newer.rawText].where((s) => s.isNotEmpty).join(' '),
    planKind: newer.planKind ?? planKind,
    planName: newer.planName ?? planName,
    planAmountMinor: newer.planAmountMinor ?? planAmountMinor,
    planCurrentMinor: newer.planCurrentMinor ?? planCurrentMinor,
    planTargetDate: newer.planTargetDate ?? planTargetDate,
    planCategory: newer.planCategory ?? planCategory,
    planCadence: newer.planCadence ?? planCadence,
    planDueDate: newer.planDueDate ?? planDueDate,
    dueAt: newer.dueAt ?? dueAt,
  );

  Map<String, dynamic> toJson() => {
    'personName': personName,
    'amountMinor': amountMinor,
    'khataAction': khataAction,
    'rawText': rawText,
    'planKind': planKind,
    'planName': planName,
    'planAmountMinor': planAmountMinor,
    'planCurrentMinor': planCurrentMinor,
    'planTargetDate': planTargetDate?.toIso8601String(),
    'planCategory': planCategory,
    'planCadence': planCadence,
    'planDueDate': planDueDate?.toIso8601String(),
    'dueAt': dueAt?.toIso8601String(),
  };

  factory PartialIntent.fromJson(Map<String, dynamic> json) => PartialIntent(
    personName: json['personName'] as String?,
    amountMinor: json['amountMinor'] as int?,
    khataAction: json['khataAction'] as String?,
    rawText: json['rawText'] as String? ?? '',
    planKind: json['planKind'] as String?,
    planName: json['planName'] as String?,
    planAmountMinor: json['planAmountMinor'] as int?,
    planCurrentMinor: json['planCurrentMinor'] as int?,
    planTargetDate: json['planTargetDate'] == null
        ? null
        : DateTime.tryParse(json['planTargetDate'] as String),
    planCategory: json['planCategory'] as String?,
    planCadence: json['planCadence'] as String?,
    planDueDate: json['planDueDate'] == null
        ? null
        : DateTime.tryParse(json['planDueDate'] as String),
    dueAt: json['dueAt'] == null
        ? null
        : DateTime.tryParse(json['dueAt'] as String),
  );
}

/// Extracts whatever intent fragments a message contains, even
/// when it is not yet a complete transaction.
PartialIntent extractPartialIntent(String input) {
  final lower = input.toLowerCase();
  final khata = detectKhataAction(lower);
  final person =
      khata?.$2 ??
      _personBefore(lower, 'se') ??
      _personBefore(lower, 'ko') ??
      _personBefore(lower, 'ne');
  String? action = khata?.$1;
  if (action == null) {
    if (RegExp(r'\b(liye|liya|li|manga|mangay|mangi)\b').hasMatch(lower)) {
      // Bare "1000 liye hain" after a person was named = borrowed.
      action = person != null ? 'borrowed' : 'borrowed';
    } else if (RegExp(r'\b(diye|diya|di)\b').hasMatch(lower)) {
      action = 'given';
    }
  }
  return PartialIntent(
    personName: person,
    amountMinor: extractAmount(maskDateSpans(lower))?.$1,
    khataAction: action,
    rawText: input.trim(),
    dueAt: RegExp(r'\b(dene hain|wapas karne hain|lene hain)\b').hasMatch(lower)
        ? extractExplicitDate(lower, DateTime.now())
        : null,
  );
}

// ---------------------------------------------------------------------------
// Phase 12: AI Plan intents (goal / budget / bill) + due dates.
//
// Ahmed's bug: "plan bnao k mujhe aik macbook leni hai jo 10000 ki
// hai aur meri savings 1000 hain aur target date hai 31 dec 2027"
// became an EXPENSE of 10000. A plan is never money spent: it is a
// SavingsGoal (target 10000, saved 1000, target 2027-12-31). The
// same routing applies to budgets ("khana ka budget 20000 monthly")
// and recurring bills ("bijli ka bill har mahine 5 tareekh ko 8000").
// ---------------------------------------------------------------------------

const Map<String, int> _monthNumbers = {
  'jan': 1,
  'january': 1,
  'janvari': 1,
  'feb': 2,
  'february': 2,
  'farvari': 2,
  'mar': 3,
  'march': 3,
  'apr': 4,
  'april': 4,
  'may': 5,
  'jun': 6,
  'june': 6,
  'jul': 7,
  'july': 7,
  'aug': 8,
  'august': 8,
  'sep': 9,
  'sept': 9,
  'september': 9,
  'sitambar': 9,
  'oct': 10,
  'october': 10,
  'aktubar': 10,
  'nov': 11,
  'november': 11,
  'dec': 12,
  'december': 12,
  'disambar': 12,
};

const String _monthPattern =
    r'(jan(?:uary|vari)?|feb(?:ruary)?|farvari|mar(?:ch)?|apr(?:il)?|may|'
    r'jun(?:e)?|jul(?:y)?|aug(?:ust)?|sep(?:t|tember)?|sitambar|'
    r'oct(?:ober)?|aktubar|nov(?:ember)?|dec(?:ember)?|disambar)';

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

DateTime _clampedDate(int year, int month, int day) =>
    DateTime(year, month, day.clamp(1, _daysInMonth(year, month)));

/// Next occurrence of day/month on or after [now] (explicit [year]
/// is used as-is). "30 dec" said on 27 Dec 2026 -> 2026-12-30;
/// said on 2 Jan 2027 -> 2027-12-30.
DateTime nextOccurrence(int day, int month, DateTime now, {int? year}) {
  if (year != null) return _clampedDate(year, month, day);
  final today = DateTime(now.year, now.month, now.day);
  var date = _clampedDate(now.year, month, day);
  if (date.isBefore(today)) date = _clampedDate(now.year + 1, month, day);
  return date;
}

/// Next due date for a recurring bill due on [dueDay] each period.
DateTime nextDueDate(int dueDay, DateTime now, {String cadence = 'Monthly'}) {
  final today = DateTime(now.year, now.month, now.day);
  var date = _clampedDate(now.year, now.month, dueDay);
  if (!date.isBefore(today)) return date;
  return switch (cadence) {
    'Weekly' => date.add(const Duration(days: 7)),
    'Quarterly' => _clampedDate(now.year, now.month + 3, dueDay),
    'Yearly' => _clampedDate(now.year + 1, now.month, dueDay),
    _ => _clampedDate(now.year, now.month + 1, dueDay),
  };
}

/// Date spans in [lower] as (start, end, date?) — date is null for
/// spans that only need masking ("5 tareekh", bare years).
List<(int, int, DateTime?)> _dateSpans(String lower, DateTime now) {
  final spans = <(int, int, DateTime?)>[];
  void add(RegExp re, DateTime? Function(Match) dateOf) {
    for (final m in re.allMatches(lower)) {
      if (spans.any((s) => m.start < s.$2 && m.end > s.$1)) continue;
      spans.add((m.start, m.end, dateOf(m)));
    }
  }

  int? yearOf(String? y) => y == null ? null : int.tryParse(y);
  // 31 dec 2027 / 31st December / 5 jan
  add(
    RegExp(
      r'\b(\d{1,2})(?:st|nd|rd|th)?\s+' +
          _monthPattern +
          r'\b(?:\s*,?\s*(\d{4}))?',
    ),
    (m) => nextOccurrence(
      int.parse(m.group(1)!),
      _monthNumbers[m.group(2)!]!,
      now,
      year: yearOf(m.group(3)),
    ),
  );
  // December 31, 2027 / dec 5
  add(
    RegExp(
      '\\b$_monthPattern\\s+(\\d{1,2})(?:st|nd|rd|th)?\\b'
      '(?:\\s*,?\\s*(\\d{4}))?',
    ),
    (m) => nextOccurrence(
      int.parse(m.group(2)!),
      _monthNumbers[m.group(1)!]!,
      now,
      year: yearOf(m.group(3)),
    ),
  );
  // dec 2027 (month + year, no day): end of that month.
  add(RegExp(r'\b' + _monthPattern + r'\s+(\d{4})\b'), (m) {
    final month = _monthNumbers[m.group(1)!]!;
    final year = int.parse(m.group(2)!);
    return _clampedDate(year, month, 31);
  });
  // 2027-12-31
  add(
    RegExp(r'\b(\d{4})-(\d{1,2})-(\d{1,2})\b'),
    (m) => _clampedDate(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      int.parse(m.group(3)!),
    ),
  );
  // 31/12/2027 (dd/mm)
  add(RegExp(r'\b(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?\b'), (m) {
    var year = yearOf(m.group(3));
    if (year != null && year < 100) year += 2000;
    return nextOccurrence(
      int.parse(m.group(1)!),
      int.parse(m.group(2)!),
      now,
      year: year,
    );
  });
  // Mask-only: "5 tareekh", "2027 mein/tak".
  add(RegExp(r'\b\d{1,2}\s+tareekh\b'), (_) => null);
  add(RegExp(r'\b20\d{2}\s+(mein|main|tak|saal)\b'), (_) => null);
  spans.sort((a, b) => a.$1.compareTo(b.$1));
  return spans;
}

/// [lower] with date spans blanked (indices preserved) so amount
/// extraction never reads "30 dec" or "2027" as money.
String maskDateSpans(String lower, {DateTime? now}) {
  final chars = lower.split('');
  for (final (start, end, _) in _dateSpans(lower, now ?? DateTime.now())) {
    for (var i = start; i < end && i < chars.length; i++) {
      chars[i] = ' ';
    }
  }
  return chars.join();
}

/// First explicit calendar date in the text (next-occurrence year
/// logic when no year is said), or null.
DateTime? extractExplicitDate(String text, DateTime now) {
  for (final (_, _, date) in _dateSpans(text.toLowerCase(), now)) {
    if (date != null) return date;
  }
  return null;
}

/// Goal target date: explicit date, "dec 2027" (month end),
/// "agle saal" (end of next year), "is saal ke akhir tak",
/// "6 mahine mein", "aik saal mein".
DateTime? extractTargetDate(String text, DateTime now) {
  final lower = text.toLowerCase();
  final explicit = extractExplicitDate(lower, now);
  if (explicit != null) return explicit;
  if (RegExp(r'\b(agle saal|aglay saal|next year)\b').hasMatch(lower)) {
    return DateTime(now.year + 1, 12, 31);
  }
  if (RegExp(r'\b(is saal ke (akhir|end)|saal ke akhir|year end)\b')
      .hasMatch(lower)) {
    return DateTime(now.year, 12, 31);
  }
  final months = RegExp(r'\b(\d{1,2})\s*(mahine|mahina|months?)\b')
      .firstMatch(lower);
  if (months != null) {
    return _clampedDate(
      now.year,
      now.month + int.parse(months.group(1)!),
      now.day,
    );
  }
  final years = RegExp(r'\b(\d{1,2}|aik|ek|one)\s*(saal|years?)\b')
      .firstMatch(lower);
  if (years != null) {
    final n = int.tryParse(years.group(1)!) ?? 1;
    return _clampedDate(now.year + n, now.month, now.day);
  }
  return null;
}

/// All amounts in the text as (minorUnits, start, end), dates
/// masked out. Handles digits with k/hazar/lakh and Roman Urdu
/// word amounts, including composites ("do hazar paanch sau").
List<(int, int, int)> extractAllAmounts(String text) {
  final lower = maskDateSpans(text.toLowerCase());
  final found = <(int, int, int)>[];
  for (final m in RegExp(
    r'(\d[\d,]*\.?\d*)\s*(k|hazar|hazaar|lakh|lac)?\b',
  ).allMatches(lower)) {
    final base = Money.parseToMinor(m.group(1)!);
    if (base == null || base <= 0) continue;
    final multiplier = switch (m.group(2)) {
      'k' || 'hazar' || 'hazaar' => 1000,
      'lakh' || 'lac' => 100000,
      _ => 1,
    };
    found.add((base * multiplier, m.start, m.end));
  }
  final segment = RegExp(
    r'\b(aik|ek|do|teen|char|chaar|paanch|panch|chhe|chay|saat|aath|nau|das|gyarah|barah|bees|tees|chaalees|pachaas|saath|sattar|assi|nabbay|dedh|dhai|sawa|pauna|aadha|adha)?\s*(hazar|hazaar|lakh|lac|sau)\b',
  );
  (int, int, int)? pending;
  void flush() {
    if (pending != null) found.add(pending!);
    pending = null;
  }

  for (final m in segment.allMatches(lower)) {
    if (found.any((f) => m.start < f.$3 && m.end > f.$2)) continue;
    final scale = switch (m.group(2)) {
      'hazar' || 'hazaar' => 1000,
      'lakh' || 'lac' => 100000,
      _ => 100,
    };
    final n = m.group(1) == null ? 1 : _urduNumbers[m.group(1)]!;
    final minor = (n * scale * 100).round();
    if (pending != null &&
        lower.substring(pending!.$3, m.start).trim().isEmpty) {
      pending = (pending!.$1 + minor, pending!.$2, m.end);
    } else {
      flush();
      pending = (minor, m.start, m.end);
    }
  }
  flush();
  found.sort((a, b) => a.$2.compareTo(b.$2));
  return found;
}

String? _detectCadence(String lower) {
  if (RegExp(r'\b(har hafte|har hafta|weekly|hafta waar)\b').hasMatch(lower)) {
    return 'Weekly';
  }
  if (RegExp(r'\b(har 3 mahine|quarterly|teen mahine)\b').hasMatch(lower)) {
    return 'Quarterly';
  }
  if (RegExp(r'\b(har saal|yearly|saalana|annual)\b').hasMatch(lower)) {
    return 'Yearly';
  }
  if (RegExp(r'\b(har mahine|har month|monthly|mahina waar|per month)\b')
      .hasMatch(lower)) {
    return 'Monthly';
  }
  return null;
}

const Map<String, String> _budgetCategoryHints = {
  'khana': 'Food & Dining',
  'food': 'Food & Dining',
  'restaurant': 'Food & Dining',
  'rashan': 'Groceries',
  'groceries': 'Groceries',
  'grocery': 'Groceries',
  'transport': 'Transport',
  'petrol': 'Transport',
  'safar': 'Travel',
  'travel': 'Travel',
  'shopping': 'Shopping',
  'kapray': 'Shopping',
  'health': 'Health',
  'sehat': 'Health',
  'dawaai': 'Health',
  'education': 'Education',
  'fees': 'Education',
  'parhai': 'Education',
  'entertainment': 'Entertainment',
  'movie': 'Entertainment',
  'bijli': 'Bills & Utilities',
  'bills': 'Bills & Utilities',
  'kiraya': 'Rent & Home',
  'rent': 'Rent & Home',
};

String _titleCase(String raw) {
  const special = {
    'macbook': 'MacBook',
    'iphone': 'iPhone',
    'ipad': 'iPad',
    'imac': 'iMac',
    'airpods': 'AirPods',
  };
  return raw
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .map((w) => special[w] ?? '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

String? _goalName(String lower) {
  const stop = {
    'aik',
    'ek',
    'mujhe',
    'mein',
    'main',
    'meri',
    'mera',
    'ke',
    'liye',
    'plan',
    'goal',
    'bnao',
    'banao',
    'new',
    'naya',
    'nayi',
  };
  String? clean(String? raw) {
    if (raw == null) return null;
    final words = raw
        .replaceAll(RegExp(r'[^a-z0-9 ]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !stop.contains(w))
        .toList();
    if (words.isEmpty || words.length > 4) return null;
    return _titleCase(words.join(' '));
  }

  final patterns = [
    RegExp(
      r'\b(?:aik|ek|a|an)\s+([a-z][a-z0-9 ]*?)\s+'
      r'(?:leni|lena|chahiye|khareedna|kharidna|buy)\b',
    ),
    RegExp(
      r'\b([a-z][a-z0-9 ]*?)\s+(?:leni|lena)\s+'
      r'(?:hai|chahta|chahti|chahtay)\b',
    ),
    RegExp(
      r'\b(?:save|saving|bachat|jama)\b[^.]*?\bfor\s+(?:a\s+|an\s+)?'
      r'([a-z][a-z0-9 ]*?)(?:\s+\d|\s+by\b|$)',
    ),
    RegExp(
      r'\b([a-z][a-z0-9 ]*?)\s+ke liye\s+'
      r'(?:bachat|saving|jama|plan|goal)\b',
    ),
    RegExp(r'\bgoal\s*(?:hai|:)?\s+([a-z][a-z0-9 ]*?)(?:\s+\d|$)'),
  ];
  for (final re in patterns) {
    final name = clean(re.firstMatch(lower)?.group(1));
    if (name != null) return name;
  }
  return null;
}

/// True when [plan] still needs the user to supply something
/// essential (amount, or a goal's target date) before it can be
/// created. The chat asks a friendly clarification and remembers
/// the plan instead of guessing.
bool planNeedsClarification(PlanIntent plan) =>
    plan.amountMinor <= 0 ||
    (plan.kind == PlanIntentKind.goal && plan.targetDate == null);

/// Local (on-device) plan-intent parser. Returns null when the
/// message is not a goal/budget/bill plan. A returned intent may
/// have amountMinor 0 or a null goal targetDate — that means
/// "plan understood, details missing" (see
/// [planNeedsClarification]); it must never fall through to the
/// expense parser.
PlanIntent? parsePlanIntent(String text, DateTime now) {
  final lower = text.toLowerCase().trim();
  if (lower.isEmpty) return null;
  final creationVerb = RegExp(
    r'\b(bnao|banao|bana do|banado|set kar|set kardo|lagao|rakho|'
    r'add kar|kar do|kardo|banana hai|banani hai)\b',
  ).hasMatch(lower);
  // Questions about existing plans are answered, not created.
  if (RegExp(r'\b(kitna|kitne|kitni|how much|kya hai|kab hai)\b')
          .hasMatch(lower) &&
      !creationVerb) {
    return null;
  }
  final amounts = extractAllAmounts(lower);
  final firstAmount = amounts.isEmpty ? 0 : amounts.first.$1;

  // ---- Budget: "khana ka budget 20000 monthly" -----------------
  if (lower.contains('budget') && (firstAmount > 0 || creationVerb)) {
    String? category;
    if (!RegExp(r'\b(overall|kul|total|mahine ka|month ka)\b')
        .hasMatch(lower)) {
      for (final entry in _budgetCategoryHints.entries) {
        if (RegExp('\\b${entry.key}\\b').hasMatch(lower)) {
          category = entry.value;
          break;
        }
      }
      category ??= () {
        final guessed = guessCategory(lower, TxType.expense);
        return guessed == 'Other' ? null : guessed;
      }();
    }
    return PlanIntent(
      kind: PlanIntentKind.budget,
      name: category ?? 'Overall',
      amountMinor: firstAmount,
      category: category,
      cadence: 'Monthly',
      confidence: firstAmount > 0 ? 0.92 : 0.7,
      note: text.trim(),
    );
  }

  // ---- Bill: recurring, never a bill already paid --------------
  final cadence = _detectCadence(lower);
  final paidPast = RegExp(
    r'\b(bhara|bhar diya|bhar diye|de diya|de diye|paid|pay kar diya|'
    r'diya hai|diye hain)\b',
  ).hasMatch(lower);
  final billWord = RegExp(
    r'\b(bill|kiraya|rent|bijli|gas|internet|pani|phone|mobile|'
    r'school fees|fees)\b',
  ).hasMatch(lower);
  final dueDayMatch =
      RegExp(r'\b(\d{1,2})\s+tareekh\b').firstMatch(lower) ??
      RegExp(r'\bhar (?:mahine|month) ki\s+(\d{1,2})\b').firstMatch(lower);
  final dueDay = dueDayMatch == null
      ? null
      : int.parse(dueDayMatch.group(1)!).clamp(1, 31);
  if (billWord &&
      !paidPast &&
      (cadence != null || dueDay != null) &&
      (firstAmount > 0 || creationVerb || cadence != null)) {
    final name = switch (lower) {
      _ when lower.contains('kiraya') || lower.contains('rent') =>
        'Rent (kiraya)',
      _ when lower.contains('bijli') => 'Bijli bill',
      _ when lower.contains('gas') => 'Gas bill',
      _ when lower.contains('internet') => 'Internet bill',
      _ when lower.contains('pani') => 'Pani bill',
      _ when lower.contains('fees') => 'School fees',
      _ => 'Bill',
    };
    final billCadence = cadence ?? 'Monthly';
    final explicit = extractExplicitDate(lower, now);
    return PlanIntent(
      kind: PlanIntentKind.bill,
      name: name,
      amountMinor: firstAmount,
      category: name.startsWith('Rent') ? 'Rent & Home' : 'Bills & Utilities',
      cadence: billCadence,
      dueDate:
          (explicit != null &&
              !explicit.isBefore(DateTime(now.year, now.month, now.day)))
          ? explicit
          : nextDueDate(dueDay ?? 1, now, cadence: billCadence),
      confidence: firstAmount > 0 ? 0.92 : 0.7,
      note: text.trim(),
    );
  }

  // ---- Goal: plan / lena hai / bachat / saving / jama ----------
  final planCue = RegExp(
    r'\b(plan\s*(bnao|banao|bana|banado|bana do)|bnao|banao)\b',
  ).hasMatch(lower);
  final wantCue = RegExp(
    r'\b(lena hai|leni hai|lena chahta|lena chahti|leni chahti|'
    r'khareedna hai|kharidna hai|khareedna chahta|want to buy|'
    r'buy karna hai)\b',
  ).hasMatch(lower);
  final savingCue = RegExp(
    r'\b(bachat|saving|savings|jama karne|jama karna|jama karni|'
    r'save karna|goal|target)\b',
  ).hasMatch(lower);
  final chahiyeCue = lower.contains('chahiye');
  final name = _goalName(lower);
  final targetDate = extractTargetDate(lower, now);
  final isGoal =
      planCue ||
      (wantCue && (savingCue || targetDate != null || firstAmount > 0)) ||
      (savingCue && (firstAmount > 0 || name != null)) ||
      (chahiyeCue && name != null && (planCue || savingCue || firstAmount > 0));
  if (!isGoal) return null;
  // A bare "bnao" with no item/saving context is not a goal.
  if (planCue && !wantCue && !savingCue && name == null && !chahiyeCue) {
    return null;
  }

  // Target vs already-saved amounts: "macbook 10000 ki hai, meri
  // savings 1000 hain" -> target 10000, saved 1000.
  int? saved;
  final targetCandidates = <(int, int, int)>[];
  for (final amount in amounts) {
    final before = lower.substring(
      (amount.$2 - 30).clamp(0, lower.length),
      amount.$2,
    );
    final after = lower.substring(
      amount.$3,
      (amount.$3 + 25).clamp(0, lower.length),
    );
    // Tight windows: in "10000 ki hai aur meri savings 1000
    // hain" the word savings belongs to 1000, not to 10000.
    final savedCue =
        RegExp(
          r'\b(savings?|bachat|pas|paas|already|saved|jama ho|'
          r'jama kar liye|jama hain)\s*(hai|hain)?\s*$',
        ).hasMatch(before.trim()) ||
        RegExp(r'^\s*(ki|ka|ke)?\s*(bachat|savings?|saved|jama hain)\b')
            .hasMatch(after);
    if (savedCue && saved == null) {
      saved = amount.$1;
    } else {
      targetCandidates.add(amount);
    }
  }
  var target = 0;
  if (targetCandidates.isNotEmpty) {
    // Prefer an amount described as the price/target; else largest.
    final priced = targetCandidates.where((a) {
      final window = lower.substring(
        (a.$2 - 25).clamp(0, lower.length),
        (a.$3 + 25).clamp(0, lower.length),
      );
      return RegExp(r'\b(ki hai|ka hai|qeemat|price|target|worth)\b')
          .hasMatch(window);
    });
    target = priced.isNotEmpty
        ? priced.first.$1
        : targetCandidates.map((a) => a.$1).reduce((a, b) => a > b ? a : b);
  }
  final current = saved == null
      ? 0
      : (target > 0 && saved > target ? target : saved);
  return PlanIntent(
    kind: PlanIntentKind.goal,
    name: name ?? 'Savings goal',
    amountMinor: target,
    currentMinor: current,
    targetDate: targetDate,
    confidence: target > 0 && targetDate != null
        ? 0.95
        : target > 0
        ? 0.88
        : 0.7,
    note: text.trim(),
  );
}

/// True when the message carries plan cues (goal/budget/bill) and
/// must be routed to plan handling, never the expense parser.
bool hasPlanCues(String text, DateTime now) =>
    parsePlanIntent(text, now) != null;

/// Committee intent from chat (Phase 13).
class CommitteeIntent {
  const CommitteeIntent({
    required this.isPayment,
    this.members,
    this.installmentMinor,
    this.myTurn,
    this.name,
  });
  final bool isPayment;
  final int? members;
  final int? installmentMinor;
  final int? myTurn;
  final String? name;
  bool get isCompleteCreate => members != null && installmentMinor != null;
}

CommitteeIntent? parseCommitteeIntent(String text) {
  final lower = text.toLowerCase();
  if (!lower.contains('committee') && !RegExp(r'\bbc\b').hasMatch(lower)) {
    return null;
  }
  if (RegExp(r'\b(qist|kist|installment)\b').hasMatch(lower) &&
      RegExp(r'\b(de di|de diya|dedi|paid|jama kar di|bhar di)\b')
          .hasMatch(lower)) {
    return const CommitteeIntent(isPayment: true);
  }
  if (!RegExp(r'\b(shuru|start|banai|banayi|join|li hai|chal rahi)\b')
          .hasMatch(lower) &&
      !lower.contains('banday') &&
      !lower.contains('bande')) {
    return null;
  }
  int? members;
  final m = RegExp(r'(\d+)\s*(banday|bande|members|log|aadmi)')
      .firstMatch(lower);
  if (m != null) members = int.parse(m.group(1)!);
  int? installment;
  final inst =
      RegExp(
        r'(?:har mahine|monthly|mahina|qist|kist)\s*(?:ki\s*)?(\d[\d,]*)\s*(hazar|k)?',
      ).firstMatch(lower) ??
      RegExp(
        r'(\d[\d,]*)\s*(hazar|k)?\s*(?:har mahine|monthly|ki qist|ki kist)',
      ).firstMatch(lower);
  if (inst != null) {
    var v = int.parse(inst.group(1)!.replaceAll(',', ''));
    if (inst.group(2) != null) v *= 1000;
    installment = v * 100;
  }
  int? turn;
  final turnMatch =
      RegExp(r'(?:bari|turn|number)\s*(\d+)').firstMatch(lower) ??
      RegExp(r'(\d+)(?:st|nd|rd|th)\s*(?:month|mahine|bari)').firstMatch(lower);
  if (turnMatch != null) {
    turn = int.parse(turnMatch.group(1)!);
  }
  return CommitteeIntent(
    isPayment: false,
    members: members,
    installmentMinor: installment,
    myTurn: turn,
  );
}
