// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/widgets.dart';
import '../notifications/reminder_plan.dart';

/// Udhar Khata (Phase 9): per-person borrow/lend/repay hisaab.
/// Lives as a Plan-tab section (the 5 bottom-nav destinations are
/// fixed) with a person detail screen. Positive balance = dene
/// hain (I owe them, shown in the negative tone), negative = lene
/// hain (they owe me, positive tone), zero = settled.

String khataBalanceLabel(int balanceMinor, String currency) {
  if (balanceMinor > 0) {
    return trTemplate('{amount} to pay', {
      'amount': Money.format(balanceMinor, currency),
    });
  }
  if (balanceMinor < 0) {
    return trTemplate('{amount} to receive', {
      'amount': Money.format(-balanceMinor, currency),
    });
  }
  return tr('Settled');
}

Color khataBalanceColor(BuildContext context, int balanceMinor) {
  if (balanceMinor > 0) return context.negativeColor;
  if (balanceMinor < 0) return context.positiveColor;
  return context.secondaryText;
}

/// How urgent a khata due date is (Phase 12). Settled balances have
/// no urgency at all — callers pass the person's balance and hide
/// the due label entirely when it is zero.
enum KhataDueUrgency { overdue, today, tomorrow, upcoming }

KhataDueUrgency khataDueUrgency(DateTime dueAt, DateTime now) {
  final due = DateTime(dueAt.year, dueAt.month, dueAt.day);
  final today = DateTime(now.year, now.month, now.day);
  if (due.isBefore(today)) return KhataDueUrgency.overdue;
  if (due == today) return KhataDueUrgency.today;
  if (due == today.add(const Duration(days: 1))) {
    return KhataDueUrgency.tomorrow;
  }
  return KhataDueUrgency.upcoming;
}

Color khataDueColor(BuildContext context, KhataDueUrgency urgency) =>
    switch (urgency) {
      KhataDueUrgency.overdue => context.negativeColor,
      KhataDueUrgency.today || KhataDueUrgency.tomorrow => context.warningColor,
      KhataDueUrgency.upcoming => context.secondaryText,
    };

/// "30 Dec ko dene hain" / "Aaj lene hain" / "Overdue — 28 Dec ko
/// dene thay". Direction comes from the balance sign (positive =
/// dene hain). Returns null when settled: no due urgency to show.
String? khataDueLabel({
  required DateTime? dueAt,
  required int balanceMinor,
  required DateTime now,
}) {
  if (dueAt == null || balanceMinor == 0) return null;
  final dene = balanceMinor > 0;
  final date = formatDate(dueAt).replaceAll(RegExp(r' \d{4}$'), '');
  return switch (khataDueUrgency(dueAt, now)) {
    KhataDueUrgency.overdue => trTemplate(
      dene
          ? 'Overdue — was due to pay on {date}'
          : 'Overdue — was due to receive on {date}',
      {'date': date},
    ),
    KhataDueUrgency.today => tr(dene ? 'To pay today' : 'To receive today'),
    KhataDueUrgency.tomorrow => tr(
      dene ? 'To pay tomorrow' : 'To receive tomorrow',
    ),
    KhataDueUrgency.upcoming => trTemplate(
      dene ? 'To pay on {date}' : 'To receive on {date}',
      {'date': date},
    ),
  };
}

