// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../menu/app_menu.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/motion.dart';
import '../../shared/widgets.dart';
import '../transactions/add_transaction_sheet.dart';
import '../transactions/transaction_detail_screen.dart';

void _noopMenu() {}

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
  const ActivityScreen({super.key, this.onOpenMenu = _noopMenu});

  final VoidCallback onOpenMenu;

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  String _query = '';
  _Filter _filter = _Filter.all;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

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
    // Only transactions + currency affect this screen; unrelated
    // settings changes must not rebuild the (potentially long) list.
    ref.watch(
      appDataProvider.select((d) => (d.transactions, d.settings.currencyCode)),
    );
    final data = ref.read(appDataProvider);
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
      appBar: AppHeaderBar(
        onOpenMenu: widget.onOpenMenu,
        tabLabel: context.strings.activity,
      ),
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
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value.trim()),
              decoration: InputDecoration(
                labelText: tr('Search transactions'),
                hintText: tr('Name, category or note'),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: tr('Clear search'),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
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
                ? Center(
                    child: EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: data.transactions.isEmpty
                          ? tr('No transactions yet')
                          : tr('Nothing matches'),
                      message: data.transactions.isEmpty
                          ? tr(
                              'Add your first income or expense and it will appear here.',
                            )
                          : tr('Try a different search or filter.'),
                      actionLabel: data.transactions.isEmpty
                          ? tr('Add transaction')
                          : tr('Clear search & filter'),
                      onAction: data.transactions.isEmpty
                          ? () => showAddTransactionSheet(context)
                          : () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                                _filter = _Filter.all;
                              });
                            },
                    ),
                  )
                : ListView.builder(
                    // Lazy: day groups below the fold are not built
                    // until scrolled to.
                    padding: const EdgeInsets.only(
                      bottom: AppSpacing.tabBottomClearance,
                    ),
                    itemCount: days.length,
                    itemBuilder: (context, index) {
                      final day = days[index];
                      return StaggeredFadeIn(
                        index: index,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.lg,
                                AppSpacing.lg,
                                AppSpacing.lg,
                                AppSpacing.sm,
                              ),
                              child: Text(
                                formatDayLabel(day, now),
                                // Primary text: this label sits on the app
                                // background, where the secondary token
                                // is only 3.97:1 in the light palette.
                                style: context.text.labelMedium?.copyWith(
                                  color: context.scheme.onSurface,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.lg,
                              ),
                              child: SectionCard(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppSpacing.xs,
                                ),
                                child: Column(
                                  children: [
                                    for (
                                      var i = 0;
                                      i < groups[day]!.length;
                                      i++
                                    ) ...[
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
                                          color: context.negativeColor
                                              .withValues(alpha: 0.12),
                                          child: Icon(
                                            Icons.delete_outline,
                                            color: context.negativeColor,
                                          ),
                                        ),
                                        onDismissed: (_) {
                                          final deleted = groups[day]![i];
                                          final controller = ref.read(
                                            appDataProvider.notifier,
                                          );
                                          controller.deleteTransaction(
                                            deleted.id,
                                          );
                                          showUndoSnackBar(
                                            context,
                                            message: tr('Transaction deleted'),
                                            onUndo: () => controller
                                                .addTransaction(deleted),
                                          );
                                        },
                                        child: TransactionTile(
                                          transaction: groups[day]![i],
                                          currencyCode: currency,
                                          onTap: () =>
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      TransactionDetailScreen(
                                                        transactionId:
                                                            groups[day]![i].id,
                                                      ),
                                                ),
                                              ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
