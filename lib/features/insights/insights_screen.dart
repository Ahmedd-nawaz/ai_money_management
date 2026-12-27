import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/charts.dart';
import '../../shared/widgets.dart';
import '../ai/gemini_service.dart';
import '../ai/quick_add_ai_screen.dart';
import '../ai/voice_input.dart';
import 'ai_assistant_service.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.fabClearance,
        ),
        children: const [
          _AiAssistantCard(),
          SizedBox(height: AppSpacing.xl),
          _ReportsSection(),
        ],
      ),
    );
  }
}

/// AI assistant card. Owns the chat state and reads app data only
/// when a question is asked, so data changes elsewhere do not
/// rebuild the chat and chat updates do not rebuild the reports.
class _AiAssistantCard extends ConsumerStatefulWidget {
  const _AiAssistantCard();

  @override
  ConsumerState<_AiAssistantCard> createState() => _AiAssistantCardState();
}

class _AiAssistantCardState extends ConsumerState<_AiAssistantCard> {
  final _localAi = const LocalAiAssistantService();
  final _questionController = TextEditingController();
  final List<(bool, String, AiAnswer?)> _chat = [];
  bool _asking = false;

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _ask(String question) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || _asking) return;
    final data = ref.read(appDataProvider);
    final ai = ref.read(aiServiceProvider);
    final history = [for (final (isUser, text, _) in _chat) (isUser, text)];
    setState(() {
      _chat.add((true, trimmed, null));
      _questionController.clear();
      _asking = ai.isConfigured;
    });
    if (!ai.isConfigured) {
      // Honest fallback: deterministic on-device answers, clearly
      // labeled as such — never presented as Gemini.
      final answer = _localAi.answer(trimmed, data, DateTime.now());
      setState(() => _chat.add((false, answer.text, answer)));
      return;
    }
    try {
      final text = await ai.ask(
        question: trimmed,
        data: data,
        now: DateTime.now(),
        history: history,
      );
      if (!mounted) return;
      setState(() {
        _asking = false;
        _chat.add((
          false,
          text,
          const AiAnswer(
            text: '',
            dateRangeLabel: 'From your recorded data · Gemini',
          ),
        ));
      });
    } on AiException catch (e) {
      if (!mounted) return;
      setState(() {
        _asking = false;
        _chat.add((false, e.message, null));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader(title: 'AI assistant'),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                ref.watch(aiServiceProvider).isConfigured
                    ? 'Ask about your recorded money in English or '
                          'Roman Urdu — e.g. "is mahine khana par '
                          'kitna kharcha hua?" Gemini answers only '
                          'from your own records.'
                    : 'Gemini AI is not connected yet, so answers '
                          'below are calculated on this device from '
                          'your entries. Connect the free Gemini '
                          'key (docs/PHASE_8_SETUP.md) for real AI '
                          'answers.',
                style: context.text.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                kAiDisclaimer,
                style: context.text.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final question
                      in LocalAiAssistantService.suggestedQuestions)
                    ActionChip(
                      label: Text(question),
                      onPressed: () => _ask(question),
                    ),
                ],
              ),
              if (_chat.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                for (final (isUser, text, answer) in _chat)
                  _ChatBubble(isUser: isUser, text: text, answer: answer),
              ],
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const QuickAddAiScreen()),
                ),
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('Quick add with AI (voice or type)'),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _questionController,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _ask,
                      decoration: const InputDecoration(
                        hintText: 'Ask where your money went…',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  IconButton.filled(
                    onPressed: _asking
                        ? null
                        : () => _ask(_questionController.text),
                    icon: _asking
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.arrow_upward),
                    tooltip: 'Send',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(kAiPrivacyNote, style: context.text.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

/// Reports below the assistant. Watches only the slices it renders.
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
    final donutColors = DonutChart.palette(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Category breakdown ------------------------------------------
        const SectionHeader(title: 'Spending by category (this month)'),
        SectionCard(
          child: categories.isEmpty
              ? const EmptyState(
                  compact: true,
                  icon: Icons.donut_large_outlined,
                  title: 'No spending this month',
                  message: 'Category shares appear once expenses are recorded.',
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DonutChart(slices: categories.take(7).toList()),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        children: [
                          for (var i = 0; i < categories.take(7).length; i++)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color:
                                          donutColors[i % donutColors.length],
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      categories[i].$1,
                                      style: context.text.bodyMedium,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  MoneyText(
                                    categories[i].$2,
                                    currencyCode: currency,
                                    style: context.text.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.xl),

        // Month over month + trend ------------------------------------
        const SectionHeader(title: 'Month over month'),
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DetailRow(
                label: 'Spent so far this month',
                value: Money.format(thisMonthSpent, currency),
              ),
              DetailRow(
                label: 'Same period last month',
                value: Money.format(lastMonthSpent, currency),
              ),
              DetailRow(
                label: 'Difference',
                value: Money.format(monthDelta, currency, showSign: true),
                emphasize: true,
              ),
              Text(
                monthDelta > 0
                    ? 'Spending is higher than the same point last month.'
                    : monthDelta < 0
                    ? 'Spending is lower than the same point last month.'
                    : 'Spending matches the same point last month.',
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionHeader(title: 'Balance trend (30 days)'),
        SectionCard(
          child: data.transactions.isEmpty
              ? const EmptyState(
                  compact: true,
                  icon: Icons.show_chart_outlined,
                  title: 'No balance history yet',
                  message:
                      'The trend is reconstructed from your recorded '
                      'transactions.',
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
        const SectionHeader(title: 'Top merchants (this month)'),
        SectionCard(
          child: merchants.isEmpty
              ? const EmptyState(
                  compact: true,
                  icon: Icons.storefront_outlined,
                  title: 'No merchant spending yet',
                  message: 'Your largest merchants will be listed here.',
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
        const SectionHeader(title: 'Budget performance'),
        SectionCard(
          child: data.budgets.isEmpty
              ? const EmptyState(
                  compact: true,
                  icon: Icons.pie_chart_outline,
                  title: 'No budgets yet',
                  message: 'Create a budget in Plan to track performance.',
                )
              : Column(
                  children: [
                    for (final budget in data.budgets)
                      DetailRow(
                        label: budget.title,
                        value:
                            '${Money.format(Calc.budgetSpent(data, budget, now), currency)}'
                            ' of ${Money.format(Calc.effectiveBudget(data, budget, now), currency)}',
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.isUser,
    required this.text,
    required this.answer,
  });

  final bool isUser;
  final String text;
  final AiAnswer? answer;

  @override
  Widget build(BuildContext context) {
    final alignment = isUser
        ? CrossAxisAlignment.end
        : CrossAxisAlignment.start;
    final bubbleColor = isUser
        ? context.accent.withValues(alpha: context.isDark ? 0.25 : 0.14)
        : context.scheme.surfaceContainerHighest;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 520),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm + 2,
            ),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (text.isNotEmpty) Text(text, style: context.text.bodyMedium),
                if (answer != null && answer!.evidence.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  for (final line in answer!.evidence)
                    Text('• $line', style: context.text.bodySmall),
                ],
                if (answer != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(answer!.dateRangeLabel, style: context.text.labelSmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
