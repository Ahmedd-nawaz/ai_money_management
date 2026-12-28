// ignore_for_file: prefer_interpolation_to_compose_strings
import 'models.dart';
import '../app/strings.dart';

/// Pure financial calculations. No Flutter imports: every rule here is
/// unit-tested in test/calculations_test.dart.
///
/// Rules (documented, consistent everywhere):
/// - Only posted transactions affect balances and reports. Pending
///   transactions are shown but excluded until posted.
/// - Transfers between the user's own accounts are never spending.
/// - Refunds reduce spending in the period/category they land in.
/// - Udhar Khata principal (category [kUdharCategory]) is neither
///   income nor spending: borrowed money is not earnings and lending
///   is not an expense. It moves account balances only, and is
///   excluded from income/spending/category/merchant reports.
/// - The total balance includes the starting balance plus accounts the
///   user marked "included in overview".
abstract final class Calc {
  static bool _posted(Transaction t) => t.status == TxStatus.posted;

  static bool _isKhata(Transaction t) =>
      t.category == kUdharCategory || t.category == kCommitteeCategory;

  static bool _inRange(DateTime date, DateTime start, DateTime end) =>
      !date.isBefore(start) && date.isBefore(end);

  /// Balance of one account: opening balance + posted transaction effects.
  static int accountBalance(AppData data, Account account) {
    var balance = account.openingBalanceMinor;
    for (final t in data.transactions.where(_posted)) {
      if (t.accountId == account.id) balance += t.signedMinor;
      if (t.type == TxType.transfer && t.toAccountId == account.id) {
        balance += t.amountMinor;
      }
    }
    return balance;
  }

  /// Total balance across included accounts plus the starting balance.
  static int totalBalance(AppData data) {
    var total = data.settings.startingBalanceMinor;
    for (final account in data.accounts.where((a) => a.includedInOverview)) {
      total += accountBalance(data, account);
    }
    return total;
  }

  /// Start (inclusive) and end (exclusive) of the current report period.
  static (DateTime, DateTime) periodRange(ReportPeriod period, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return switch (period) {
      // Calendar week, Monday to Sunday.
      ReportPeriod.weekly => (
        today.subtract(Duration(days: today.weekday - 1)),
        today.add(Duration(days: 8 - today.weekday)),
      ),
      ReportPeriod.monthly => (
        DateTime(now.year, now.month),
        DateTime(now.year, now.month + 1),
      ),
      ReportPeriod.yearly => (DateTime(now.year), DateTime(now.year + 1)),
    };
  }

  static String periodLabel(ReportPeriod period) => switch (period) {
    ReportPeriod.weekly => tr('This week'),
    ReportPeriod.monthly => tr('This month'),
    ReportPeriod.yearly => tr('This year'),
  };

  /// Posted income in [start, end). Transfers and refunds are not income.
  static int incomeBetween(AppData data, DateTime start, DateTime end) {
    var total = 0;
    for (final t in data.transactions.where(_posted)) {
      if (t.type == TxType.income &&
          !_isKhata(t) &&
          _inRange(t.date, start, end)) {
        total += t.amountMinor;
      }
    }
    return total;
  }

  /// Net spending in [start, end): expenses minus refunds. Transfers
  /// never count. Optionally restricted to one category.
  static int spentBetween(
    AppData data,
    DateTime start,
    DateTime end, {
    String? category,
  }) {
    var total = 0;
    for (final t in data.transactions.where(_posted)) {
      if (_isKhata(t)) continue;
      if (!_inRange(t.date, start, end)) continue;
      if (category != null && t.category != category) continue;
      if (t.type == TxType.expense) total += t.amountMinor;
      if (t.type == TxType.refund) total -= t.amountMinor;
    }
    return total;
  }

  static int incomeForPeriod(AppData data, ReportPeriod period, DateTime now) {
    final (start, end) = periodRange(period, now);
    return incomeBetween(data, start, end);
  }

  static int spentForPeriod(AppData data, ReportPeriod period, DateTime now) {
    final (start, end) = periodRange(period, now);
    return spentBetween(data, start, end);
  }

  /// Confirmed, unpaid bills due within the next [days] days (expenses
  /// only; expected income is handled by the cash-flow estimate).
  static List<Bill> upcomingBills(AppData data, DateTime now, {int days = 30}) {
    final limit = now.add(Duration(days: days));
    final bills =
        data.bills
            .where(
              (b) =>
                  !b.isIncome &&
                  b.state == BillState.confirmed &&
                  !b.dueDate.isAfter(limit),
            )
            .toList()
          ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return bills;
  }

