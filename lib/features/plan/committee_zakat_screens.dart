// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../zakat/metal_rates.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/skeleton.dart';
import '../../shared/widgets.dart';

/// Phase 13: Committee/BC tracker + Zakat calculator (Plan tab).
/// Committee instalments/pot are savings-like: linked transactions
/// use the Committee category, excluded from income/spending
/// reports (like udhar principal), balances still move.

class CommitteeSection extends ConsumerWidget {
  const CommitteeSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final currency = data.settings.currencyCode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: context.strings.committee,
          actionLabel: context.strings.add,
          actionSemanticLabel: tr('Add committee'),
          onAction: () => showCommitteeSheet(context, ref),
        ),
        if (data.committees.isEmpty)
          SectionCard(
            child: EmptyState(
              compact: true,
              icon: Icons.groups_outlined,
              title: tr('No committee yet'),
              message: tr(
                'Committee ki qistein, pot aur apni bari yahan track karein. AI chat mein "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai" likhne se bhi ban jati hai.',
              ),
            ),
          )
        else
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                for (var i = 0; i < data.committees.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: 1,
                      indent: AppSpacing.lg,
                      endIndent: AppSpacing.lg,
                    ),
                  _CommitteeRow(
                    committee: data.committees[i],
                    data: data,
                    currency: currency,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _CommitteeRow extends StatelessWidget {
  const _CommitteeRow({
    required this.committee,
    required this.data,
    required this.currency,
  });
  final Committee committee;
  final AppData data;
  final String currency;

  @override
  Widget build(BuildContext context) {
    final paid = Calc.committeePaidCount(data, committee.id);
    final next = Calc.committeeNextMonth(data, committee);
    final now = DateTime.now();
    final nextDue = next == null ? null : committee.dueDateForMonth(next);
    final overdue =
        nextDue != null &&
        DateTime(
          nextDue.year,
          nextDue.month,
          nextDue.day,
        ).isBefore(DateTime(now.year, now.month, now.day));
    final turnIn = committee.turnDate
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    return ListTile(
      title: Text(committee.name),
      subtitle: Text(
        trTemplate(
          '{members} members · {instalment}/month · pot {pot}\n{paid}/{members} instalments paid · {next} · {turn}',
          {
            'members': '${committee.members}',
            'instalment': Money.format(committee.installmentMinor, currency),
            'pot': Money.format(committee.potMinor, currency),
            'paid': '$paid',
            'next': next == null
                ? tr('all instalments complete')
                : trTemplate(
                    overdue
                        ? 'next instalment {date} (overdue)'
                        : 'next instalment {date}',
                    {'date': formatDate(nextDue!)},
                  ),
            'turn': Calc.committeePotReceived(data, committee.id)
                ? tr('pot received')
                : turnIn < 0
                ? trTemplate('turn month {month} has passed', {
                    'month': '${committee.myTurn}',
                  })
                : trTemplate('turn in month {month}, {days} days left', {
                    'month': '${committee.myTurn}',
                    'days': '$turnIn',
                  }),
          },
        ),
        style: overdue ? TextStyle(color: context.negativeColor) : null,
      ),
      isThreeLine: true,
      trailing: const ForwardChevron(),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CommitteeDetailScreen(committeeId: committee.id),
        ),
      ),
    );
  }
}

class CommitteeDetailScreen extends ConsumerWidget {
  const CommitteeDetailScreen({super.key, required this.committeeId});
  final String committeeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final committee = data.committees
        .where((c) => c.id == committeeId)
        .firstOrNull;
    if (committee == null) {
      return Scaffold(
        appBar: AppBar(title: Text(context.strings.committee)),
        body: Center(child: Text(tr('This committee was removed.'))),
      );
    }
    final currency = data.settings.currencyCode;
    final controller = ref.read(appDataProvider.notifier);
    final paidMinor = Calc.committeePaidMinor(data, committeeId);
    final remaining = committee.potMinor - paidMinor;
    final now = DateTime.now();
    final payments = {
      for (final p in Calc.committeePaymentsFor(data, committeeId))
        if (p.kind == CommitteePaymentKind.instalment) p.monthIndex: p,
    };
    final potReceived = Calc.committeePotReceived(data, committeeId);

