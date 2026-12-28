import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/widgets.dart';

/// Transaction detail with category correction and editing.
class TransactionDetailScreen extends ConsumerStatefulWidget {
  const TransactionDetailScreen({super.key, required this.transactionId});

  final String transactionId;

  @override
  ConsumerState<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState
    extends ConsumerState<TransactionDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _tagsController;
  bool _initialized = false;

  @override
  void dispose() {
    if (_initialized) {
      _nameController.dispose();
      _amountController.dispose();
      _noteController.dispose();
      _tagsController.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch only this transaction (plus currency/account name), so
    // edits elsewhere do not rebuild the form mid-typing.
    final (transaction, currency, accountName) = ref.watch(
      appDataProvider.select((d) {
        final matches = d.transactions.where(
          (t) => t.id == widget.transactionId,
        );
        final tx = matches.isEmpty ? null : matches.first;
        final name = tx == null
            ? null
            : d.accounts
                  .where((a) => a.id == tx.accountId)
                  .map((a) => a.name)
                  .firstOrNull;
        return (tx, d.settings.currencyCode, name);
      }),
    );
    if (transaction == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Transaction')),
        body: const EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Transaction not found',
          message: 'It may have been deleted.',
        ),
      );
    }
    if (!_initialized) {
      _nameController = TextEditingController(text: transaction.name);
      _amountController = TextEditingController(
        text: Money.toInputText(transaction.amountMinor),
      );
      _noteController = TextEditingController(text: transaction.note);
      _tagsController = TextEditingController(
        text: transaction.tags.join(', '),
      );
      _initialized = true;
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete transaction',
            onPressed: () async {
              final confirmed = await showConfirmDialog(
                context,
                title: 'Delete this transaction?',
                message:
                    'Balances and reports will be recalculated without it. '
                    'You can undo right after deleting.',
                confirmLabel: 'Delete',
                destructive: true,
              );
              if (!confirmed || !context.mounted) return;
              final deleted = transaction;
              // Capture before popping (see showUndoSnackBar).
              final controller = ref.read(appDataProvider.notifier);
              controller.deleteTransaction(deleted.id);
              showUndoSnackBar(
                context,
                message: 'Transaction deleted',
                onUndo: () => controller.addTransaction(deleted),
              );
              Navigator.of(context).pop();
            },
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Center(
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: context.scheme.surfaceContainerHighest,
                    child: Icon(
                      categoryIcon(transaction.category),
                      size: 28,
                      color: context.secondaryText,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  MoneyText(
                    transaction.signedMinor,
                    currencyCode: currency,
                    showSign: true,
                    colorize: true,
                    style: context.text.displaySmall,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    '${transaction.type.label} · ${formatDate(transaction.date)}'
                    '${accountName == null ? '' : ' · $accountName'}',
                    style: context.text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Name / merchant',
                    ),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Name cannot be empty'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Amount',
                      prefixText: '$currency ',
                    ),
                    validator: (value) =>
                        Money.parseToMinor(value ?? '') == null
                        ? 'Enter an amount greater than zero'
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  DropdownButtonFormField<String>(
                    initialValue: kCategories.contains(transaction.category)
                        ? transaction.category
                        : 'Other',
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      helperText:
                          'Correcting the category updates budgets and reports',
                    ),
                    items: kCategories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      ref
                          .read(appDataProvider.notifier)
                          .updateTransaction(
                            transaction.copyWith(category: value),
                          );
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  // Phase 15 cash-only: no new transfers. A legacy
                  // transfer keeps its segment so history stays
                  // correct and editable.
                  SegmentedButton<TxType>(
                    segments: [
                      const ButtonSegment(
                        value: TxType.expense,
                        label: Text('Expense'),
                      ),
                      const ButtonSegment(
                        value: TxType.income,
                        label: Text('Income'),
                      ),
                      if (transaction.type == TxType.transfer)
                        const ButtonSegment(
                          value: TxType.transfer,
                          label: Text('Transfer'),
                        ),
                      const ButtonSegment(
                        value: TxType.refund,
                        label: Text('Refund'),
                      ),
                    ],
                    selected: {transaction.type},
                    showSelectedIcon: false,
                    onSelectionChanged: (selection) {
                      ref
                          .read(appDataProvider.notifier)
                          .updateTransaction(
                            transaction.copyWith(type: selection.first),
                          );
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pending'),
                    subtitle: const Text(
                      'Excluded from balances and reports until posted',
                    ),
                    value: transaction.status == TxStatus.pending,
                    onChanged: (value) {
                      ref
                          .read(appDataProvider.notifier)
                          .updateTransaction(
                            transaction.copyWith(
                              status: value
                                  ? TxStatus.pending
                                  : TxStatus.posted,
                            ),
                          );
                    },
                  ),
                  TextFormField(
                    controller: _noteController,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _tagsController,
                    decoration: const InputDecoration(
                      labelText: 'Tags (optional, comma separated)',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () {
                      if (!_formKey.currentState!.validate()) return;
                      ref
                          .read(appDataProvider.notifier)
                          .updateTransaction(
                            transaction.copyWith(
                              name: _nameController.text.trim(),
                              amountMinor: Money.parseToMinor(
                                _amountController.text,
                              ),
                              note: _noteController.text.trim(),
                              tags: _tagsController.text
                                  .split(',')
                                  .map((t) => t.trim())
                                  .where((t) => t.isNotEmpty)
                                  .toList(),
                            ),
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Transaction saved')),
                      );
                      Navigator.of(context).pop();
                    },
                    child: const Text('Save changes'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
