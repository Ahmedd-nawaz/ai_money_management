// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../menu/app_menu.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/charts.dart';
import '../../shared/widgets.dart';

void _noopMenu() {}

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key, this.onOpenMenu = _noopMenu});

  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppHeaderBar(
        onOpenMenu: onOpenMenu,
        tabLabel: context.strings.insights,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.tabBottomClearance,
        ),
        // Phase 10 (Ahmed): no AI assistant on Insights — AI entry
        // is the labeled button on Home only. Charts/reports stay.
        children: const [_ReportsSection()],
      ),
    );
  }
}

/// Insight reports. Watches only the slices it renders.
class _ReportsSection extends ConsumerWidget {
  const _ReportsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(
      appDataProvider.select(
        (d) => (
          d.transactions,
          d.accounts,
          d.budgets,
          d.settings.currencyCode,
          d.settings.startingBalanceMinor,
        ),
      ),
    );
    final data = ref.read(appDataProvider);
    final now = DateTime.now();
    final currency = data.settings.currencyCode;
    final (monthStart, monthEnd) = Calc.periodRange(ReportPeriod.monthly, now);
    final categories = Calc.categoryBreakdown(data, monthStart, monthEnd);
    final merchants = Calc.merchantBreakdown(data, monthStart, monthEnd);
    final trend = data.transactions.isEmpty
        ? const <int>[]
        : Calc.balanceTrend(data, now);

    // Comparable month-over-month: same elapsed days last month.
    final lastMonthStart = DateTime(now.year, now.month - 1);
    final lastMonthComparableEnd = lastMonthStart.add(Duration(days: now.day));
    final thisMonthSpent = Calc.spentBetween(
      data,
      monthStart,
      now.add(const Duration(days: 1)),
    );
    final lastMonthSpent = Calc.spentBetween(
      data,
      lastMonthStart,
      lastMonthComparableEnd,
    );
    final monthDelta = thisMonthSpent - lastMonthSpent;
    // Top 6 + aggregated Other so slices sum to total spending
    // and legend percentages are honest (audit F12).
    final categoryTotal = categories.fold<int>(0, (s, e) => s + e.$2);
    final donutSlices = <(String, int)>[];
    var otherTotal = 0;
    for (var i = 0; i < categories.length; i++) {
      if (i < 6 && categories[i].$1 != 'Other') {
        donutSlices.add(categories[i]);
      } else {
        otherTotal += categories[i].$2;
      }
    }
    if (otherTotal > 0) donutSlices.add(('Other', otherTotal));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Category breakdown ------------------------------------------
        SectionHeader(title: tr('Spending by category (this month)')),
        SectionCard(
          child: categories.isEmpty
              ? EmptyState(
                  compact: true,
                  icon: Icons.donut_large_outlined,
                  title: tr('No spending this month'),
                  message: tr(
                    'Category shares appear once expenses are recorded.',
                  ),
                )
              : _CategoryBreakdown(
                  slices: donutSlices,
                  totalMinor: categoryTotal,
                  currency: currency,
                ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Month over month + trend ------------------------------------
        SectionHeader(title: tr('Month over month')),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DetailRow(
                label: tr('Spent so far this month'),
                value: Money.format(thisMonthSpent, currency),
              ),
              DetailRow(
                label: tr('Same period last month'),
                value: Money.format(lastMonthSpent, currency),
              ),
              DetailRow(
                label: tr('Difference'),
                value: Money.format(monthDelta, currency, showSign: true),
                emphasize: true,
              ),
              Text(
                monthDelta > 0
                    ? tr('Spending is higher than the same point last month.')
                    : monthDelta < 0
                    ? tr('Spending is lower than the same point last month.')
                    : tr('Spending matches the same point last month.'),
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(title: tr('Balance trend (30 days)')),
        SectionCard(
          child: data.transactions.isEmpty
              ? EmptyState(
                  compact: true,
                  icon: Icons.show_chart_outlined,
                  title: tr('No balance history yet'),
                  message: tr(
                    'The trend is reconstructed from your recorded transactions.',
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TrendLine(points: trend),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          Money.compact(trend.first, currency),
                          style: context.text.bodySmall,
                        ),
                        Text(
                          Money.compact(trend.last, currency),
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Merchants + budget performance ------------------------------
        SectionHeader(title: tr('Top merchants (this month)')),
        SectionCard(
          child: merchants.isEmpty
              ? EmptyState(
                  compact: true,
                  icon: Icons.storefront_outlined,
                  title: tr('No merchant spending yet'),
                  message: tr('Your largest merchants will be listed here.'),
                )
              : Column(
                  children: [
                    for (final (name, amount) in merchants.take(5))
                      DetailRow(
                        label: name,
                        value: Money.format(amount, currency),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(title: tr('Budget performance')),
        SectionCard(
          child: data.budgets.isEmpty
              ? EmptyState(
                  compact: true,
                  icon: Icons.pie_chart_outline,
                  title: tr('No budgets yet'),
                  message: tr('Create a budget in Plan to track performance.'),
                )
              : Column(
                  children: [
                    for (final budget in data.budgets)
                      DetailRow(
                        label: budget.title,
                        value: trTemplate('{spent} of {limit}', {
                          'spent': Money.format(
                            Calc.budgetSpent(data, budget, now),
                            currency,
                          ),
                          'limit': Money.format(
                            Calc.effectiveBudget(data, budget, now),
                            currency,
                          ),
                        }),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Category donut + legend (Phase 12 legend fix).
///
/// The old side-by-side row squeezed the legend into the space left
/// beside a 150dp donut, so names like "Bills & Utilities" were
/// ellipsized into fragments on a 360dp phone. Now the donut sits
/// on top (centered) at phone widths and on the left only when the
/// card is wide, and every legend row is full-width: color dot +
/// FULL category name (wraps to a second line, never ellipsis) +
/// amount + percent.
class _CategoryBreakdown extends StatelessWidget {
  const _CategoryBreakdown({
    required this.slices,
    required this.totalMinor,
    required this.currency,
  });

  final List<(String, int)> slices;
  final int totalMinor;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final legend = Column(
          children: [
            for (final slice in slices)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: DonutChart.colorForCategory(context, slice.$1),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        slice.$1,
                        style: context.text.bodyMedium,
                        // Full name always: wrap, never truncate.
                        softWrap: true,
                        overflow: TextOverflow.visible,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    MoneyText(
                      slice.$2,
                      currencyCode: currency,
                      style: context.text.bodyMedium,
                    ),
                    SizedBox(
                      width: 44,
                      child: Text(
                        totalMinor == 0
                            ? ''
                            : '${(slice.$2 / totalMinor * 100).round()}%',
                        textAlign: TextAlign.end,
                        style: context.text.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

        if (constraints.maxWidth >= 560) {
          // Wide card: donut left, legend takes the rest.
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DonutChart(
                slices: slices,
                size: 170,
                centerLabel: Money.format(totalMinor, currency),
              ),
              const SizedBox(width: AppSpacing.xl),
              Expanded(child: legend),
            ],
          );
        }
        // Phone width: donut on top, legend rows full-width below.
        final donutSize = constraints.maxWidth.clamp(140.0, 190.0);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: DonutChart(
                slices: slices,
                size: donutSize,
                centerLabel: Money.format(totalMinor, currency),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            legend,
          ],
        );
      },
    );
  }
}