    return Scaffold(
      appBar: AppBar(
        title: Text(committee.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: tr('Edit committee'),
            onPressed: () =>
                showCommitteeSheet(context, ref, existing: committee),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value != 'delete') return;
              final confirm = await showConfirmDialog(
                context,
                title: trTemplate('Delete {name}?', {'name': committee.name}),
                message: tr(
                  'Committee, qistein aur linked transactions delete ho jayengi. 30 din tak Trash se wapas aa sakti hai.',
                ),
                confirmLabel: tr('Delete'),
                destructive: true,
              );
              if (!confirm || !context.mounted) return;
              controller.deleteCommittee(committeeId);
              showUndoSnackBar(
                context,
                message: trTemplate('{name} deleted', {'name': committee.name}),
                onUndo: () {
                  final trash = ref
                      .read(appDataProvider)
                      .trash
                      .where((e) => e.kind == 'committee')
                      .firstOrNull;
                  if (trash != null) controller.restoreTrash(trash.id);
                },
              );
              Navigator.of(context).pop();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'delete',
                child: Text(tr('Delete committee')),
              ),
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
                DetailRow(
                  label: tr('Pot (kul raqam)'),
                  value: Money.format(committee.potMinor, currency),
                  emphasize: true,
                ),
                DetailRow(
                  label: tr('Har mahine qist'),
                  value: Money.format(committee.installmentMinor, currency),
                ),
                DetailRow(
                  label: tr('Banday / muddat'),
                  value: trTemplate('{members} members · {months} months', {
                    'members': '${committee.members}',
                    'months': '${committee.durationMonths}',
                  }),
                ),
                DetailRow(
                  label: tr('Meri bari'),
                  value: trTemplate('Month {month} · {date}', {
                    'month': '${committee.myTurn}',
                    'date': formatDate(committee.turnDate),
                  }),
                ),
                DetailRow(
                  label: tr('Ab tak diya'),
                  value: Money.format(paidMinor, currency),
                ),
                DetailRow(
                  label: tr('Baqi dena hai'),
                  value: Money.format(remaining < 0 ? 0 : remaining, currency),
                ),
                if (committee.organizer.isNotEmpty)
                  DetailRow(label: tr('Organizer'), value: committee.organizer),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  tr(
                    'Qist aur pot savings ki tarah hain — income/kharcha reports mein nahi aate, sirf account balance badalta hai.',
                  ),
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                if (!potReceived)
                  FilledButton.icon(
                    onPressed: () {
                      controller.markCommitteePayment(
                        committeeId,
                        monthIndex: committee.myTurn,
                        kind: CommitteePaymentKind.pot,
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            trTemplate('Pot of {amount} received, noted 🎉', {
                              'amount': Money.format(
                                committee.potMinor,
                                currency,
                              ),
                            }),
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.celebration_outlined),
                    label: Text(
                      trTemplate('Pot received ({amount})', {
                        'amount': Money.format(committee.potMinor, currency),
                      }),
                    ),
                  )
                else
                  Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: context.positiveColor,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(tr('Pot mil chuka hai')),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          SectionHeader(title: context.strings.monthlySchedule),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                for (var m = 1; m <= committee.members; m++) ...[
                  if (m > 1)
                    const Divider(
                      height: 1,
                      indent: AppSpacing.lg,
                      endIndent: AppSpacing.lg,
                    ),
                  Builder(
                    builder: (context) {
                      final due = committee.dueDateForMonth(m);
                      final payment = payments[m];
                      final overdue =
                          payment == null &&
                          DateTime(
                            due.year,
                            due.month,
                            due.day,
                          ).isBefore(DateTime(now.year, now.month, now.day));
                      return ListTile(
                        leading: Icon(
                          payment != null
                              ? Icons.check_circle
                              : Icons.radio_button_unchecked,
                          color: payment != null
                              ? context.positiveColor
                              : overdue
                              ? context.negativeColor
                              : context.secondaryText,
                        ),
                        title: Text(
                          m == committee.myTurn
                              ? trTemplate('Month {month} · my turn 🎉', {
                                  'month': '$m',
                                })
                              : trTemplate('Month {month}', {'month': '$m'}),
                        ),
                        subtitle: Text(
                          payment != null
                              ? trTemplate('Instalment paid {date}', {
                                  'date': formatDate(payment.paidAt),
                                })
                              : trTemplate(
                                  overdue
                                      ? 'Due {date} · overdue'
                                      : 'Due {date}',
                                  {'date': formatDate(due)},
                                ),
                          style: overdue
                              ? TextStyle(
                                  color: context.negativeColor,
                                  fontWeight: FontWeight.w600,
                                )
                              : null,
                        ),
                        trailing: payment == null
                            ? TextButton(
                                onPressed: () =>
                                    controller.markCommitteePayment(
                                      committeeId,
                                      monthIndex: m,
                                      kind: CommitteePaymentKind.instalment,
                                    ),
                                child: Text(tr('Qist de di')),
                              )
                            : IconButton(
                                icon: const Icon(Icons.undo_outlined),
                                tooltip: tr('Undo qist'),
                                onPressed: () => controller
                                    .deleteCommitteePayment(payment.id),
                              ),
                      );
                    },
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

void showCommitteeSheet(
  BuildContext context,
  WidgetRef ref, {
  Committee? existing,
}) {
  final nameC = TextEditingController(text: existing?.name ?? '');
  final membersC = TextEditingController(
    text: existing?.members.toString() ?? '',
  );
  final installmentC = TextEditingController(
    text: existing == null
        ? ''
        : (existing.installmentMinor / 100).toStringAsFixed(0),
  );
  final turnC = TextEditingController(text: existing?.myTurn.toString() ?? '');
  final organizerC = TextEditingController(text: existing?.organizer ?? '');
  var startDate =
      existing?.startDate ??
      DateTime(DateTime.now().year, DateTime.now().month);
  var paymentDay = existing?.paymentDay ?? DateTime.now().day;
  bool isDirty() =>
      nameC.text != (existing?.name ?? '') ||
      membersC.text != (existing?.members.toString() ?? '') ||
      installmentC.text.isNotEmpty && existing == null ||
      organizerC.text != (existing?.organizer ?? '');
  void saveEntry(BuildContext context) {
    final members = int.tryParse(membersC.text.trim());
    final installment = Money.parseToMinor(installmentC.text);
    final turn = int.tryParse(turnC.text.trim()) ?? 1;
    if (members == null ||
        members < 2 ||
        installment == null ||
        installment <= 0) {
      return;
    }
    ref
        .read(appDataProvider.notifier)
        .upsertCommittee(
          Committee(
            id: existing?.id ?? newId(),
            name: nameC.text.trim().isEmpty ? 'Committee' : nameC.text.trim(),
            members: members,
            installmentMinor: installment,
            startDate: startDate,
            paymentDay: paymentDay,
            myTurn: turn.clamp(1, members),
            organizer: organizerC.text.trim(),
          ),
        );
    Navigator.of(context).pop();
  }

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (context) => FormSheetGuard(
      isDirty: isDirty,
      onSave: saveEntry,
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
                  title: existing == null ? 'Add committee' : 'Edit committee',
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: nameC,
                  decoration: InputDecoration(labelText: tr('Committee name')),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: membersC,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr('Total banday (members)'),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: TextField(
                        controller: turnC,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: tr('Meri bari (month number)'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: installmentC,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: tr('Monthly qist'),
                    prefixText: tr('PKR '),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: organizerC,
                  decoration: InputDecoration(
                    labelText: tr('Organizer name (optional)'),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(tr('Start month')),
                  trailing: Text(formatDate(startDate)),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: startDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now().add(const Duration(days: 3650)),
                    );
                    if (picked != null) {
                      setSheetState(
                        () => startDate = DateTime(picked.year, picked.month),
                      );
                    }
                  },
                ),
                Row(
                  children: [
                    Expanded(child: Text(tr('Payment day of month'))),
                    DropdownButton<int>(
                      value: paymentDay.clamp(1, 28),
                      items: [
                        for (var d = 1; d <= 28; d++)
                          DropdownMenuItem(value: d, child: Text('$d')),
                      ],
                      onChanged: (v) =>
                          setSheetState(() => paymentDay = v ?? 1),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  tr(
                    'Muddat bandon ke barabar mahine hogi; pot = banday × qist.',
                  ),
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () => saveEntry(context),
                  child: Text(tr('Save')),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

// ---- Zakat -----------------------------------------------------------

class ZakatSection extends ConsumerWidget {
  const ZakatSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final currency = data.settings.currencyCode;
    final latest = data.zakatRecords.isEmpty ? null : data.zakatRecords.first;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: context.strings.zakatCalculator,
          actionLabel: context.strings.open,
          actionSemanticLabel: tr('Open zakat calculator'),
          onAction: () =>
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const ZakatScreen())),
        ),
        SectionCard(
          child: latest == null
              ? EmptyState(
                  compact: true,
                  icon: Icons.volunteer_activism_outlined,
                  title: tr('Zakat ka hisaab karein'),
                  message: tr(
                    'Nisab (sona 87.48g / chandi 612.36g) par 2.5%. Cash aur khata se prefill ho jayega; aaj ka sona/chandi rate app khud le aata hai.',
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DetailRow(
                      label: tr('Zakatable maal (aakhri hisaab)'),
                      value: Money.format(latest.netMinor, currency),
                    ),
                    DetailRow(
                      label: trTemplate('Nisab ({basis})', {
                        'basis': tr(latest.basis),
                      }),
                      value: Money.format(latest.nisabMinor, currency),
                    ),
                    DetailRow(
                      label: tr('Zakat banti hai'),
                      value: latest.zakatMinor > 0
                          ? Money.format(latest.zakatMinor, currency)
                          : tr('Below nisab — no zakat'),
                      emphasize: true,
                    ),
                    if (latest.anniversary != null)
                      DetailRow(
                        label: tr('Zakat anniversary'),
                        value: formatDate(latest.anniversary!),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class ZakatScreen extends ConsumerStatefulWidget {
  const ZakatScreen({super.key});
  @override
  ConsumerState<ZakatScreen> createState() => _ZakatScreenState();
}

class _ZakatScreenState extends ConsumerState<ZakatScreen> {
  final _cash = TextEditingController();
  final _bank = TextEditingController();
  final _goldGrams = TextEditingController();
  final _goldRate = TextEditingController();
  final _silverGrams = TextEditingController();
  final _silverRate = TextEditingController();
  final _inventory = TextEditingController();
  final _receivables = TextEditingController();
  final _investments = TextEditingController();
  final _debts = TextEditingController();
  String _basis = 'silver';
  DateTime? _anniversary;
  bool _prefilled = false;
  String? _rateLabel;
  bool _fetchingRate = false;

  @override
  void dispose() {
    for (final c in [
      _cash,
      _bank,
      _goldGrams,
      _goldRate,
      _silverGrams,
      _silverRate,
      _inventory,
      _receivables,
      _investments,
      _debts,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  int _minor(TextEditingController c) => Money.parseToMinor(c.text) ?? 0;
  double _grams(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;

  ZakatResult _result() => Calc.zakat(
    cashMinor: _minor(_cash),
    bankMinor: _minor(_bank),
    goldGrams: _grams(_goldGrams),
    goldRateMinorPerGram: _minor(_goldRate),
    silverGrams: _grams(_silverGrams),
    silverRateMinorPerGram: _minor(_silverRate),
    inventoryMinor: _minor(_inventory),
    receivablesMinor: _minor(_receivables),
    investmentsMinor: _minor(_investments),
    debtsMinor: _minor(_debts),
    basis: _basis,
  );

  void _prefill(AppData data) {
    if (_prefilled) {
      return;
    }
    _prefilled = true;
    final latest = data.zakatRecords.isEmpty ? null : data.zakatRecords.first;
    String major(int minor) => (minor / 100).toStringAsFixed(0);
    // Phase 15 cash-only: cash prefill is the Cash hisaab balance.
    // Bank/wallet zakatable money is typed manually below (it is
    // an asset the user declares, not an app account).
    var cash = 0;
    for (final account in data.accounts) {
      cash += Calc.accountBalance(data, account);
    }
    final bank = latest?.bankMinor ?? 0;
    final (dene, lene) = Calc.khataTotals(data);
    _cash.text = major(cash < 0 ? 0 : cash);
    _bank.text = major(bank < 0 ? 0 : bank);
    _receivables.text = major(lene);
    _debts.text = major(dene);
    if (latest != null) {
      _goldGrams.text = latest.goldGrams == 0 ? '' : '${latest.goldGrams}';
      _goldRate.text = latest.goldRateMinorPerGram == 0
          ? ''
          : major(latest.goldRateMinorPerGram);
      _silverGrams.text = latest.silverGrams == 0
          ? ''
          : '${latest.silverGrams}';
      _silverRate.text = latest.silverRateMinorPerGram == 0
          ? ''
          : major(latest.silverRateMinorPerGram);
      _inventory.text = major(latest.inventoryMinor);
      _investments.text = major(latest.investmentsMinor);
      _basis = latest.basis;
      _anniversary = latest.anniversary;
    }
  }

  /// Phase 15: fetch today's rate ourselves; user only overrides
  /// if they have the local sarafa rate.
  Future<void> _fetchRates({bool silent = false}) async {
    if (_fetchingRate) return;
    setState(() => _fetchingRate = true);
    final rates = await MetalRateService().todayRates();
    if (!mounted) return;
    setState(() {
      _fetchingRate = false;
      if (rates != null) {
        _goldRate.text = rates.gold24PerGramPkr.toStringAsFixed(0);
        _silverRate.text = rates.silverPerGramPkr.toStringAsFixed(0);
        _rateLabel = trTemplate(
          "Fetched today's rate ✨ {date} · {source}. Gold 24K {gold}/tola, silver {silver}/tola. If the sarafa rate differs, change it yourself.",
          {
            'date': rateDateLabel(rates.fetchedAt),
            'source': rates.source,
            'gold': rates.gold24PerTolaPkr.toStringAsFixed(0),
            'silver': rates.silverPerTolaPkr.toStringAsFixed(0),
          },
        );
      } else if (!silent) {
        _rateLabel = tr(
          'Could not fetch the rate (check your internet). The app never invents a rate — enter the sarafa rate yourself.',
        );
      }
    });
  }

  Widget _field(TextEditingController c, String label, {bool decimal = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.md),
        child: TextField(
          controller: c,
          keyboardType: TextInputType.numberWithOptions(decimal: decimal),
          decoration: InputDecoration(labelText: label),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appDataProvider);
    final wasPrefilled = _prefilled;
    _prefill(data);
    if (!wasPrefilled) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _fetchRates(silent: true),
      );
    }
    final currency = data.settings.currencyCode;
    final result = _result();
    final rateMissing = result.nisabMinor == 0;
    return Scaffold(
      appBar: AppBar(title: Text(context.strings.zakatCalculator)),
      body: FirstSyncSkeletonGate(
        isEmpty: (d) => d.zakatRecords.isEmpty && d.transactions.isEmpty,
        child: ListView(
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
                  Text(tr('Zakatable maal'), style: context.text.titleMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    tr(
                      'Cash hisaab aur lene/dene khata se prefill hain — badal sakte hain. Aaj ka sona/chandi rate app khud le aata hai (international rate PKR mein, source + date neeche); Pakistan sarafa rate thora zyada ho sakta hai, wo ho to khud likh dein. AI chat mein "zakat kitni banti hai" likhne se AI khud rate le kar hisaab kar dega.',
                    ),
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    key: const ValueKey('zakat_fetch_rate'),
                    onPressed: _fetchingRate ? null : () => _fetchRates(),
                    icon: _fetchingRate
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_outlined),
                    label: Text(
                      _fetchingRate
                          ? tr('Fetching rate…')
                          : tr("Fetch today's rate"),
                    ),
                  ),
                  if (_rateLabel != null) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(_rateLabel!, style: context.text.bodySmall),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  _field(
                    _cash,
                    trTemplate('Cash (at home) {currency}', {
                      'currency': currency,
                    }),
                  ),
                  _field(
                    _bank,
                    trTemplate(
                      'Money in bank/wallet (enter yourself) {currency}',
                      {'currency': currency},
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(child: _field(_goldGrams, tr('Gold (grams)'))),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _field(
                          _goldRate,
                          trTemplate('Gold rate / gram {currency}', {
                            'currency': currency,
                          }),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _field(_silverGrams, tr('Silver (grams)')),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _field(
                          _silverRate,
                          trTemplate('Silver rate / gram {currency}', {
                            'currency': currency,
                          }),
                        ),
                      ),
                    ],
                  ),
                  _field(
                    _inventory,
                    trTemplate('Business inventory / stock {currency}', {
                      'currency': currency,
                    }),
                  ),
                  _field(
                    _receivables,
                    trTemplate('To receive (loans expected back) {currency}', {
                      'currency': currency,
                    }),
                  ),
                  _field(
                    _investments,
                    trTemplate('Investments {currency}', {
                      'currency': currency,
                    }),
                  ),
                  _field(
                    _debts,
                    trTemplate('Debt / to pay (subtracted) {currency}', {
                      'currency': currency,
                    }),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'silver',
                        label: Text(tr('Nisab: Chandi 612.36g')),
                      ),
                      ButtonSegment(
                        value: 'gold',
                        label: Text(tr('Nisab: Sona 87.48g')),
                      ),
                    ],
                    selected: {_basis},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => setState(() => _basis = s.first),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_outlined),
                    title: Text(tr('Zakat anniversary (reminder)')),
                    trailing: Text(
                      _anniversary == null
                          ? tr('Set')
                          : formatDate(_anniversary!),
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _anniversary ?? DateTime.now(),
                        firstDate: DateTime(2000),
                        lastDate: DateTime.now().add(
                          const Duration(days: 3650),
                        ),
                      );
                      if (picked != null) setState(() => _anniversary = picked);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DetailRow(
                    label: tr('Kul zakatable maal'),
                    value: Money.format(result.grossMinor, currency),
                  ),
                  DetailRow(
                    label: tr('Qarz minus kar ke (net)'),
                    value: Money.format(result.netMinor, currency),
                  ),
                  DetailRow(
                    label: tr(
                      _basis == 'gold'
                          ? 'Nisab (gold 87.48g)'
                          : 'Nisab (silver 612.36g)',
                    ),
                    value: rateMissing
                        ? tr('Enter rate')
                        : Money.format(result.nisabMinor, currency),
                  ),
                  const Divider(height: AppSpacing.xl),
                  if (rateMissing)
                    Text(
                      tr(
                        _basis == 'gold'
                            ? 'Enter the gold rate per gram for nisab, then the calculation will run.'
                            : 'Enter the silver rate per gram for nisab, then the calculation will run.',
                      ),
                      style: context.text.bodyMedium,
                    )
                  else if (result.eligible)
                    DetailRow(
                      label: tr('Zakat banti hai (2.5%)'),
                      value: Money.format(result.zakatMinor, currency),
                      emphasize: true,
                    )
                  else
                    Text(
                      tr(
                        'Net maal nisab se kam hai — is hisaab par zakat nahi banti.',
                      ),
                      style: context.text.bodyMedium,
                    ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    tr(
                      'Zakat becomes obligatory when wealth stays at or above nisab for a full lunar year (haul). Home, car and personal-use items are not included. Schools differ on gold/silver jewellery (Hanafi: zakat applies). This is only a calculator, not a fatwa — please confirm with a scholar.',
                    ),
                    style: context.text.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: () {
                      ref
                          .read(appDataProvider.notifier)
                          .upsertZakatRecord(
                            ZakatRecord(
                              id: newId(),
                              createdAt: DateTime.now(),
                              cashMinor: _minor(_cash),
                              bankMinor: _minor(_bank),
                              goldGrams: _grams(_goldGrams),
                              goldRateMinorPerGram: _minor(_goldRate),
                              silverGrams: _grams(_silverGrams),
                              silverRateMinorPerGram: _minor(_silverRate),
                              inventoryMinor: _minor(_inventory),
                              receivablesMinor: _minor(_receivables),
                              investmentsMinor: _minor(_investments),
                              debtsMinor: _minor(_debts),
                              basis: _basis,
                              netMinor: result.netMinor,
                              nisabMinor: result.nisabMinor,
                              zakatMinor: result.zakatMinor,
                              anniversary: _anniversary,
                            ),
                          );
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(tr('Zakat hisaab save kar liya ✅')),
                        ),
                      );
                    },
                    child: Text(tr('Save calculation')),
                  ),
                ],
              ),
            ),
            if (data.zakatRecords.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              SectionHeader(title: context.strings.savedCalculations),
              SectionCard(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Column(
                  children: [
                    for (var i = 0; i < data.zakatRecords.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          indent: AppSpacing.lg,
                          endIndent: AppSpacing.lg,
                        ),
                      ListTile(
                        title: Text(formatDate(data.zakatRecords[i].createdAt)),
                        subtitle: Text(
                          trTemplate('Net {net} · nisab {nisab} ({basis})', {
                            'net': Money.format(
                              data.zakatRecords[i].netMinor,
                              currency,
                            ),
                            'nisab': Money.format(
                              data.zakatRecords[i].nisabMinor,
                              currency,
                            ),
                            'basis': tr(data.zakatRecords[i].basis),
                          }),
                        ),
                        trailing: Text(
                          data.zakatRecords[i].zakatMinor > 0
                              ? Money.format(
                                  data.zakatRecords[i].zakatMinor,
                                  currency,
                                )
                              : tr('Below nisab'),
                          style: context.text.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