class KhataSection extends ConsumerWidget {
  const KhataSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final currency = data.settings.currencyCode;
    final (dene, lene) = Calc.khataTotals(data);
    final people = [...data.khataPeople]
      ..sort((a, b) {
        final ba = Calc.khataBalance(data, a.id).abs();
        final bb = Calc.khataBalance(data, b.id).abs();
        return bb.compareTo(ba);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: context.strings.udharKhata,
          actionLabel: context.strings.add,
          actionSemanticLabel: tr('Add udhar entry'),
          onAction: () => showKhataEntrySheet(context, ref),
        ),
        if (people.isEmpty)
          SectionCard(
            child: EmptyState(
              compact: true,
              icon: Icons.menu_book_outlined,
              title: tr('No udhar yet'),
              message: tr(
                'Kisi se paise liye ya kisi ko diye — yahan hisaab rakhein. AI chat mein "Ahmed se 5000 udhar liye" likhne se bhi entry ban jati hai.',
              ),
            ),
          )
        else
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _KhataTotal(
                          label: tr('Total dene hain'),
                          amountMinor: dene,
                          currency: currency,
                          color: context.negativeColor,
                        ),
                      ),
                      Expanded(
                        child: _KhataTotal(
                          label: tr('Total lene hain'),
                          amountMinor: lene,
                          currency: currency,
                          color: context.positiveColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                if (data.khataCommitments.any((c) => c.isPending)) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.xs,
                    ),
                    child: Text(
                      trTemplate('Upcoming: {items}', {
                        'items':
                            (data.khataCommitments
                                    .where((c) => c.isPending)
                                    .toList()
                                  ..sort((a, b) => a.dueAt.compareTo(b.dueAt)))
                                .take(3)
                                .map((c) {
                                  final name =
                                      data.khataPeople
                                          .where((p) => p.id == c.personId)
                                          .firstOrNull
                                          ?.name ??
                                      '';
                                  return trTemplate(
                                    c.direction == CommitmentDirection.pay
                                        ? 'Pay {name} {amount} on {date}'
                                        : 'Receive {amount} from {name} on {date}',
                                    {
                                      'name': name,
                                      'amount': Money.format(
                                        c.amountMinor,
                                        currency,
                                      ),
                                      'date': formatDate(c.dueAt),
                                    },
                                  );
                                })
                                .join(' · '),
                      }),
                      style: context.text.bodySmall,
                    ),
                  ),
                  const Divider(height: 1),
                ],
                for (var i = 0; i < people.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      indent: 68,
                      endIndent: AppSpacing.lg,
                    ),
                  _PersonRow(person: people[i], data: data),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _KhataTotal extends StatelessWidget {
  const _KhataTotal({
    required this.label,
    required this.amountMinor,
    required this.currency,
    required this.color,
  });

  final String label;
  final int amountMinor;
  final String currency;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.bodySmall),
        const SizedBox(height: 2),
        Text(
          Money.format(amountMinor, currency),
          style: context.text.titleMedium?.copyWith(
            color: amountMinor == 0 ? context.secondaryText : color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.person, required this.data});

  final KhataPerson person;
  final AppData data;

  @override
  Widget build(BuildContext context) {
    final currency = data.settings.currencyCode;
    final balance = Calc.khataBalance(data, person.id);
    final entries = Calc.khataEntriesFor(data, person.id);
    final last = entries.isEmpty ? null : entries.first;
    // Phase 12: due-date label + urgency color. Settled balances
    // (khataDueLabel null) show no due urgency.
    final dueAt = khataDueFor(data, person.id);
    final now = DateTime.now();
    final dueLabel = khataDueLabel(
      dueAt: dueAt,
      balanceMinor: balance,
      now: now,
    );
    return ListTile(
      leading: CircleAvatar(
        radius: 19,
        backgroundColor: context.scheme.surfaceContainerHighest,
        child: Text(
          person.name.isEmpty ? '?' : person.name[0].toUpperCase(),
          style: context.text.titleSmall,
        ),
      ),
      title: Text(person.name),
      subtitle: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: last == null
                  ? tr('No entries yet')
                  : trTemplate('Last: {date} · {time}', {
                      'date': formatDate(last.dateTime),
                      'time': _timeLabel(last.dateTime),
                    }),
            ),
            if (dueLabel != null && dueAt != null)
              TextSpan(
                text: ' · $dueLabel',
                style: TextStyle(
                  color: khataDueColor(context, khataDueUrgency(dueAt, now)),
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
      trailing: Text(
        khataBalanceLabel(balance, currency),
        style: context.text.bodyMedium?.copyWith(
          color: khataBalanceColor(context, balance),
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => KhataPersonScreen(personId: person.id),
        ),
      ),
    );
  }
}

