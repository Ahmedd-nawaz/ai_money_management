import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/widgets.dart';
import '../insights/ai_assistant_service.dart';
import '../transactions/add_transaction_sheet.dart';
import 'gemini_service.dart';
import 'voice_input.dart';

/// "Quick add with AI" screen (Ahmed, 2026-12-27): speak or type
/// e.g. "aaj mene 2000 ka khana kha liye doston ne treat mang li
/// thi", review the parsed preview, edit anything, then confirm.
/// Nothing is ever saved silently.
class QuickAddAiScreen extends ConsumerStatefulWidget {
  const QuickAddAiScreen({super.key});

  @override
  ConsumerState<QuickAddAiScreen> createState() => _QuickAddAiScreenState();
}

class _Draft {
  _Draft.fromParsed(AiParsedTransaction parsed, List<Account> accounts)
    : type = parsed.type,
      amountController = TextEditingController(
        text: Money.toInputText(parsed.amountMinor),
      ),
      nameController = TextEditingController(text: parsed.name),
      noteController = TextEditingController(text: parsed.note),
      category = parsed.category,
      date = parsed.date,
      confidence = parsed.confidence,
      accountId = _matchAccount(parsed.accountName, accounts),
      toAccountId = _matchAccount(parsed.toAccountName, accounts);

  TxType type;
  final TextEditingController amountController;
  final TextEditingController nameController;
  final TextEditingController noteController;
  String category;
  DateTime date;
  final double confidence;
  String? accountId;
  String? toAccountId;

  static String? _matchAccount(String? name, List<Account> accounts) {
    if (name == null) return null;
    final needle = name.toLowerCase();
    for (final account in accounts) {
      final candidate = account.name.toLowerCase();
      if (candidate == needle ||
          candidate.contains(needle) ||
          needle.contains(candidate)) {
        return account.id;
      }
    }
    return null;
  }

  void dispose() {
    amountController.dispose();
    nameController.dispose();
    noteController.dispose();
  }
}

class _QuickAddAiScreenState extends ConsumerState<QuickAddAiScreen> {
  final _inputController = TextEditingController();
  final List<_Draft> _drafts = [];
  bool _parsing = false;
  bool _listening = false;
  String? _error;
  String? _clarification;
  String? _sourceLabel;

  @override
  void dispose() {
    _inputController.dispose();
    for (final draft in _drafts) {
      draft.dispose();
    }
    super.dispose();
  }

