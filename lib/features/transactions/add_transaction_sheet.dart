// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/widgets.dart';

/// Opens the Add Transaction bottom sheet. [initialType] preselects
/// expense/income from Home's clear entry points.
Future<void> showAddTransactionSheet(
  BuildContext context, {
  TxType initialType = TxType.expense,
  String initialName = '',
  String initialNote = '',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // Ahmed 2026-12-27: accidental slide-down must not wipe the form.
    isDismissible: false,
    enableDrag: false,
    builder: (context) => AddTransactionSheet(
      initialType: initialType,
      initialName: initialName,
      initialNote: initialNote,
    ),
  );
}

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({
    super.key,
    this.initialType = TxType.expense,
    this.initialName = '',
    this.initialNote = '',
  });

  final TxType initialType;

  /// Prefill for the AI quick-add manual fallback path.
  final String initialName;
  final String initialNote;

  @override
  ConsumerState<AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  late final _nameController = TextEditingController(text: widget.initialName);
  late final _noteController = TextEditingController(text: widget.initialNote);
  final _tagsController = TextEditingController();

  late TxType _type = widget.initialType;
  String _category = 'Other';
  String? _accountId;
  String? _toAccountId;
  DateTime _date = DateTime.now();
  bool _pending = false;

  bool get _isDirty =>
      _amountController.text.isNotEmpty ||
      _nameController.text != widget.initialName ||
      _noteController.text != widget.initialNote ||
      _tagsController.text.isNotEmpty ||
      _type != widget.initialType ||
      _category != 'Other' ||
      _accountId != null ||
      _toAccountId != null ||
      _pending;

  @override
  void dispose() {
    _amountController.dispose();
    _nameController.dispose();
    _noteController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  void _save() {
    final data = ref.read(appDataProvider);
    if (!_formKey.currentState!.validate()) return;
    final amountMinor = Money.parseToMinor(_amountController.text);
    if (amountMinor == null) return;
    final accountId =
        _accountId ?? (data.accounts.isEmpty ? '' : data.accounts.first.id);
    final transaction = Transaction(
      id: newId(),
      name: _nameController.text.trim(),
      amountMinor: amountMinor,
      type: _type,
      category: _type == TxType.transfer ? 'Transfer' : _category,
      accountId: accountId,
      toAccountId: _type == TxType.transfer ? _toAccountId : null,
      date: _date,
      status: _pending ? TxStatus.pending : TxStatus.posted,
      note: _noteController.text.trim(),
      tags: _tagsController.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList(),
    );
    // Capture the controller and show the snackbar BEFORE popping:
    // after pop this sheet (and its ref) is disposed, which is why
    // Undo used to throw and do nothing.
    final controller = ref.read(appDataProvider.notifier);
    controller.addTransaction(transaction);
    showUndoSnackBar(
      context,
      message: trTemplate('{type} added', {'type': _type.label}),
      onUndo: () => controller.deleteTransaction(transaction.id),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // Only currency is rendered here (cash-only, Phase 15); typing in the form
    // or unrelated data changes must not rebuild the whole sheet.
    final currency = ref.watch(
      appDataProvider.select((d) => d.settings.currencyCode),
    );
    return FormSheetGuard(
      isDirty: () => _isDirty,
      onSave: (_) => _save(),
      child: Padding(
        padding: EdgeInsets.only(bottom: sheetOuterBottomInset(context)),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            // Clear of Android's system navigation buttons.
            sheetBottomPadding(context),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SheetHeader(title: tr('Add transaction')),
                const SizedBox(height: AppSpacing.lg),
                SegmentedButton<TxType>(
                  segments: [
                    ButtonSegment(
                      value: TxType.expense,
                      label: Text(tr('Expense')),
                    ),
                    ButtonSegment(
                      value: TxType.income,
                      label: Text(tr('Income')),
                    ),
                    ButtonSegment(
                      value: TxType.refund,
                      label: Text(tr('Refund')),
                    ),
                  ],
                  selected: {_type},
                  onSelectionChanged: (selection) =>
                      setState(() => _type = selection.first),
                  showSelectedIcon: false,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  autofocus: true,
                  style: context.text.headlineSmall,
                  decoration: InputDecoration(
                    labelText: tr('Amount'),
                    prefixText: '$currency ',
                  ),
                  validator: (value) => Money.parseToMinor(value ?? '') == null
                      ? tr('Enter an amount greater than zero')
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: _type == TxType.income
                        ? tr('Source (e.g. Salary)')
                        : tr('Name / merchant'),
                  ),
                  validator: (value) => (value == null || value.trim().isEmpty)
                      ? tr('Give this transaction a name')
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                if (_type != TxType.transfer)
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: InputDecoration(labelText: tr('Category')),
                    items: kCategories
                        .map(
                          (c) => DropdownMenuItem(value: c, child: Text(tr(c))),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _category = value ?? 'Other'),
                  ),
                if (_type != TxType.transfer)
                  const SizedBox(height: AppSpacing.md),
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(tr('Date')),
                  trailing: Text(formatDate(_date)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (picked != null) setState(() => _date = picked);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('Pending')),
                  subtitle: Text(
                    tr('Excluded from balances and reports until posted'),
                  ),
                  value: _pending,
                  onChanged: (value) => setState(() => _pending = value),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _noteController,
                  decoration: InputDecoration(labelText: tr('Note (optional)')),
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _tagsController,
                  decoration: InputDecoration(
                    labelText: tr('Tags (optional, comma separated)'),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(
                  onPressed: _save,
                  child: Text(
                    trTemplate('Add {type}', {
                      'type': _type.label.toLowerCase(),
                    }),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