String _timeLabel(DateTime time) {
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final minute = time.minute.toString().padLeft(2, '0');
  final suffix = time.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

class KhataPersonScreen extends ConsumerWidget {
  const KhataPersonScreen({super.key, required this.personId});

  final String personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final person = data.khataPeople.where((p) => p.id == personId).firstOrNull;
    if (person == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.strings.udharKhata)),
        body: Center(child: Text(tr('This person was removed.'))),
      );
    }
    final currency = data.settings.currencyCode;
    final balance = Calc.khataBalance(data, personId);
    final entries = Calc.khataEntriesFor(data, personId);
    final accountName = {for (final a in data.accounts) a.id: a.name};
    // Phase 12: current due date (earliest in the owed direction).
    // Null when settled — urgency disappears with the balance.
    final dueAt = khataDueFor(data, personId);
    final now = DateTime.now();
    final dueLabel = khataDueLabel(
      dueAt: dueAt,
      balanceMinor: balance,
      now: now,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(person.name),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value != 'delete') return;
              final controller = ref.read(appDataProvider.notifier);
              final deletedEntries = Calc.khataEntriesFor(data, personId);
              final confirm = await showConfirmDialog(
                context,
                title: trTemplate('Delete {name}?', {'name': person.name}),
                message: tr(
                  'Saari khata entries aur unki linked transactions delete ho jayengi. Undo se wapas aa sakti hain.',
                ),
                confirmLabel: tr('Delete'),
                destructive: true,
              );
              if (!confirm || !context.mounted) return;
              final deletedTxs = data.transactions
                  .where(
                    (t) => deletedEntries.any((e) => e.transactionId == t.id),
                  )
                  .toList();
              controller.deleteKhataPerson(personId);
              showUndoSnackBar(
                context,
                message: trTemplate('{name} deleted from Udhar Khata', {
                  'name': person.name,
                }),
                onUndo: () {
                  controller.upsertKhataPerson(person);
                  for (final entry in deletedEntries) {
                    controller.restoreKhataEntry(
                      entry,
                      deletedTxs
                          .where((t) => t.id == entry.transactionId)
                          .firstOrNull,
                    );
                  }
                },
              );
              Navigator.of(context).pop();
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'delete', child: Text(tr('Delete person'))),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  balance == 0
                      ? tr('Settled up')
                      : balance > 0
                      ? trTemplate('You have to pay {name}', {
                          'name': person.name,
                        })
                      : trTemplate('You have to receive from {name}', {
                          'name': person.name,
                        }),
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  Money.format(balance.abs(), currency),
                  style: context.text.headlineMedium?.copyWith(
                    color: khataBalanceColor(context, balance),
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (dueLabel != null && dueAt != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Icon(
                        khataDueUrgency(dueAt, now) == KhataDueUrgency.overdue
                            ? Icons.warning_amber_outlined
                            : Icons.event_outlined,
                        size: 18,
                        color: khataDueColor(
                          context,
                          khataDueUrgency(dueAt, now),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          '$dueLabel (${formatDate(dueAt)})',
                          style: context.text.bodyMedium?.copyWith(
                            color: khataDueColor(
                              context,
                              khataDueUrgency(dueAt, now),
                            ),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                FilledButton.icon(
                  onPressed: () =>
                      showKhataEntrySheet(context, ref, person: person),
                  icon: const Icon(Icons.add),
                  label: Text(context.strings.addEntry),
                ),
              ],
            ),
          ),
          if (Calc.commitmentsFor(data, personId).isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(title: context.strings.upcomingDeneLene),
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: [
                  for (final c in Calc.commitmentsFor(data, personId))
                    ListTile(
                      leading: Icon(
                        c.direction == CommitmentDirection.pay
                            ? Icons.schedule_send_outlined
                            : Icons.schedule_outlined,
                        color: khataDueColor(
                          context,
                          khataDueUrgency(c.dueAt, now),
                        ),
                      ),
                      title: Text(
                        trTemplate(
                          c.direction == CommitmentDirection.pay
                              ? 'Pay {amount} on {date}'
                              : 'Receive {amount} on {date}',
                          {
                            'amount': Money.format(c.amountMinor, currency),
                            'date': formatDate(c.dueAt),
                          },
                        ),
                      ),
                      subtitle: Text(
                        khataDueUrgency(c.dueAt, now) == KhataDueUrgency.overdue
                            ? tr('Overdue — not in the balance yet')
                            : tr('Not in the balance yet, reminder is set'),
                      ),
                      trailing: PopupMenuButton<String>(
                        onSelected: (value) {
                          final controller = ref.read(appDataProvider.notifier);
                          if (value == 'paid') {
                            controller.markCommitmentPaid(c.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  tr(
                                    'Ho gaya — khata entry ban gayi, balance update ho gaya ✅',
                                  ),
                                ),
                              ),
                            );
                          } else if (value == 'cancel') {
                            controller.upsertKhataCommitment(
                              c.copyWith(status: CommitmentStatus.cancelled),
                            );
                            showUndoSnackBar(
                              context,
                              message: tr('Upcoming entry cancel kar di'),
                              onUndo: () {
                                controller.upsertKhataCommitment(
                                  c.copyWith(status: CommitmentStatus.pending),
                                );
                              },
                            );
                          } else if (value == 'delete') {
                            controller.deleteKhataCommitment(c.id);
                            showUndoSnackBar(
                              context,
                              message: tr('Upcoming entry delete kar di'),
                              onUndo: () {
                                controller.upsertKhataCommitment(c);
                              },
                            );
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: 'paid',
                            child: Text(
                              c.direction == CommitmentDirection.pay
                                  ? tr('Mark paid')
                                  : tr('Mark received'),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'cancel',
                            child: Text(tr('Cancel commitment')),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text(tr('Delete')),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: context.strings.hisaabHistory),
          if (entries.isEmpty)
            SectionCard(
              child: EmptyState(
                compact: true,
                icon: Icons.receipt_long_outlined,
                title: tr('No entries yet'),
                message: tr('Add the first borrow, lend or repayment above.'),
              ),
            )
          else
            SectionCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: [
                  for (var i = 0; i < entries.length; i++) ...[
                    if (i > 0)
                      const Divider(
                        height: 1,
                        indent: AppSpacing.lg,
                        endIndent: AppSpacing.lg,
                      ),
                    _EntryRow(
                      entry: entries[i],
                      person: person,
                      currency: currency,
                      accountName: accountName[entries[i].accountId],
                      balanceMinor: balance,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _EntryRow extends ConsumerWidget {
  const _EntryRow({
    required this.entry,
    required this.person,
    required this.currency,
    required this.accountName,
    required this.balanceMinor,
  });

  final KhataEntry entry;
  final KhataPerson person;
  final String currency;
  final String? accountName;

  /// Person's current balance: a settled balance hides due urgency
  /// even on entries that still carry an old due date.
  final int balanceMinor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final moneyIn = entry.kind.moneyIn;
    final dueAt = entry.dueAt;
    final now = DateTime.now();
    final showDue = dueAt != null && balanceMinor != 0;
    return ListTile(
      title: Text(entry.kind.label),
      subtitle: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: [
                '${formatDate(entry.dateTime)} · ${_timeLabel(entry.dateTime)}',
                ?accountName,
                if (entry.note.isNotEmpty) entry.note,
              ].join(' · '),
            ),
            if (showDue)
              TextSpan(
                text: trTemplate(' · Due {date}', {'date': formatDate(dueAt)}),
                style: TextStyle(
                  color: khataDueColor(context, khataDueUrgency(dueAt, now)),
                  fontWeight: FontWeight.w600,
                ),
              ),
          ],
        ),
      ),
      trailing: Text(
        '${moneyIn ? '+' : '−'}${Money.format(entry.amountMinor, currency)}',
        style: context.text.bodyMedium?.copyWith(
          color: moneyIn ? context.positiveColor : context.negativeColor,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      onTap: () =>
          showKhataEntrySheet(context, ref, person: person, existing: entry),
    );
  }
}

/// Add/edit khata entry. Guarded sheet: accidental slide-down does
/// not wipe the form (same rule as budget/goal/bill forms).
void showKhataEntrySheet(
  BuildContext context,
  WidgetRef ref, {
  KhataPerson? person,
  KhataEntry? existing,
}) {
  final data = ref.read(appDataProvider);
  final currency = data.settings.currencyCode;
  final nameController = TextEditingController(text: person?.name ?? '');
  final amountController = TextEditingController(
    text: existing == null ? '' : Money.toInputText(existing.amountMinor),
  );
  final noteController = TextEditingController(text: existing?.note ?? '');
  var kind = existing?.kind ?? KhataKind.borrowed;
  var dateTime = existing?.dateTime ?? DateTime.now();
  // Phase 12: optional repayment due date ("30 Dec ko dene hain").
  DateTime? dueAt = existing?.dueAt;
  String? accountId =
      existing?.accountId ??
      (data.accounts.isEmpty ? null : data.accounts.first.id);
  final initialName = nameController.text;
  final initialAmount = amountController.text;
  final initialNote = noteController.text;
  final initialKind = kind;
  final initialDateTime = dateTime;
  final initialAccountId = accountId;
  final initialDueAt = dueAt;
  bool isDirty() =>
      nameController.text != initialName ||
      amountController.text != initialAmount ||
      noteController.text != initialNote ||
      kind != initialKind ||
      dateTime != initialDateTime ||
      accountId != initialAccountId ||
      dueAt != initialDueAt;

  void saveEntry(BuildContext sheetContext) {
    final name = nameController.text.trim();
    final amount = Money.parseToMinor(amountController.text);
    if (name.isEmpty || amount == null) {
      ScaffoldMessenger.of(sheetContext).showSnackBar(
        SnackBar(
          content: Text(
            tr('Person name and an amount greater than zero are needed.'),
          ),
        ),
      );
      return;
    }
    final controller = ref.read(appDataProvider.notifier);
    if (existing == null) {
      controller.addKhataEntry(
        personName: name,
        kind: kind,
        amountMinor: amount,
        dateTime: dateTime,
        note: noteController.text.trim(),
        accountId: accountId,
        dueAt: dueAt,
      );
    } else {
      controller.updateKhataEntry(
        existing.copyWith(
          kind: kind,
          amountMinor: amount,
          dateTime: dateTime,
          note: noteController.text.trim(),
          accountId: accountId,
          dueAt: dueAt,
          clearDueAt: dueAt == null,
        ),
      );
    }
    Navigator.of(sheetContext).pop();
  }

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (sheetContext) => FormSheetGuard(
      isDirty: isDirty,
      onSave: saveEntry,
      child: StatefulBuilder(
        builder: (sheetContext, setSheetState) => Padding(
          padding: EdgeInsets.only(bottom: sheetOuterBottomInset(sheetContext)),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              sheetBottomPadding(sheetContext),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SheetHeader(
                  title: existing == null
                      ? tr('Add ledger entry')
                      : tr('Edit entry'),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: nameController,
                  enabled: person == null && existing == null,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: tr('Person name'),
                    hintText: tr('e.g. Ahmed'),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                DropdownButtonFormField<KhataKind>(
                  initialValue: kind,
                  decoration: InputDecoration(labelText: tr('Type')),
                  items: KhataKind.values
                      .map(
                        (k) => DropdownMenuItem(value: k, child: Text(k.label)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setSheetState(() => kind = value ?? kind),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: tr('Amount'),
                    prefixText: '$currency ',
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(tr('Date and time')),
                  trailing: Text(
                    '${formatDate(dateTime)} · ${_timeLabel(dateTime)}',
                  ),
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: sheetContext,
                      initialDate: dateTime,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (pickedDate == null || !sheetContext.mounted) return;
                    final pickedTime = await showTimePicker(
                      context: sheetContext,
                      initialTime: TimeOfDay.fromDateTime(dateTime),
                    );
                    setSheetState(() {
                      dateTime = DateTime(
                        pickedDate.year,
                        pickedDate.month,
                        pickedDate.day,
                        pickedTime?.hour ?? dateTime.hour,
                        pickedTime?.minute ?? dateTime.minute,
                      );
                    });
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.event_outlined),
                  title: Text(tr('Wapsi ki date (due date, optional)')),
                  subtitle: Text(
                    dueAt == null
                        ? tr('Set a date for the reminder')
                        : formatDate(dueAt!),
                  ),
                  trailing: dueAt == null
                      ? const ForwardChevron()
                      : IconButton(
                          icon: const Icon(Icons.close),
                          tooltip: tr('Due date hatayein'),
                          onPressed: () => setSheetState(() => dueAt = null),
                        ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: sheetContext,
                      initialDate:
                          dueAt ?? DateTime.now().add(const Duration(days: 7)),
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(
                        const Duration(days: 365 * 5),
                      ),
                    );
                    if (picked == null || !sheetContext.mounted) return;
                    setSheetState(
                      () => dueAt = DateTime(
                        picked.year,
                        picked.month,
                        picked.day,
                      ),
                    );
                  },
                ),
                TextField(
                  controller: noteController,
                  decoration: InputDecoration(labelText: tr('Note (optional)')),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () => saveEntry(sheetContext),
                  child: Text(
                    existing == null ? tr('Add entry') : tr('Save entry'),
                  ),
                ),
                if (existing != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: () {
                      final controller = ref.read(appDataProvider.notifier);
                      final dataNow = ref.read(appDataProvider);
                      final linkedTx = dataNow.transactions
                          .where((t) => t.id == existing.transactionId)
                          .firstOrNull;
                      controller.deleteKhataEntry(existing.id);
                      Navigator.of(sheetContext).pop();
                      showUndoSnackBar(
                        context,
                        message: tr('Khata entry deleted'),
                        onUndo: () =>
                            controller.restoreKhataEntry(existing, linkedTx),
                      );
                    },
                    child: Text(tr('Delete entry')),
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
