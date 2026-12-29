// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/skeleton.dart';
import '../auth/auth_providers.dart';
import '../khata/commitment_due.dart';
import 'alive.dart';
import '../menu/app_menu.dart';
import '../plan/plan_screen.dart';
import '../sync/sync_coordinator.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/charts.dart';
import '../../shared/motion.dart';
import '../../shared/widgets.dart';
import '../transactions/add_transaction_sheet.dart';
import '../transactions/transaction_detail_screen.dart';

void _noopMenu() {}

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onOpenTab,
    this.onOpenMenu = _noopMenu,
  });

  /// Switches the shell tab (1 = Activity, 2 = Insights, 3 = Profile). Plan is in the menu (Phase 16).
  final ValueChanged<int> onOpenTab;

  /// Opens the hamburger menu (khata / committee / zakat).
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch only the slices Home renders, so unrelated changes (e.g.
    // notification toggles in Profile while Home is kept alive in the
    // tab stack) do not rebuild this screen and rerun its calculations.
    ref.watch(
      appDataProvider.select(
        (d) => (
          d.transactions,
          d.accounts,
          d.budgets,
          d.goals,
          d.bills,
          d.khataPeople,
          d.khataCommitments,
          d.committees,
          d.settings.currencyCode,
          d.settings.startingBalanceMinor,
          d.settings.bufferMinor,
        ),
      ),
    );
    final data = ref.read(appDataProvider);
    final now = DateTime.now();
    final currency = data.settings.currencyCode;
    final balance = Calc.totalBalance(data);
    final available = Calc.availableToSpend(data, now);
    final bills = Calc.upcomingBills(data, now, days: 30);
    final leftOfBudget = Calc.leftOfBudget(data, now);
    final recent = [...data.transactions]
      ..sort((a, b) => b.date.compareTo(a.date));
    final nextAction = Calc.nextAction(data, now);

    // Phase 15 (Ahmed): fixed header — hamburger + app name pinned
    // at the top, same size as every other tab; it no longer
    // scrolls away with the list.
    return Scaffold(
      appBar: AppHeaderBar(
        onOpenMenu: onOpenMenu,
        tabLabel: context.strings.home,
        showAppName: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.fabClearance,
        ),
        children: [
          // Phase 15 alive: greeting by time/name, one living
          // insight ranked by real urgency, forgiving weekly
          // consistency (no fragile streak, no shame).
          StaggeredFadeIn(
            index: 0,
            child: Builder(
              builder: (context) {
                final name = ref.watch(authUserProvider).value?.displayName;
                final insight = aliveInsight(data, now);
                final activeDays = activeDaysThisWeek(data, now);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      aliveGreeting(now, name),
                      style: context.text.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      consistencyLine(activeDays),
                      style: context.text.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    SectionCard(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.auto_awesome_outlined,
                            color: context.accent,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  insight.title,
                                  style: context.text.titleSmall,
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  insight.detail,
                                  style: context.text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                );
              },
            ),
          ),
          // Due khata confirmations (Phase 14).
          const DueCommitmentsBanner(),
          // Skeleton only while the first sync pull is running
          // and there is nothing local to show yet.
          if (ref.watch(syncStatusProvider).state == SyncState.syncing &&
              data.transactions.isEmpty) ...[
            const SkeletonCard(),
            const SizedBox(height: AppSpacing.lg),
          ],
          // Balance + available to spend: one hero card, one
          // dominant number. (These used to be two stacked cards
          // both shouting the same PKR 0 in the empty state.)
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.strings.totalBalance,
                  style: context.text.labelMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                MoneyText(
                  balance,
                  currencyCode: currency,
                  style: context.text.displaySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                const Divider(height: AppSpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.strings.availableToSpend,
                        style: context.text.titleSmall,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          _showAvailableBreakdown(context, available, currency),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.sm,
                        ),
                        alignment: Alignment.centerRight,
                      ),
                      child: Text(tr('How this is calculated')),
                    ),
                  ],
                ),
                MoneyText(
                  available.availableMinor,
                  currencyCode: currency,
                  style: context.text.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(_availableCopy(available), style: context.text.bodySmall),
                const SizedBox(height: AppSpacing.lg),
                // Both entry points are neutral: the solid-accent
                // FAB is the one primary Add action, so the accent
                // stays sparing instead of appearing four times.
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showAddTransactionSheet(
                          context,
                          initialType: TxType.expense,
                        ),
                        icon: const Icon(Icons.remove, size: 18),
                        label: Text(context.strings.addExpense),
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
                        label: Text(context.strings.addIncome),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Report (own widget: changing the period rebuilds only
          // this card, not the whole screen).
          _ReportCard(onOpenInsights: () => onOpenTab(2)),
          const SizedBox(height: AppSpacing.lg),

          // Next action -------------------------------------------------
          SectionCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, color: context.secondaryText),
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
          const SizedBox(height: AppSpacing.lg),

          // Upcoming bills + left of budget ----------------------------
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.strings.upcomingBills,
                        style: context.text.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (bills.isEmpty)
                        Text(
                          tr('None due in 30 days'),
                          style: context.text.bodySmall,
                        )
                      else ...[
                        MoneyText(
                          bills.fold<int>(0, (s, b) => s + b.amountMinor),
                          currencyCode: currency,
                          style: context.text.titleLarge,
                        ),
                        Text(
                          trTemplate('{name} due {date}', {
                            'name': bills.first.name,
                            'date': formatDate(bills.first.dueDate),
                          }),
                          style: context.text.bodySmall,
                        ),
                      ],
                      _CardLink(
                        label: context.strings.viewPlan,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PlanScreen(pushed: true),
                          ),
                        ),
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
                      Text(
                        context.strings.leftOfBudget,
                        style: context.text.titleSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (leftOfBudget == null)
                        Text(tr('No budget yet'), style: context.text.bodySmall)
                      else
                        MoneyText(
                          leftOfBudget,
                          currencyCode: currency,
                          style: context.text.titleLarge,
                        ),
                      Text(tr('This month'), style: context.text.bodySmall),
                      _CardLink(
                        label: context.strings.viewBudgets,
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PlanScreen(pushed: true),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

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
                    title: context.strings.recentActivity,
                    actionLabel: context.strings.seeAll,
                    onAction: () => onOpenTab(1),
                  ),
                ),
                if (recent.isEmpty)
                  EmptyState(
                    compact: true,
                    icon: Icons.receipt_long_outlined,
                    title: tr('No transactions yet'),
                    message: tr(
                      'Your latest income and spending will appear here.',
                    ),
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

  /// Natural-language summary of the available-to-spend deductions.
  /// (Was: "After 0 confirmed bill(s) due in 30 days, …" even when
  /// nothing was being deducted at all.)
  static String _availableCopy(AvailableToSpend available) {
    final deductions = <String>[
      if (available.billCount == 1)
        tr('1 confirmed bill due in the next 30 days')
      else if (available.billCount > 1)
        trTemplate('{count} confirmed bills due in the next 30 days', {
          'count': '${available.billCount}',
        }),
      if (available.goalPaceMinor > 0) tr('your savings goal pace'),
      if (available.bufferMinor > 0) tr('your safety buffer'),
    ];
    if (deductions.isEmpty) {
      return tr(
        'No confirmed bills due in the next 30 days, so this matches your balance.',
      );
    }
    final list = deductions.length == 1
        ? deductions.single
        : trTemplate('{items} and {last}', {
            'items': deductions.sublist(0, deductions.length - 1).join(', '),
            'last': deductions.last,
          });
    return trTemplate('After {list}.', {'list': list});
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
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          sheetBottomPadding(context),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(tr('How this is calculated'), style: context.text.titleLarge),
            const SizedBox(height: AppSpacing.md),
            DetailRow(
              label: tr('Total balance'),
              value: Money.format(available.balanceMinor, currency),
            ),
            DetailRow(
              label: trTemplate('Confirmed bills due in 30 days ({count})', {
                'count': '${available.billCount}',
              }),
              value: '-${Money.format(available.upcomingBillsMinor, currency)}',
            ),
            DetailRow(
              label: tr('Savings goal pace (this month)'),
              value: '-${Money.format(available.goalPaceMinor, currency)}',
            ),
            DetailRow(
              label: tr('Your safety buffer'),
              value: '-${Money.format(available.bufferMinor, currency)}',
            ),
            const Divider(height: AppSpacing.xl),
            DetailRow(
              label: tr('Available to spend'),
              value: Money.format(available.availableMinor, currency),
              emphasize: true,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              tr(
                'Only your recorded data is used. Pending transactions do not count. Adjust the buffer in Profile settings.',
              ),
              style: context.text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Flush-left card link with a full 48dp touch target.
class _CardLink extends StatelessWidget {
  const _CardLink({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          padding: const EdgeInsetsDirectional.only(end: AppSpacing.sm),
          alignment: AlignmentDirectional.centerStart,
        ),
        child: Text(label),
      ),
    );
  }
}

/// Income-vs-expenses report card. Owns the selected period so
/// switching Weekly/Monthly/Yearly rebuilds only this card (and its
/// calculations), not the whole Home screen.
class _ReportCard extends ConsumerStatefulWidget {
  const _ReportCard({required this.onOpenInsights});

  final VoidCallback onOpenInsights;

  @override
  ConsumerState<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends ConsumerState<_ReportCard> {
  ReportPeriod _period = ReportPeriod.monthly;

  @override
  Widget build(BuildContext context) {
    ref.watch(
      appDataProvider.select((d) => (d.transactions, d.settings.currencyCode)),
    );
    final data = ref.read(appDataProvider);
    final now = DateTime.now();
    final currency = data.settings.currencyCode;
    final income = Calc.incomeForPeriod(data, _period, now);
    final spent = Calc.spentForPeriod(data, _period, now);
    final isEmpty = income == 0 && spent == 0;
    // Buckets are only needed when there is something to draw.
    final buckets = isEmpty
        ? const <(String, int, int)>[]
        : Calc.reportBuckets(data, _period, now);

    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: tr('Income and expenses'),
            actionLabel: tr('Insights'),
            onAction: widget.onOpenInsights,
          ),
          SegmentedButton<ReportPeriod>(
            segments: [
              ButtonSegment(
                value: ReportPeriod.weekly,
                label: Text(tr('Weekly')),
              ),
              ButtonSegment(
                value: ReportPeriod.monthly,
                label: Text(tr('Monthly')),
              ),
              ButtonSegment(
                value: ReportPeriod.yearly,
                label: Text(tr('Yearly')),
              ),
            ],
            selected: {_period},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                setState(() => _period = selection.first),
          ),
          const SizedBox(height: AppSpacing.md),
          if (isEmpty)
            EmptyState(
              compact: true,
              icon: Icons.bar_chart_outlined,
              title: trTemplate('No activity {period}', {
                'period': Calc.periodLabel(_period).toLowerCase(),
              }),
              message: tr(
                'Add income or an expense and this report will be calculated from your entries.',
              ),
            )
          else ...[
            IncomeExpenseBars(buckets: buckets),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                _LegendDot(color: context.positiveColor, label: tr('Income')),
                const SizedBox(width: AppSpacing.lg),
                _LegendDot(
                  color: context.expenseChartColor,
                  label: tr('Expenses'),
                ),
              ],
            ),
          ],
          const Divider(height: AppSpacing.xl),
          DetailRow(label: tr('Earned'), value: Money.format(income, currency)),
          DetailRow(
            label: tr('Spent (net of refunds)'),
            value: Money.format(spent, currency),
          ),
          DetailRow(
            label: tr('Difference'),
            value: Money.format(income - spent, currency, showSign: true),
            emphasize: true,
          ),
        ],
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
