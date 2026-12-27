import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/widgets.dart';
import '../khata/khata_screens.dart';
import 'committee_zakat_screens.dart';

class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch only what Plan renders (see HomeScreen for rationale).
    ref.watch(
      appDataProvider.select(
        (d) => (
          d.transactions,
          d.accounts,
          d.budgets,
          d.goals,
          d.bills,
          d.khataPeople,
          d.khataEntries,
          d.khataCommitments,
          d.committees,
          d.committeePayments,
          d.zakatRecords,
          d.settings.currencyCode,
          d.settings.startingBalanceMinor,
        ),
      ),
    );
    final data = ref.read(appDataProvider);
    final now = DateTime.now();
    final currency = data.settings.currencyCode;
    final estimate = Calc.cashFlowEstimate(data, now);
    final activeGoals = data.goals
        .where((g) => g.status != GoalStatus.archived)
        .toList();
    final sortedBills = [...data.bills]
      ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

    return Scaffold(
      appBar: AppBar(title: const Text('Plan')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.tabBottomClearance,
        ),
        children: [
          // Budgets ------------------------------------------------------
          SectionHeader(
            title: 'Budgets',
            actionLabel: 'Add',
            actionSemanticLabel: 'Add budget',
            onAction: () => _showBudgetSheet(context, ref),
          ),
          if (data.budgets.isEmpty)
            const SectionCard(
              child: EmptyState(
                compact: true,
                icon: Icons.pie_chart_outline,
                title: 'No budgets yet',
                message:
                    'Set an overall or category budget and progress is '
                    'calculated from your recorded spending.',
              ),
            )
          else
            SectionCard(
              child: Column(
                children: [
                  for (var i = 0; i < data.budgets.length; i++) ...[
                    if (i > 0) const Divider(height: AppSpacing.xl),
                    _BudgetRow(
                      budget: data.budgets[i],
                      data: data,
                      now: now,
                      currency: currency,
                      onTap: () => _showBudgetSheet(
                        context,
                        ref,
                        existing: data.budgets[i],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xl),

          // Goals --------------------------------------------------------
          SectionHeader(
            title: 'Savings goals',
            actionLabel: 'Add',
            actionSemanticLabel: 'Add savings goal',
            onAction: () => _showGoalSheet(context, ref),
          ),
          if (activeGoals.isEmpty)
            const SectionCard(
              child: EmptyState(
                compact: true,
                icon: Icons.flag_outlined,
                title: 'No savings goals yet',
                message:
                    'Add a goal with a target amount and date to see the '
                    'monthly pace needed.',
              ),
            )
          else
            SectionCard(
              child: Column(
                children: [
                  for (var i = 0; i < activeGoals.length; i++) ...[
                    if (i > 0) const Divider(height: AppSpacing.xl),
                    _GoalRow(
                      goal: activeGoals[i],
                      now: now,
                      currency: currency,
                      onTap: () => _showGoalSheet(
                        context,
                        ref,
                        existing: activeGoals[i],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xl),

          // Bills --------------------------------------------------------
          SectionHeader(
            title: 'Bills and recurring',
            actionLabel: 'Add',
            actionSemanticLabel: 'Add bill',
            onAction: () => _showBillSheet(context, ref),
          ),
          if (sortedBills.isEmpty)
            const SectionCard(
              child: EmptyState(
                compact: true,
                icon: Icons.event_repeat_outlined,
                title: 'No bills tracked yet',
                message:
                    'Add recurring bills or expected income so Home and '
                    'the cash-flow estimate can plan around them.',
              ),
            )
          else
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: [
                  for (var i = 0; i < sortedBills.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        indent: 68,
                        endIndent: AppSpacing.lg,
                      ),
                    _BillRow(
                      bill: sortedBills[i],
                      currency: currency,
                      onMarkPaid: () => ref
                          .read(appDataProvider.notifier)
                          .markBillPaid(sortedBills[i]),
                      onConfirm: () => ref
                          .read(appDataProvider.notifier)
                          .upsertBill(
                            sortedBills[i].copyWith(state: BillState.confirmed),
                          ),
                      onDelete: () => ref
                          .read(appDataProvider.notifier)
                          .deleteBill(sortedBills[i].id),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xl),

          // Udhar Khata (Phase 9) ---------------------------------------
          const KhataSection(),
          const SizedBox(height: AppSpacing.xl),

          // Committee + Zakat (Phase 13) --------------------------------
          const CommitteeSection(),
          const SizedBox(height: AppSpacing.xl),
          const ZakatSection(),
          const SizedBox(height: AppSpacing.xl),

          // Cash-flow estimate ------------------------------------------
          const SectionHeader(title: 'Cash flow (next 30 days)'),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DetailRow(
                  label: 'Current balance',
                  value: Money.format(estimate.balanceMinor, currency),
                ),
                DetailRow(
                  label: 'Expected income (confirmed)',
                  value:
                      '+${Money.format(estimate.expectedIncomeMinor, currency)}',
                ),
                DetailRow(
                  label: 'Confirmed bills due',
                  value:
                      '-${Money.format(estimate.expectedBillsMinor, currency)}',
                ),
                DetailRow(
                  label: 'Savings goal pace',
                  value: '-${Money.format(estimate.goalPaceMinor, currency)}',
                ),
                const Divider(height: AppSpacing.xl),
                DetailRow(
                  label: 'Projected balance (estimate)',
                  value: Money.format(estimate.projectedMinor, currency),
                  emphasize: true,
                ),
                if (estimate.shortfall) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_outlined,
                        size: 18,
                        color: context.warningColor,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'This estimate goes below zero. The confirmed '
                          'bills above are what drive it — consider '
                          'adjusting timing or amounts.',
                          style: context.text.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Estimate only, based on confirmed bills, expected '
                  'income, and goal pace you recorded. It is not a '
                  'guaranteed balance.',
                  style: context.text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---- Sheets ---------------------------------------------------------

  void _showBudgetSheet(
    BuildContext context,
    WidgetRef ref, {
    Budget? existing,
  }) {
    final data = ref.read(appDataProvider);
    final amountController = TextEditingController(
      text: existing == null ? '' : Money.toInputText(existing.amountMinor),
    );
    String? category = existing?.category;
    var rollover = existing?.rollover ?? false;
    final initialAmount = amountController.text;
    final initialCategory = category;
    final initialRollover = rollover;
    bool isDirty() =>
        amountController.text != initialAmount ||
        category != initialCategory ||
        rollover != initialRollover;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Ahmed 2026-12-27: an accidental slide-down must not wipe the
      // form. Close only via Save, Delete, or the X (guard asks
      // before discarding unsaved changes).
      isDismissible: false,
      enableDrag: false,
      builder: (context) => FormSheetGuard(
        isDirty: isDirty,
        child: StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.only(bottom: sheetOuterBottomInset(context)),
            child: SingleChildScrollView(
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
                  SheetHeader(
                    title: existing == null ? 'Add budget' : 'Edit budget',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DropdownButtonFormField<String?>(
                    initialValue: category,
                    decoration: const InputDecoration(labelText: 'Applies to'),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Overall spending'),
                      ),
                      ...kCategories.map(
                        (c) => DropdownMenuItem(value: c, child: Text(c)),
                      ),
                    ],
                    onChanged: (value) => setSheetState(() => category = value),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Monthly amount',
                      prefixText: '${data.settings.currencyCode} ',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Rollover'),
                    subtitle: const Text(
                      'Carry last month\'s unspent amount into this month',
                    ),
                    value: rollover,
                    onChanged: (value) => setSheetState(() => rollover = value),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () {
                      final amount = Money.parseToMinor(amountController.text);
                      if (amount == null) return;
                      ref
                          .read(appDataProvider.notifier)
                          .upsertBudget(
                            Budget(
                              id: existing?.id ?? newId(),
                              category: category,
                              amountMinor: amount,
                              rollover: rollover,
                            ),
                          );
                      Navigator.of(context).pop();
                    },
                    child: const Text('Save budget'),
                  ),
                  if (existing != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () {
                        ref
                            .read(appDataProvider.notifier)
                            .deleteBudget(existing.id);
                        Navigator.of(context).pop();
                      },
                      child: const Text('Delete budget'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showGoalSheet(
    BuildContext context,
    WidgetRef ref, {
    SavingsGoal? existing,
  }) {
    final data = ref.read(appDataProvider);
    final nameController = TextEditingController(text: existing?.name ?? '');
    final targetController = TextEditingController(
      text: existing == null ? '' : Money.toInputText(existing.targetMinor),
    );
    final currentController = TextEditingController(
      text: existing == null ? '' : Money.toInputText(existing.currentMinor),
    );
    var targetDate = existing?.targetDate;
    var status = existing?.status ?? GoalStatus.active;
    final initialName = nameController.text;
    final initialTarget = targetController.text;
    final initialCurrent = currentController.text;
    final initialDate = targetDate;
    final initialStatus = status;
    bool isDirty() =>
        nameController.text != initialName ||
        targetController.text != initialTarget ||
        currentController.text != initialCurrent ||
        targetDate != initialDate ||
        status != initialStatus;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Ahmed 2026-12-27: an accidental slide-down must not wipe the
      // form. Close only via Save, Delete, or the X (guard asks
      // before discarding unsaved changes).
      isDismissible: false,
      enableDrag: false,
      builder: (context) => FormSheetGuard(
        isDirty: isDirty,
        child: StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.only(bottom: sheetOuterBottomInset(context)),
            child: SingleChildScrollView(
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
                  SheetHeader(
                    title: existing == null ? 'Add savings goal' : 'Edit goal',
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Goal name'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: targetController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Target amount',
                      prefixText: '${data.settings.currencyCode} ',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: currentController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Already saved',
                      prefixText: '${data.settings.currencyCode} ',
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Target date'),
                    trailing: Text(
                      targetDate == null ? 'Not set' : formatDate(targetDate!),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate:
                            targetDate ??
                            DateTime.now().add(const Duration(days: 180)),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(
                          const Duration(days: 3650),
                        ),
                      );
                      if (picked != null) {
                        setSheetState(() => targetDate = picked);
                      }
                    },
                  ),
                  if (existing != null)
                    SegmentedButton<GoalStatus>(
                      segments: const [
                        ButtonSegment(
                          value: GoalStatus.active,
                          label: Text('Active'),
                        ),
                        ButtonSegment(
                          value: GoalStatus.paused,
                          label: Text('Paused'),
                        ),
                        ButtonSegment(
                          value: GoalStatus.archived,
                          label: Text('Archived'),
                        ),
                      ],
                      selected: {status},
                      showSelectedIcon: false,
                      onSelectionChanged: (selection) =>
                          setSheetState(() => status = selection.first),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () {
                      final target = Money.parseToMinor(targetController.text);
                      if (target == null ||
                          nameController.text.trim().isEmpty) {
                        return;
                      }
                      ref
                          .read(appDataProvider.notifier)
                          .upsertGoal(
                            SavingsGoal(
                              id: existing?.id ?? newId(),
                              name: nameController.text.trim(),
                              targetMinor: target,
                              currentMinor:
                                  Money.parseToMinor(currentController.text) ??
                                  0,
                              targetDate: targetDate,
                              status: status,
                            ),
                          );
                      Navigator.of(context).pop();
                    },
                    child: const Text('Save goal'),
                  ),
                  if (existing != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: () {
                        ref
                            .read(appDataProvider.notifier)
                            .deleteGoal(existing.id);
                        Navigator.of(context).pop();
                      },
                      child: const Text('Delete goal'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showBillSheet(BuildContext context, WidgetRef ref) {
    final data = ref.read(appDataProvider);
    final nameController = TextEditingController();
    final amountController = TextEditingController();
    var dueDate = DateTime.now().add(const Duration(days: 7));
    var isIncome = false;
    var cadence = 'Monthly';
    final initialDueDate = dueDate;
    bool isDirty() =>
        nameController.text.isNotEmpty ||
        amountController.text.isNotEmpty ||
        isIncome ||
        cadence != 'Monthly' ||
        dueDate != initialDueDate;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // Ahmed 2026-12-27: an accidental slide-down must not wipe the
      // form. Close only via Save, Delete, or the X (guard asks
      // before discarding unsaved changes).
      isDismissible: false,
      enableDrag: false,
      builder: (context) => FormSheetGuard(
        isDirty: isDirty,
        child: StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.only(bottom: sheetOuterBottomInset(context)),
            child: SingleChildScrollView(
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
                  const SheetHeader(title: 'Add bill or recurring income'),
                  const SizedBox(height: AppSpacing.lg),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Bill')),
                      ButtonSegment(
                        value: true,
                        label: Text('Expected income'),
                      ),
                    ],
                    selected: {isIncome},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) =>
                        setSheetState(() => isIncome = selection.first),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Expected amount',
                      prefixText: '${data.settings.currencyCode} ',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: cadence,
                    decoration: const InputDecoration(labelText: 'Cadence'),
                    items: const ['Weekly', 'Monthly', 'Quarterly', 'Yearly']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) =>
                        setSheetState(() => cadence = value ?? 'Monthly'),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.calendar_today_outlined),
                    title: const Text('Next due date'),
                    trailing: Text(formatDate(dueDate)),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: dueDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now().add(
                          const Duration(days: 3650),
                        ),
                      );
                      if (picked != null) {
                        setSheetState(() => dueDate = picked);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () {
                      final amount = Money.parseToMinor(amountController.text);
                      if (amount == null ||
                          nameController.text.trim().isEmpty) {
                        return;
                      }
                      ref
                          .read(appDataProvider.notifier)
                          .upsertBill(
                            Bill(
                              id: newId(),
                              name: nameController.text.trim(),
                              amountMinor: amount,
                              dueDate: dueDate,
                              cadence: cadence,
                              isIncome: isIncome,
                            ),
                          );
                      Navigator.of(context).pop();
                    },
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.budget,
    required this.data,
    required this.now,
    required this.currency,
    required this.onTap,
  });

  final Budget budget;
  final AppData data;
  final DateTime now;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final spent = Calc.budgetSpent(data, budget, now);
    final effective = Calc.effectiveBudget(data, budget, now);
    final remaining = effective - spent;
    final progress = effective <= 0 ? 0.0 : (spent / effective).clamp(0.0, 1.0);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(budget.title, style: context.text.titleSmall),
              ),
              MoneyText(
                remaining,
                currencyCode: currency,
                style: context.text.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(' left', style: context.text.bodySmall),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: context.borderColor,
              color: remaining < 0 ? context.negativeColor : context.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${Money.format(spent, currency)} of '
            '${Money.format(effective, currency)} this month'
            '${budget.rollover ? ' · rollover on' : ''}',
            style: context.text.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _GoalRow extends StatelessWidget {
  const _GoalRow({
    required this.goal,
    required this.now,
    required this.currency,
    required this.onTap,
  });

  final SavingsGoal goal;
  final DateTime now;
  final String currency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pace = Calc.goalMonthlyPace(goal, now);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(goal.name, style: context.text.titleSmall)),
              Text(
                '${(goal.progress * 100).toStringAsFixed(0)}%',
                style: context.text.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: goal.progress,
              minHeight: 6,
              backgroundColor: context.borderColor,
              color: context.accent,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${Money.format(goal.currentMinor, currency)} of '
            '${Money.format(goal.targetMinor, currency)}'
            '${goal.targetDate == null ? '' : ' · by ${formatDate(goal.targetDate!)}'}'
            '${pace == null ? '' : ' · pace ${Money.format(pace, currency)}/month'}'
            '${goal.status == GoalStatus.paused ? ' · paused' : ''}',
            style: context.text.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _BillRow extends StatelessWidget {
  const _BillRow({
    required this.bill,
    required this.currency,
    required this.onMarkPaid,
    required this.onConfirm,
    required this.onDelete,
  });

  final Bill bill;
  final String currency;
  final VoidCallback onMarkPaid;
  final VoidCallback onConfirm;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final stateLabel = switch (bill.state) {
      BillState.confirmed => 'Confirmed',
      BillState.detected => 'Detected — please confirm',
      BillState.paid => 'Paid',
    };
    return ListTile(
      leading: CircleAvatar(
        radius: 19,
        backgroundColor: context.scheme.surfaceContainerHighest,
        child: Icon(
          bill.isIncome
              ? Icons.trending_up_outlined
              : Icons.event_repeat_outlined,
          size: 19,
          color: context.secondaryText,
        ),
      ),
      title: Text(bill.name, style: context.text.bodyLarge),
      subtitle: Text(
        '${bill.cadence} · due ${formatDate(bill.dueDate)} · $stateLabel',
        style: context.text.bodySmall,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MoneyText(
            bill.isIncome ? bill.amountMinor : -bill.amountMinor,
            currencyCode: currency,
            showSign: true,
            colorize: true,
            style: context.text.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Bill actions',
            onSelected: (value) {
              if (value == 'paid') onMarkPaid();
              if (value == 'confirm') onConfirm();
              if (value == 'delete') onDelete();
            },
            itemBuilder: (context) => [
              if (bill.state != BillState.paid)
                const PopupMenuItem(value: 'paid', child: Text('Mark paid')),
              if (bill.state == BillState.detected)
                const PopupMenuItem(
                  value: 'confirm',
                  child: Text('Confirm recurring'),
                ),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
    );
  }
}
