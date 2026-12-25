import 'package:ai_money_management/core/calculations.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/insights/ai_assistant_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hand-computed verification of the financial rules.
///
/// Scenario (all amounts in minor units, PKR):
/// - Starting balance 1,000.00; Bank opening 5,000.00 (included);
///   Card opening 9,999.00 (excluded from overview).
/// - Salary income 80,000.00, groceries expense 1,200.00,
///   groceries refund 200.00, transfer Bank->Cash 10,000.00,
///   pending expense 999.00.
/// Expected total balance: 1,000 + 5,000 + 80,000 - 1,200 + 200
///   = 85,000.00 (transfer nets zero inside included accounts,
///   pending and excluded Card ignored).
void main() {
  final now = DateTime(2026, 12, 25, 12);
  const bank = Account(
    id: 'bank',
    name: 'Bank',
    type: AccountType.checking,
    openingBalanceMinor: 500000,
  );
  const cash = Account(id: 'cash', name: 'Cash', type: AccountType.cash);
  const card = Account(
    id: 'card',
    name: 'Card',
    type: AccountType.creditCard,
    openingBalanceMinor: 999900,
    includedInOverview: false,
  );

  Transaction tx(
    String id,
    TxType type,
    int amountMinor, {
    String category = 'Other',
    String accountId = 'bank',
    String? toAccountId,
    TxStatus status = TxStatus.posted,
    DateTime? date,
    String name = 'Item',
  }) => Transaction(
    id: id,
    name: name,
    amountMinor: amountMinor,
    type: type,
    category: category,
    accountId: accountId,
    toAccountId: toAccountId,
    date: date ?? DateTime(2026, 12, 10),
    status: status,
  );

  AppData scenario() => AppData(
    accounts: const [bank, cash, card],
    settings: const AppSettings(
      startingBalanceMinor: 100000,
      bufferMinor: 200000,
      onboarded: true,
    ),
    transactions: [
      tx('salary', TxType.income, 8000000, category: 'Salary', name: 'Salary'),
      tx(
        'groceries',
        TxType.expense,
        120000,
        category: 'Groceries',
        name: 'Supermarket',
      ),
      tx(
        'refund',
        TxType.refund,
        20000,
        category: 'Groceries',
        name: 'Supermarket refund',
      ),
      tx(
        'transfer',
        TxType.transfer,
        1000000,
        category: 'Transfer',
        toAccountId: 'cash',
        name: 'Transfer',
      ),
      tx(
        'pending',
        TxType.expense,
        99900,
        category: 'Shopping',
        status: TxStatus.pending,
      ),
    ],
    bills: [
      Bill(
        id: 'rent',
        name: 'Rent',
        amountMinor: 300000,
        dueDate: DateTime(2027, 1, 5),
      ),
    ],
    goals: [
      SavingsGoal(
        id: 'emergency',
        name: 'Emergency fund',
        targetMinor: 10000000,
        currentMinor: 0,
        // 10 months after Dec 2026 -> pace 10,000.00/month.
        targetDate: DateTime(2027, 10, 25),
      ),
    ],
    budgets: const [
      Budget(
        id: 'groceries-budget',
        category: 'Groceries',
        amountMinor: 200000,
      ),
    ],
  );

  group('balances', () {
    test('total balance matches hand-computed figure', () {
      expect(Calc.totalBalance(scenario()), 8500000);
    });

    test('transfer moves money between accounts, net zero overall', () {
      final data = scenario();
      // Bank: 5,000 + 80,000 - 1,200 + 200 - 10,000 = 74,000.00
      expect(Calc.accountBalance(data, bank), 7400000);
      // Cash received the transfer.
      expect(Calc.accountBalance(data, cash), 1000000);
    });

    test('balance trend ends at the total balance', () {
      final points = Calc.balanceTrend(scenario(), now);
      expect(points, hasLength(30));
      // Before the 10 Dec transactions: starting 1,000.00 + Bank
      // opening 5,000.00 (Cash 0, excluded Card ignored).
      expect(points.first, 600000);
      // Last point must equal the hand-computed total balance,
      // including the internal Bank->Cash transfer netting to zero.
      expect(points.last, 8500000);
      expect(points.last, Calc.totalBalance(scenario()));
    });

    test('pending transactions do not affect balance', () {
      final data = scenario();
      final withoutPending = data.copyWith(
        transactions: data.transactions
            .where((t) => t.id != 'pending')
            .toList(),
      );
      expect(Calc.totalBalance(data), Calc.totalBalance(withoutPending));
    });
  });

  group('spending rules', () {
    test('refunds reduce spending; transfers never count', () {
      final spent = Calc.spentForPeriod(scenario(), ReportPeriod.monthly, now);
      // 1,200 expense - 200 refund = 1,000.00. Transfer excluded.
      expect(spent, 100000);
    });

    test('income excludes refunds and transfers', () {
      final income = Calc.incomeForPeriod(
        scenario(),
        ReportPeriod.monthly,
        now,
      );
      expect(income, 8000000);
    });

    test('category breakdown is net of refunds', () {
      final (start, end) = Calc.periodRange(ReportPeriod.monthly, now);
      final breakdown = Calc.categoryBreakdown(scenario(), start, end);
      expect(breakdown.first, ('Groceries', 100000));
    });
  });

  group('available to spend', () {
    test('breakdown matches hand-computed figure', () {
      final available = Calc.availableToSpend(scenario(), now);
      expect(available.balanceMinor, 8500000);
      expect(available.upcomingBillsMinor, 300000);
      expect(available.goalPaceMinor, 1000000);
      expect(available.bufferMinor, 200000);
      // 85,000 - 3,000 - 10,000 - 2,000 = 70,000.00
      expect(available.availableMinor, 7000000);
    });
  });

  group('budgets and goals', () {
    test('budget remaining uses net category spending', () {
      final data = scenario();
      final budget = data.budgets.first;
      expect(Calc.budgetSpent(data, budget, now), 100000);
      expect(Calc.budgetRemaining(data, budget, now), 100000);
    });

    test('goal monthly pace', () {
      final goal = scenario().goals.first;
      expect(Calc.goalMonthlyPace(goal, now), 1000000);
    });

    test('paused goal has no pace', () {
      final goal = scenario().goals.first.copyWith(status: GoalStatus.paused);
      expect(Calc.goalMonthlyPace(goal, now), isNull);
    });
  });

  group('cash-flow estimate', () {
    test('projected balance matches hand-computed figure', () {
      final estimate = Calc.cashFlowEstimate(scenario(), now);
      // 85,000 + 0 income - 3,000 bills - 10,000 goal pace = 72,000.00
      expect(estimate.projectedMinor, 7200000);
      expect(estimate.shortfall, isFalse);
    });
  });

  group('quick-add parsing', () {
    test('parses expense phrase', () {
      final parsed = parseQuickAdd('spent 1200 on groceries');
      expect(parsed, isNotNull);
      expect(parsed!.type, TxType.expense);
      expect(parsed.amountMinor, 120000);
      expect(parsed.category, 'Groceries');
    });

    test('parses income phrase', () {
      final parsed = parseQuickAdd('earned 50000 salary');
      expect(parsed, isNotNull);
      expect(parsed!.type, TxType.income);
      expect(parsed.amountMinor, 5000000);
      expect(parsed.category, 'Salary');
    });

    test('rejects phrases without an amount', () {
      expect(parseQuickAdd('spent money on groceries'), isNull);
      expect(parseQuickAdd(''), isNull);
    });
  });

  group('AI answers are grounded in recorded data', () {
    const ai = LocalAiAssistantService();

    test('monthly report figures', () {
      final answer = ai.answer('Give me my monthly report', scenario(), now);
      expect(answer.text, contains('PKR 80,000'));
      expect(answer.text, contains('PKR 1,000'));
      expect(answer.evidence, isNotEmpty);
    });

    test('top category answer', () {
      final answer = ai.answer(
        'Where did I spend the most this month?',
        scenario(),
        now,
      );
      expect(answer.text, contains('Groceries'));
    });

    test('admits when there is no data', () {
      final answer = ai.answer(
        'Where did I spend the most?',
        const AppData(),
        now,
      );
      expect(answer.text, contains('do not have any recorded'));
    });
  });

  group('CSV export', () {
    test('contains header and signed amounts', () {
      final csv = Calc.transactionsCsv(scenario());
      expect(csv, startsWith('date,name,type,category,account,amount'));
      expect(csv, contains('80000.00'));
      expect(csv, contains('-1200.00'));
    });
  });
}
