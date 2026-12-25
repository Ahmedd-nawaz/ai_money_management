import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/widgets.dart';
import '../transactions/add_transaction_sheet.dart';
import '../transactions/transaction_detail_screen.dart';

enum _Filter { all, income, expense, transfer, refund, pending }

extension on _Filter {
  String get label => switch (this) {
    _Filter.all => 'All',
    _Filter.income => 'Income',
    _Filter.expense => 'Expenses',
    _Filter.transfer => 'Transfers',
    _Filter.refund => 'Refunds',
    _Filter.pending => 'Pending',
  };
}

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  String _query = '';
  _Filter _filter = _Filter.all;

  bool _matches(Transaction t) {
    final typeOk = switch (_filter) {
      _Filter.all => true,
      _Filter.income => t.type == TxType.income,
      _Filter.expense => t.type == TxType.expense,
      _Filter.transfer => t.type == TxType.transfer,
      _Filter.refund => t.type == TxType.refund,
      _Filter.pending => t.status == TxStatus.pending,
    };
    if (!typeOk) return false;
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return t.name.toLowerCase().contains(q) ||
        t.category.toLowerCase().contains(q) ||
        t.note.toLowerCase().contains(q) ||
        t.tags.any((tag) => tag.toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final currency = data.settings.currencyCode;
    final now = DateTime.now();
    final filtered = data.transactions.where(_matches).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    // Group by calendar day, newest first.
    final groups = <DateTime, List<Transaction>>{};
    for (final t in filtered) {
      final day = DateTime(t.date.year, t.date.month, t.date.day);
      groups.putIfAbsent(day, () => []).add(t);
    }
    final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));

    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: TextField(
              onChanged: (value) => setState(() => _query = value.trim()),
              decoration: const InputDecoration(
                hintText: 'Search transactions',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                for (final filter in _Filter.values) ...[
                  ChoiceChip(
                    label: Text(filter.label),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Expanded(
            child: filtered.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: data.transactions.isEmpty
                        ? 'No transactions yet'
                        : 'Nothing matches',
                    message: data.transactions.isEmpty
                        ? 'Add your first income or expense with the + '
                              'button and it will appear here.'
                        : 'Try a different search or filter.',
                    actionLabel: data.transactions.isEmpty
                        ? 'Add transaction'
                        : null,
                    onAction: data.transactions.isEmpty
                        ? () => showAddTransactionSheet(context)
                        : null,
                  )
                : ListView(
                    padding: const EdgeInsets.only(bottom: 120),
                    children: [
                      for (final day in days) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.lg,
                            AppSpacing.sm,
                          ),
                          child: Text(
                            formatDayLabel(day, now),
                            style: context.text.labelMedium,
                          ),
                        ),
                        SectionCard(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xs,
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < groups[day]!.length; i++) ...[
                                if (i > 0)
                                  const Divider(
                                    height: 1,
                                    indent: 68,
                                    endIndent: AppSpacing.lg,
                                  ),
                                Dismissible(
                                  key: ValueKey(groups[day]![i].id),
                                  direction: DismissDirection.endToStart,
                                  background: Container(
                                    alignment: Alignment.centerRight,
                                    padding: const EdgeInsets.only(
                                      right: AppSpacing.lg,
                                    ),
                                    color: AppColors.negative.withValues(
                                      alpha: 0.12,
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline,
                                      color: AppColors.negative,
                                    ),
                                  ),
                                  onDismissed: (_) {
                                    final deleted = groups[day]![i];
                                    ref
                                        .read(appDataProvider.notifier)
                                        .deleteTransaction(deleted.id);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: const Text(
                                          'Transaction deleted',
                                        ),
                                        action: SnackBarAction(
                                          label: 'Undo',
                                          onPressed: () => ref
                                              .read(appDataProvider.notifier)
                                              .addTransaction(deleted),
                                        ),
                                      ),
                                    );
                                  },
                                  child: TransactionTile(
                                    transaction: groups[day]![i],
                                    currencyCode: currency,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => TransactionDetailScreen(
                                          transactionId: groups[day]![i].id,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