  Future<void> _toggleVoice() async {
    final voice = ref.read(voiceInputProvider);
    if (_listening) {
      await voice.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    setState(() {
      _error = null;
      _listening = true;
    });
    final started = await voice.start(
      onWords: (words, isFinal) {
        if (!mounted) return;
        setState(() {
          _inputController.text = words;
          _inputController.selection = TextSelection.collapsed(
            offset: words.length,
          );
          if (isFinal) _listening = false;
        });
      },
      onError: (message) {
        if (!mounted) return;
        setState(() {
          _listening = false;
          _error = message;
        });
      },
    );
    if (!mounted) return;
    if (!started) {
      setState(() {
        _listening = false;
        _error =
            'Voice input is unavailable or microphone permission '
            'was denied. You can type instead — typing always works.';
      });
    }
  }

  Future<void> _parse() async {
    final input = _inputController.text.trim();
    if (input.isEmpty || _parsing) return;
    final data = ref.read(appDataProvider);
    final ai = ref.read(aiServiceProvider);
    setState(() {
      _parsing = true;
      _error = null;
      _clarification = null;
    });
    try {
      final AiParseResult result;
      final String source;
      if (ai.isConfigured) {
        result = await ai.parseQuickAdd(
          input: input,
          data: data,
          now: DateTime.now(),
        );
        source = 'Parsed by Gemini — check before saving';
      } else {
        result = _localParse(input);
        source =
            'Gemini is not connected, so this was parsed on-device. '
            'Check before saving';
      }
      if (!mounted) return;
      setState(() {
        for (final draft in _drafts) {
          draft.dispose();
        }
        _drafts
          ..clear()
          ..addAll(
            result.transactions.map((t) => _Draft.fromParsed(t, data.accounts)),
          );
        _clarification = result.clarification;
        _sourceLabel = result.transactions.isEmpty ? null : source;
        _parsing = false;
      });
    } on AiException catch (e) {
      if (!mounted) return;
      // Offline/quota/key problems: offer the on-device parse as a
      // clearly labeled fallback instead of a dead end.
      final local = _localParse(input);
      setState(() {
        _parsing = false;
        _error = e.message;
        if (local.transactions.isNotEmpty) {
          for (final draft in _drafts) {
            draft.dispose();
          }
          _drafts
            ..clear()
            ..addAll(
              local.transactions.map(
                (t) => _Draft.fromParsed(t, data.accounts),
              ),
            );
          _sourceLabel =
              'Gemini could not be used, so this preview was '
              'parsed on-device. Check before saving';
          _clarification = local.clarification;
        }
      });
    }
  }

  AiParseResult _localParse(String input) {
    final parsed = parseQuickAdd(input);
    if (parsed == null) {
      return const AiParseResult(
        transactions: [],
        clarification:
            'I could not find a clear amount in that. Try e.g. '
            '"aaj 2000 ka khana khaya" or add it manually below.',
      );
    }
    return AiParseResult(
      transactions: [
        AiParsedTransaction(
          type: parsed.type,
          amountMinor: parsed.amountMinor,
          name: parsed.name,
          category: parsed.category,
          date: parsed.date ?? DateTime.now(),
          note: parsed.note,
          confidence: 0.6,
        ),
      ],
    );
  }

  void _saveAll() {
    final data = ref.read(appDataProvider);
    final currency = data.settings.currencyCode;
    final transactions = <Transaction>[];
    for (final draft in _drafts) {
      final amount = Money.parseToMinor(draft.amountController.text);
      final name = draft.nameController.text.trim();
      if (amount == null || name.isEmpty) {
        setState(
          () => _error =
              'Each preview needs a name and an amount greater '
              'than zero before saving.',
        );
        return;
      }
      if (draft.type == TxType.transfer &&
          (draft.toAccountId == null || draft.toAccountId == draft.accountId)) {
        setState(
          () => _error =
              'For a transfer, choose two different accounts '
              'in the preview.',
        );
        return;
      }
      transactions.add(
        Transaction(
          id: newId(),
          name: name,
          amountMinor: amount,
          type: draft.type,
          category: draft.type == TxType.transfer ? 'Transfer' : draft.category,
          accountId:
              draft.accountId ??
              (data.accounts.isEmpty ? '' : data.accounts.first.id),
          toAccountId: draft.type == TxType.transfer ? draft.toAccountId : null,
          date: draft.date,
          note: draft.noteController.text.trim(),
          source: 'ai_quick_add',
        ),
      );
    }
    if (transactions.isEmpty) return;
    // Capture controller + messenger before popping (Undo lesson).
    final controller = ref.read(appDataProvider.notifier);
    for (final transaction in transactions) {
      controller.addTransaction(transaction);
    }
    showUndoSnackBar(
      context,
      message: transactions.length == 1
          ? '${transactions.first.type.label} added · '
                '${Money.format(transactions.first.amountMinor, currency)}'
          : '${transactions.length} transactions added',
      onUndo: () {
        for (final transaction in transactions) {
          controller.deleteTransaction(transaction.id);
        }
      },
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    final (accounts, currency) = ref.watch(
      appDataProvider.select((d) => (d.accounts, d.settings.currencyCode)),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Quick add with AI')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          // Disclaimer first, always visible (Ahmed's requirement).
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: context.scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: context.borderColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: context.secondaryText,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(kAiDisclaimer, style: context.text.bodySmall),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            ai.isConfigured
                ? 'Speak or type what happened — English, Roman Urdu '
                      'or Urdu. You will see a preview to check '
                      'before anything is saved.'
                : 'Gemini AI is not connected yet (no API key in '
                      'this build), so parsing happens on-device. '
                      'Speak or type, then check the preview before '
                      'saving. See docs/PHASE_8_SETUP.md to connect '
                      'the free Gemini key.',
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _inputController,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'What happened?',
              hintText:
                  'aaj mene 2000 ka khana kha liye, doston ne '
                  'treat mang li thi',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              OutlinedButton.icon(
                // Theme minimumSize is full-width; in a Row that is
                // an infinite-width constraint.
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                onPressed: _toggleVoice,
                icon: Icon(_listening ? Icons.stop : Icons.mic_outlined),
                label: Text(_listening ? 'Stop' : 'Speak'),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _parsing ? null : _parse,
                  icon: _parsing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.auto_awesome_outlined),
                  label: Text(_parsing ? 'Reading…' : 'Preview'),
                ),
              ),
            ],
          ),
          if (_listening) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Listening… boliye, phir Stop dabayein.',
              style: context.text.bodySmall,
            ),
          ],
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final example in const [
                'aaj 2000 ka khana khaya doston ke saath',
                'tankhwa 80000 mil gayi',
                'kal petrol 3 hazar ka dalwaya',
              ])
                ActionChip(
                  label: Text(example),
                  onPressed: () =>
                      setState(() => _inputController.text = example),
                ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _error!,
              style: context.text.bodyMedium?.copyWith(
                color: context.negativeColor,
              ),
            ),
          ],
          if (_clarification != null && _clarification!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Text(_clarification!, style: context.text.bodyMedium),
          ],
          if (_drafts.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xl),
            SectionHeader(
              title: _drafts.length == 1
                  ? 'Preview — check before saving'
                  : 'Preview (${_drafts.length}) — check before saving',
            ),
            if (_sourceLabel != null)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Text(_sourceLabel!, style: context.text.bodySmall),
              ),
            for (var i = 0; i < _drafts.length; i++) ...[
              _DraftCard(
                draft: _drafts[i],
                accounts: accounts,
                currency: currency,
                onChanged: () => setState(() {}),
                onRemove: () => setState(() {
                  _drafts[i].dispose();
                  _drafts.removeAt(i);
                }),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            FilledButton(
              onPressed: _saveAll,
              child: Text(
                _drafts.length == 1
                    ? 'Save transaction'
                    : 'Save ${_drafts.length} transactions',
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            onPressed: () => showAddTransactionSheet(
              context,
              initialNote: _inputController.text.trim(),
            ),
            child: const Text('Add manually instead'),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(kAiPrivacyNote, style: context.text.bodySmall),
        ],
      ),
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({
    required this.draft,
    required this.accounts,
    required this.currency,
    required this.onChanged,
    required this.onRemove,
  });

  final _Draft draft;
  final List<Account> accounts;
  final String currency;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SegmentedButton<TxType>(
                  segments: const [
                    ButtonSegment(
                      value: TxType.expense,
                      label: Text('Expense'),
                    ),
                    ButtonSegment(value: TxType.income, label: Text('Income')),
                    ButtonSegment(
                      value: TxType.transfer,
                      label: Text('Transfer'),
                    ),
                    ButtonSegment(value: TxType.refund, label: Text('Refund')),
                  ],
                  selected: {draft.type},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) {
                    draft.type = selection.first;
                    onChanged();
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                tooltip: 'Remove this preview',
                onPressed: onRemove,
              ),
            ],
          ),
          if (draft.confidence < 0.6) ...[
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
                    'AI is not fully sure about this one — please '
                    'check the type, amount and category.',
                    style: context.text.bodySmall,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: draft.amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount',
              prefixText: '$currency ',
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: draft.nameController,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: AppSpacing.md),
          if (draft.type != TxType.transfer) ...[
            DropdownButtonFormField<String>(
              initialValue: draft.category,
              decoration: const InputDecoration(labelText: 'Category'),
              items: kCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (value) {
                draft.category = value ?? 'Other';
                onChanged();
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          DropdownButtonFormField<String>(
            initialValue:
                draft.accountId ??
                (accounts.isEmpty ? null : accounts.first.id),
            decoration: InputDecoration(
              labelText: draft.type == TxType.transfer
                  ? 'From account'
                  : 'Account',
            ),
            items: accounts
                .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                .toList(),
            onChanged: (value) {
              draft.accountId = value;
              onChanged();
            },
          ),
          if (draft.type == TxType.transfer) ...[
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<String>(
              initialValue: draft.toAccountId,
              decoration: const InputDecoration(labelText: 'To account'),
              items: accounts
                  .map(
                    (a) => DropdownMenuItem(value: a.id, child: Text(a.name)),
                  )
                  .toList(),
              onChanged: (value) {
                draft.toAccountId = value;
                onChanged();
              },
            ),
          ],
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text('Date'),
            trailing: Text(formatDate(draft.date)),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: draft.date,
                firstDate: DateTime(2000),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked != null) {
                draft.date = picked;
                onChanged();
              }
            },
          ),
          TextField(
            controller: draft.noteController,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
        ],
      ),
    );
  }
}
