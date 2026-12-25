import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/charts.dart';
import '../../shared/widgets.dart';
import '../transactions/add_transaction_sheet.dart';
import '../transactions/transaction_detail_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.onOpenTab});

  /// Switches the shell tab (1 = Activity, 2 = Plan, 3 = Insights).
  final ValueChanged<int> onOpenTab;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  ReportPeriod _period = ReportPeriod.monthly;

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final now = DateTime.now();
    final currency = data.settings.currencyCode;
    final balance = Calc.totalBalance(data);
    final available = Calc.availableToSpend(data, now);
    final income = Calc.incomeForPeriod(data, _period, now);
    final spent = Calc.spentForPeriod(data, _period, now);
    final buckets = Calc.reportBuckets(data, _period, now);
    final bills = Calc.upcomingBills(data, now, days: 30);
    final leftOfBudget = Calc.leftOfBudget(data, now);
    final recent = [...data.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final nextAction = Calc.nextAction(data, now);
    final includedAccounts = data.accounts
        .where((a) => a.includedInOverview)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Home')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          120,
        ),
        children: [
          // Balance ----------------------------------------------------
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total balance', style: context.text.labelMedium),
                const SizedBox(height: AppSpacing.xs),
                MoneyText(
                  balance,
                  currencyCode: currency,
                  style: context.text.displaySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  includedAccounts.isEmpty
                      ? 'Starting balance only — add accounts in Profile'
                      : 'Includes ${includedAccounts.map((a) => a.name).join(', ')}'
                            '${data.settings.startingBalanceMinor != 0 ? ' and your starting balance' : ''}. '
                            'Manual data, updated by you.',
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => showAddTransactionSheet(
                          context,
                          initialType: TxType.expense,
                        ),
                        icon: const Icon(Icons.remove, size: 18),
                        label: const Text('Add expense'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showAddTransactionSheet(
                          context,
                          initialType: TxType.income,
                        ),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('Add income'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Available to spend ----------------------------------------
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Available to spend',
                        style: context.text.titleMedium,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          _showAvailableBreakdown(context, available, currency),
                      child: const Text('How this is calculated'),
                    ),
                  ],
                ),
                MoneyText(
                  available.availableMinor,
                  currencyCode: currency,
                  style: context.text.headlineSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'After ${available.billCount} confirmed bill(s) due in '
                  '30 days, savings goal pace, and your safety buffer.',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Report ------------------------------------------------------
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: 'Income and expenses',
                  actionLabel: 'Insights',
                  onAction: () => widget.onOpenTab(3),
                ),
                SegmentedButton<ReportPeriod>(
                  segments: const [
                    ButtonSegment(
                      value: ReportPeriod.weekly,
                      label: Text('Weekly'),
                    ),
                    ButtonSegment(
                      value: ReportPeriod.monthly,
                      label: Text('Monthly'),
                    ),
                    ButtonSegment(
                      value: ReportPeriod.yearly,
                      label: Text('Yearly'),
                    ),
                  ],
                  selected: {_period},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) =>
                      setState(() => _period = selection.first),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (income == 0 && spent == 0)
                  EmptyState(
                    icon: Icons.bar_chart_outlined,
                    title:
                        'No activity ${Calc.periodLabel(_period).toLowerCase()}',
                    message:
                        'Add income or an expense and this report will be '
                        'calculated from your entries.',
                  )
                else ...[
                  IncomeExpenseBars(buckets: buckets),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      _LegendDot(color: context.accent, label: 'Income'),
                      const SizedBox(width: AppSpacing.lg),
                      _LegendDot(
                        color: context.secondaryText.withValues(alpha: 0.55),
                        label: 'Expenses',
                      ),
                    ],
                  ),
                ],
                const Divider(height: AppSpacing.xl),
                DetailRow(
                  label: 'Earned',
                  value: Money.format(income, currency),
                ),
                DetailRow(
                  label: 'Spent (net of refunds)',
                  value: Money.format(spent, currency),
                ),
                DetailRow(
                  label: 'Difference',
                  value: Money.format(income - spent, currency, showSign: true),
                  emphasize: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Next action -------------------------------------------------
          SectionCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, color: context.accent),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nextAction.title, style: context.text.titleSmall),
                      const SizedBox(height: AppSpacing.xs),
                      Text(nextAction.detail, style: context.text.bodySmall),
                      if (nextAction.amountMinor != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        MoneyText(
                          nextAction.amountMinor!,
                          currencyCode: currency,
                          style: context.text.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Upcoming bills + left of budget ----------------------------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Upcoming bills', style: context.text.titleSmall),
                      const SizedBox(height: AppSpacing.sm),
                      if (bills.isEmpty)
                        Text(
                          'None due in 30 days',
                          style: context.text.bodySmall,
                        )
                      else ...[
                        MoneyText(
                          bills.fold<int>(0, (s, b) => s + b.amountMinor),
                          currencyCode: currency,
                          style: context.text.titleLarge,
                        ),
                        Text(
                          '${bills.first.name} due '
                          '${formatDate(bills.first.dueDate)}',
                          style: context.text.bodySmall,
                        ),
                      ],
                      TextButton(
                        onPressed: () => widget.onOpenTab(2),
                        child: const Text('View plan'),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Left of budget', style: context.text.titleSmall),
                      const SizedBox(height: AppSpacing.sm),
                      if (leftOfBudget == null)
                        Text('No budget yet', style: context.text.bodySmall)
                      else
                        MoneyText(
                          leftOfBudget,
                          currencyCode: currency,
                          style: context.text.titleLarge,
                        ),
                      Text('This month', style: context.text.bodySmall),
                      TextButton(
                        onPressed: () => widget.onOpenTab(2),
                        child: const Text('View budgets'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Recent transactions ----------------------------------------
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: SectionHeader(
                    title: 'Recent activity',
                    actionLabel: 'See all',
                    onAction: () => widget.onOpenTab(1),
                  ),
                ),
                if (recent.isEmpty)
                  const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No transactions yet',
                    message:
                        'Your latest income and spending will appear here.',
                  )
                else
                  for (final transaction in recent.take(5))
                    TransactionTile(
                      transaction: transaction,
                      currencyCode: currency,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TransactionDetailScreen(
                            transactionId: transaction.id,
                          ),
                        ),
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAvailableBreakdown(
    BuildContext context,
    AvailableToSpend available,
    String currency,
  ) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('How this is calculated', style: context.text.titleLarge),
            const SizedBox(height: AppSpacing.md),
            DetailRow(
              label: 'Total balance (included accounts)',
              value: Money.format(available.balanceMinor, currency),
            ),
            DetailRow(
              label: 'Confirmed bills due in 30 days (${available.billCount})',
              value: '-${Money.format(available.upcomingBillsMinor, currency)}',
            ),
            DetailRow(
              label: 'Savings goal pace (this month)',
              value: '-${Money.format(available.goalPaceMinor, currency)}',
            ),
            DetailRow(
              label: 'Your safety buffer',
              value: '-${Money.format(available.bufferMinor, currency)}',
            ),
            const Divider(height: AppSpacing.xl),
            DetailRow(
              label: 'Available to spend',
              value: Money.format(available.availableMinor, currency),
              emphasize: true,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Only your recorded data is used. Pending transactions and '
              'excluded accounts do not count. Adjust the buffer in '
              'Profile settings.',
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(label, style: context.text.bodySmall),
      ],
    );
  }
}