  /// Monthly contribution needed to reach a goal by its target date.
  /// Null when the goal has no target date or is not active.
  static int? goalMonthlyPace(SavingsGoal goal, DateTime now) {
    if (goal.status != GoalStatus.active || goal.targetDate == null) {
      return null;
    }
    final remaining = goal.remainingMinor;
    if (remaining <= 0) return 0;
    var months =
        (goal.targetDate!.year - now.year) * 12 +
        (goal.targetDate!.month - now.month);
    if (goal.targetDate!.day > now.day) months += 1;
    if (months < 1) months = 1;
    return (remaining / months).ceil();
  }

  /// Available-to-spend with its full breakdown, so the UI can show
  /// exactly how the number was calculated.
  static AvailableToSpend availableToSpend(AppData data, DateTime now) {
    final balance = totalBalance(data);
    final bills = upcomingBills(data, now);
    final billsTotal = bills.fold<int>(0, (sum, b) => sum + b.amountMinor);
    var goalPaceTotal = 0;
    for (final goal in data.goals) {
      goalPaceTotal += goalMonthlyPace(goal, now) ?? 0;
    }
    final buffer = data.settings.bufferMinor;
    return AvailableToSpend(
      balanceMinor: balance,
      upcomingBillsMinor: billsTotal,
      billCount: bills.length,
      goalPaceMinor: goalPaceTotal,
      bufferMinor: buffer,
      availableMinor: balance - billsTotal - goalPaceTotal - buffer,
    );
  }

  /// Amount spent against a budget in the current calendar month.
  /// With rollover, last month's unspent amount is added to this
  /// month's effective budget (see [effectiveBudget]).
  static int budgetSpent(AppData data, Budget budget, DateTime now) {
    final start = DateTime(now.year, now.month);
    final end = DateTime(now.year, now.month + 1);
    return spentBetween(data, start, end, category: budget.category);
  }

  static int effectiveBudget(AppData data, Budget budget, DateTime now) {
    if (!budget.rollover) return budget.amountMinor;
    final lastStart = DateTime(now.year, now.month - 1);
    final lastEnd = DateTime(now.year, now.month);
    final lastSpent = spentBetween(
      data,
      lastStart,
      lastEnd,
      category: budget.category,
    );
    final carried = budget.amountMinor - lastSpent;
    return budget.amountMinor + (carried > 0 ? carried : 0);
  }

  static int budgetRemaining(AppData data, Budget budget, DateTime now) =>
      effectiveBudget(data, budget, now) - budgetSpent(data, budget, now);

  /// Total left across all budgets this month. Null when no budgets.
  static int? leftOfBudget(AppData data, DateTime now) {
    if (data.budgets.isEmpty) return null;
    // Prefer the overall budget when one exists to avoid double counting
    // category budgets inside it.
    final overall = data.budgets.where((b) => b.category == null);
    if (overall.isNotEmpty) {
      return budgetRemaining(data, overall.first, now);
    }
    return data.budgets.fold<int>(
      0,
      (sum, b) => sum + budgetRemaining(data, b, now),
    );
  }

  /// Net spending per category in [start, end), largest first.
  static List<(String, int)> categoryBreakdown(
    AppData data,
    DateTime start,
    DateTime end,
  ) {
    final totals = <String, int>{};
    for (final t in data.transactions.where(_posted)) {
      if (_isKhata(t)) continue;
      if (!_inRange(t.date, start, end)) continue;
      if (t.type == TxType.expense) {
        totals[t.category] = (totals[t.category] ?? 0) + t.amountMinor;
      } else if (t.type == TxType.refund) {
        totals[t.category] = (totals[t.category] ?? 0) - t.amountMinor;
      }
    }
    final entries = totals.entries.where((e) => e.value != 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.map((e) => (e.key, e.value)).toList();
  }

  /// Net spending per merchant/description in [start, end), largest first.
  static List<(String, int)> merchantBreakdown(
    AppData data,
    DateTime start,
    DateTime end,
  ) {
    final totals = <String, int>{};
    for (final t in data.transactions.where(_posted)) {
      if (_isKhata(t)) continue;
      if (!_inRange(t.date, start, end)) continue;
      if (t.type == TxType.expense) {
        totals[t.name] = (totals[t.name] ?? 0) + t.amountMinor;
      } else if (t.type == TxType.refund) {
        totals[t.name] = (totals[t.name] ?? 0) - t.amountMinor;
      }
    }
    final entries = totals.entries.where((e) => e.value != 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.map((e) => (e.key, e.value)).toList();
  }

  /// Chart buckets for a report period: (label, incomeMinor, spentMinor).
  /// Weekly = 7 days, monthly = weeks of the month, yearly = 12 months.
  static List<(String, int, int)> reportBuckets(
    AppData data,
    ReportPeriod period,
    DateTime now,
  ) {
    final (start, _) = periodRange(period, now);
    final buckets = <(String, int, int)>[];
    switch (period) {
      case ReportPeriod.weekly:
        const labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        for (var i = 0; i < 7; i++) {
          final dayStart = start.add(Duration(days: i));
          final dayEnd = dayStart.add(const Duration(days: 1));
          buckets.add((
            labels[i],
            incomeBetween(data, dayStart, dayEnd),
            spentBetween(data, dayStart, dayEnd),
          ));
        }
      case ReportPeriod.monthly:
        final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
        for (var week = 0; week < 5; week++) {
          final weekStart = start.add(Duration(days: week * 7));
          if (weekStart.day > daysInMonth && week > 0) break;
          final weekEnd = weekStart.add(const Duration(days: 7));
          buckets.add((
            'W${week + 1}',
            incomeBetween(data, weekStart, weekEnd),
            spentBetween(data, weekStart, weekEnd),
          ));
        }
      case ReportPeriod.yearly:
        const labels = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'May',
          'Jun',
          'Jul',
          'Aug',
          'Sep',
          'Oct',
          'Nov',
          'Dec',
        ];
        for (var month = 0; month < 12; month++) {
          final monthStart = DateTime(now.year, month + 1);
          final monthEnd = DateTime(now.year, month + 2);
          buckets.add((
            labels[month],
            incomeBetween(data, monthStart, monthEnd),
            spentBetween(data, monthStart, monthEnd),
          ));
        }
    }
    return buckets;
  }

  /// Daily total-balance trend for the last [days] days, oldest first.
  /// Reconstructed from posted transactions on included accounts.
  static List<int> balanceTrend(AppData data, DateTime now, {int days = 30}) {
    final includedIds = data.accounts
        .where((a) => a.includedInOverview)
        .map((a) => a.id)
        .toSet();
    final today = DateTime(now.year, now.month, now.day);
    // Single sorted pass: each posted transaction contributes a dated
    // delta, accumulated as the day boundary advances. (This used to
    // rescan every transaction for every day — 30 passes per build.)
    var balance = data.settings.startingBalanceMinor;
    for (final account in data.accounts) {
      if (account.includedInOverview) balance += account.openingBalanceMinor;
    }
    final deltas = <(DateTime, int)>[];
    for (final t in data.transactions) {
      if (!_posted(t)) continue;
      var delta = 0;
      if (includedIds.contains(t.accountId)) delta += t.signedMinor;
      // A transfer into an included account adds the amount there;
      // combined with the signed (negative) delta on the source this
      // nets to zero for transfers between included accounts, so the
      // trend's last point always matches the total balance.
      if (t.type == TxType.transfer &&
          t.toAccountId != null &&
          includedIds.contains(t.toAccountId)) {
        delta += t.amountMinor;
      }
      if (delta != 0) deltas.add((t.date, delta));
    }
    deltas.sort((a, b) => a.$1.compareTo(b.$1));
    final points = <int>[];
    var next = 0;
    for (var i = days - 1; i >= 0; i--) {
      final dayEnd = today.subtract(Duration(days: i - 1));
      while (next < deltas.length && deltas[next].$1.isBefore(dayEnd)) {
        balance += deltas[next].$2;
        next++;
      }
      points.add(balance);
    }
    return points;
  }

  /// 30-day cash-flow estimate. Always presented as an estimate with
  /// its assumptions; never as a guaranteed balance.
  static CashFlowEstimate cashFlowEstimate(AppData data, DateTime now) {
    final balance = totalBalance(data);
    final limit = now.add(const Duration(days: 30));
    var expectedIncome = 0;
    var expectedBills = 0;
    for (final bill in data.bills) {
      if (bill.state != BillState.confirmed) continue;
      if (bill.dueDate.isAfter(limit)) continue;
      if (bill.isIncome) {
        expectedIncome += bill.amountMinor;
      } else {
        expectedBills += bill.amountMinor;
      }
    }
    var goalPace = 0;
    for (final goal in data.goals) {
      goalPace += goalMonthlyPace(goal, now) ?? 0;
    }
    final projected = balance + expectedIncome - expectedBills - goalPace;
    return CashFlowEstimate(
      balanceMinor: balance,
      expectedIncomeMinor: expectedIncome,
      expectedBillsMinor: expectedBills,
      goalPaceMinor: goalPace,
      projectedMinor: projected,
      shortfall: projected < 0,
    );
  }

  /// One deterministic, evidence-backed next action for Home.
  static NextAction nextAction(AppData data, DateTime now) {
    if (data.transactions.isEmpty) {
      return NextAction(
        title: tr('Add your first transaction'),
        detail:
            'Record income or an expense and your reports, budgets, and '
            'insights will be calculated from your real entries.',
      );
    }
    final available = availableToSpend(data, now);
    final bills = upcomingBills(data, now, days: 14);
    if (bills.isNotEmpty && available.availableMinor < 0) {
      final bill = bills.first;
      return NextAction(
        title: tr('Upcoming bills may exceed what is available'),
        detail:
            '${bill.name} is due soon and available-to-spend is below '
            'zero after confirmed bills, goal pace, and your buffer.',
      );
    }
    for (final budget in data.budgets) {
      final effective = effectiveBudget(data, budget, now);
      final spent = budgetSpent(data, budget, now);
      if (effective > 0 && spent > effective) {
        return NextAction(
          title: trTemplate('{title} budget is over for this month', {
            'title': tr(budget.title),
          }),
          detail:
              'Spending has passed the budget amount. Review the '
              'transactions counted in Plan to adjust or re-categorize.',
        );
      }
    }
    final (start, end) = periodRange(ReportPeriod.monthly, now);
    final categories = categoryBreakdown(data, start, end);
    if (categories.isNotEmpty) {
      final (category, amount) = categories.first;
      return NextAction(
        title: trTemplate('{category} is your largest category this month', {
          'category': tr(category),
        }),
        detail:
            'It accounts for the biggest share of net spending so far. '
            'Open Insights to see the transactions behind it.',
        amountMinor: amount,
      );
    }
    return NextAction(
      title: tr('You are on track this month'),
      detail:
          'No budget is over and no confirmed bill is putting pressure '
          'on available-to-spend.',
    );
  }

  /// Net khata balance for one person: positive = dene hain
  /// (I owe them), negative = lene hain (they owe me), 0 = settled.
  static int khataBalance(AppData data, String personId) {
    var total = 0;
    for (final e in data.khataEntries) {
      if (e.personId == personId) total += e.signedBalanceMinor;
    }
    return total;
  }

  /// (totalDeneMinor, totalLeneMinor) across all people, both
  /// positive amounts. Settled people contribute to neither.
  static (int, int) khataTotals(AppData data) {
    var dene = 0;
    var lene = 0;
    for (final person in data.khataPeople) {
      final balance = khataBalance(data, person.id);
      if (balance > 0) dene += balance;
      if (balance < 0) lene += -balance;
    }
    return (dene, lene);
  }

  /// A person's entries, newest first (date + time).
  static List<KhataEntry> khataEntriesFor(AppData data, String personId) {
    return data.khataEntries.where((e) => e.personId == personId).toList()
      ..sort((a, b) => b.dateTime.compareTo(a.dateTime));
  }

  /// Pending future commitments for a person (Phase 13), soonest first.
  static List<KhataCommitment> commitmentsFor(AppData data, String personId) =>
      data.khataCommitments
          .where((c) => c.personId == personId && c.isPending)
          .toList()
        ..sort((a, b) => a.dueAt.compareTo(b.dueAt));

  static List<CommitteePayment> committeePaymentsFor(
    AppData data,
    String committeeId,
  ) =>
      data.committeePayments.where((p) => p.committeeId == committeeId).toList()
        ..sort((a, b) => a.monthIndex.compareTo(b.monthIndex));

  static int committeePaidCount(AppData data, String committeeId) => data
      .committeePayments
      .where(
        (p) =>
            p.committeeId == committeeId &&
            p.kind == CommitteePaymentKind.instalment,
      )
      .length;

  static int committeePaidMinor(AppData data, String committeeId) => data
      .committeePayments
      .where(
        (p) =>
            p.committeeId == committeeId &&
            p.kind == CommitteePaymentKind.instalment,
      )
      .fold(0, (s, p) => s + p.amountMinor);

  static bool committeePotReceived(AppData data, String committeeId) =>
      data.committeePayments.any(
        (p) =>
            p.committeeId == committeeId && p.kind == CommitteePaymentKind.pot,
      );

  /// Next unpaid instalment month (1-based), null when complete.
  static int? committeeNextMonth(AppData data, Committee committee) {
    final paid = data.committeePayments
        .where(
          (p) =>
              p.committeeId == committee.id &&
              p.kind == CommitteePaymentKind.instalment,
        )
        .map((p) => p.monthIndex)
        .toSet();
    for (var m = 1; m <= committee.members; m++) {
      if (!paid.contains(m)) return m;
    }
    return null;
  }

  /// Zakat (Phase 13). Nisab: silver 612.36g / gold 87.48g
  /// (Pakistani tola standard 52.5 / 7.5 tola). 2.5% of whole net
  /// when net >= nisab. Rates are manual (minor per gram); a zero
  /// rate for the chosen basis yields nisab 0 = cannot decide, so
  /// zakat is reported 0 and UI asks for the rate.
  static ZakatResult zakat({
    required int cashMinor,
    required int bankMinor,
    required double goldGrams,
    required int goldRateMinorPerGram,
    required double silverGrams,
    required int silverRateMinorPerGram,
    required int inventoryMinor,
    required int receivablesMinor,
    required int investmentsMinor,
    required int debtsMinor,
    required String basis,
  }) {
    final goldValue = (goldGrams * goldRateMinorPerGram).round();
    final silverValue = (silverGrams * silverRateMinorPerGram).round();
    final gross =
        cashMinor +
        bankMinor +
        goldValue +
        silverValue +
        inventoryMinor +
        receivablesMinor +
        investmentsMinor;
    final net = (gross - debtsMinor).clamp(0, gross);
    final nisab = basis == 'gold'
        ? (87.48 * goldRateMinorPerGram).round()
        : (612.36 * silverRateMinorPerGram).round();
    final eligible = nisab > 0 && net >= nisab;
    return ZakatResult(
      grossMinor: gross,
      netMinor: net,
      nisabMinor: nisab,
      zakatMinor: eligible ? (net * 25 / 1000).round() : 0,
      eligible: eligible,
      goldValueMinor: goldValue,
      silverValueMinor: silverValue,
    );
  }

  /// CSV export of all transactions (newest first).
  static String transactionsCsv(AppData data) {
    final accountNames = {for (final a in data.accounts) a.id: a.name};
    final sorted = [...data.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final buffer = StringBuffer(
      'date,name,type,category,account,amount,status,note,tags\n',
    );
    // RFC 4180 quoting: commas, quotes AND line breaks force
    // quotes; embedded quotes double. Notes/names with newlines
    // must not split a row (Phase 10 export).
    String esc(String value) =>
        value.contains(',') ||
            value.contains('"') ||
            value.contains('\n') ||
            value.contains('\r')
        ? '"${value.replaceAll('"', '""')}"'
        : value;
    for (final t in sorted) {
      buffer.writeln(
        [
          t.date.toIso8601String().substring(0, 10),
          esc(t.name),
          t.type.name,
          esc(t.category),
          esc(accountNames[t.accountId] ?? ''),
          (t.signedMinor / 100).toStringAsFixed(2),
          t.status.name,
          esc(t.note),
          esc(t.tags.join(';')),
        ].join(','),
      );
    }
    return buffer.toString();
  }
}

class AvailableToSpend {
  const AvailableToSpend({
    required this.balanceMinor,
    required this.upcomingBillsMinor,
    required this.billCount,
    required this.goalPaceMinor,
    required this.bufferMinor,
    required this.availableMinor,
  });

  final int balanceMinor;
  final int upcomingBillsMinor;
  final int billCount;
  final int goalPaceMinor;
  final int bufferMinor;
  final int availableMinor;
}

class CashFlowEstimate {
  const CashFlowEstimate({
    required this.balanceMinor,
    required this.expectedIncomeMinor,
    required this.expectedBillsMinor,
    required this.goalPaceMinor,
    required this.projectedMinor,
    required this.shortfall,
  });

  final int balanceMinor;
  final int expectedIncomeMinor;
  final int expectedBillsMinor;
  final int goalPaceMinor;
  final int projectedMinor;
  final bool shortfall;
}

class NextAction {
  const NextAction({
    required this.title,
    required this.detail,
    this.amountMinor,
  });

  final String title;
  final String detail;
  final int? amountMinor;
}

class ZakatResult {
  const ZakatResult({
    required this.grossMinor,
    required this.netMinor,
    required this.nisabMinor,
    required this.zakatMinor,
    required this.eligible,
    required this.goldValueMinor,
    required this.silverValueMinor,
  });
  final int grossMinor;
  final int netMinor;
  final int nisabMinor;
  final int zakatMinor;
  final bool eligible;
  final int goldValueMinor;
  final int silverValueMinor;
}
