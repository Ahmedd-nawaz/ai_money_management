import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../insights/ai_assistant_service.dart';
import '../khata/khata_screens.dart';
import '../transactions/transaction_detail_screen.dart';
import 'gemini_service.dart';
import 'voice_input.dart';

/// Full AI chat (Phase 9, Ahmed's WhatsApp/Meta-AI request):
/// message bubbles, bottom input with a SEND button (no Preview
/// button, no approval step). A transaction message is detected
/// and added immediately; the chat then shows a confirmation card
/// with what was added plus Undo/Edit as the safety net. Questions
/// are answered from the user's own records (Gemini when
/// configured, labeled on-device answers otherwise). Ambiguous
/// messages (missing amount) get a clarification question and add
/// nothing. Confidence policy: parsed entries with confidence
/// >= 0.55 auto-add; below that the AI asks instead of guessing.
class AiChatScreen extends ConsumerStatefulWidget {
  const AiChatScreen({super.key});

  @override
  ConsumerState<AiChatScreen> createState() => _AiChatScreenState();
}

class _ChatMessage {
  _ChatMessage({
    required this.isUser,
    required this.text,
    this.addedSummary = const [],
    this.transactionIds = const [],
    this.khataEntryIds = const [],
    this.khataPersonId,
    this.undone = false,
  });

  final bool isUser;
  final String text;

  /// Confirmation-card lines for auto-added entries.
  final List<String> addedSummary;
  final List<String> transactionIds;
  final List<String> khataEntryIds;
  final String? khataPersonId;
  bool undone;

  Map<String, dynamic> toJson() => {
    'isUser': isUser,
    'text': text,
    'addedSummary': addedSummary,
    'transactionIds': transactionIds,
    'khataEntryIds': khataEntryIds,
    'khataPersonId': khataPersonId,
    'undone': undone,
  };

  factory _ChatMessage.fromJson(Map<String, dynamic> json) => _ChatMessage(
    isUser: json['isUser'] as bool? ?? false,
    text: json['text'] as String? ?? '',
    addedSummary: ((json['addedSummary'] as List?) ?? const []).cast<String>(),
    transactionIds: ((json['transactionIds'] as List?) ?? const [])
        .cast<String>(),
    khataEntryIds: ((json['khataEntryIds'] as List?) ?? const [])
        .cast<String>(),
    khataPersonId: json['khataPersonId'] as String?,
    undone: json['undone'] as bool? ?? false,
  );
}

class _AiChatScreenState extends ConsumerState<AiChatScreen> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _sending = false;
  bool _listening = false;
  bool _loaded = false;

  /// Phase 11: partial intent remembered across turns, and the
  /// last auto-added signature so repeated fragments of the same
  /// transaction ("1000 liye hain" after "rashid se hazar manga"
  /// already added) never duplicate the entry.
  PartialIntent? _pending;
  Map<String, dynamic>? _lastAdded;

  /// Incremented on send/stop so late speech partial results from
  /// a finished dictation cannot refill the input box (Ahmed:
  /// dictated text stayed after send).
  int _voiceGeneration = 0;

  String get _historyKey {
    final owner = ref.read(appDataProvider.notifier).ownerId;
    return 'ai_chat_${owner ?? 'guest'}';
  }

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String get _pendingKey => '${_historyKey}_pending';

  Future<void> _loadHistory() async {
    final prefs = ref.read(sharedPreferencesProvider);
    try {
      final pendingRaw = prefs?.getString(_pendingKey);
      if (pendingRaw != null) {
        final decoded = jsonDecode(pendingRaw) as Map<String, dynamic>;
        if (decoded['pending'] is Map) {
          _pending = PartialIntent.fromJson(
            (decoded['pending'] as Map).cast<String, dynamic>(),
          );
        }
        if (decoded['lastAdded'] is Map) {
          _lastAdded = (decoded['lastAdded'] as Map)
              .cast<String, dynamic>();
        }
      }
    } catch (_) {
      // Corrupt pending state must never break the chat.
    }
    final raw = prefs?.getString(_historyKey);
    if (raw != null) {
      try {
        final list = jsonDecode(raw) as List;
        _messages.addAll(
          list.map((e) => _ChatMessage.fromJson(e as Map<String, dynamic>)),
        );
      } catch (_) {
        // Corrupt history must never break the chat.
      }
    }
    if (mounted) {
      setState(() => _loaded = true);
      _scrollToBottom();
    }
  }

  void _persist() {
    final prefs = ref.read(sharedPreferencesProvider);
    // Cap history so the document stays small.
    final kept = _messages.length > 100
        ? _messages.sublist(_messages.length - 100)
        : _messages;
    prefs?.setString(
      _historyKey,
      jsonEncode(kept.map((m) => m.toJson()).toList()),
    );
  }

  void _persistPending() {
    ref
        .read(sharedPreferencesProvider)
        ?.setString(
          _pendingKey,
          jsonEncode({'pending': _pending?.toJson(), 'lastAdded': _lastAdded}),
        );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        if (MediaQuery.disableAnimationsOf(context)) {
          _scrollController.jumpTo(
            _scrollController.position.maxScrollExtent,
          );
          return;
        }
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _addMessage(_ChatMessage message) {
    setState(() => _messages.add(message));
    _persist();
    _scrollToBottom();
  }

  Future<void> _toggleVoice() async {
    final voice = ref.read(voiceInputProvider);
    if (_listening) {
      _voiceGeneration++;
      await voice.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);
    final generation = ++_voiceGeneration;
    final started = await voice.start(
      onWords: (words, isFinal) {
        // Late partials from a dictation that was already sent or
        // stopped must not refill the box.
        if (!mounted || generation != _voiceGeneration) return;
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
        setState(() => _listening = false);
        _addMessage(_ChatMessage(isUser: false, text: message));
      },
    );
    if (!mounted) return;
    if (!started) {
      setState(() => _listening = false);
      _addMessage(
        _ChatMessage(
          isUser: false,
          text:
              'Voice input is unavailable or microphone permission '
              'was denied. Type instead — typing always works.',
        ),
      );
    }
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _inputController.text).trim();
    if (text.isEmpty || _sending) return;
    _voiceGeneration++;
    if (_listening) {
      _listening = false;
      ref.read(voiceInputProvider).stop();
    }
    _inputController.clear();
    _addMessage(_ChatMessage(isUser: true, text: text));
    setState(() => _sending = true);
    try {
      await _handle(text);
    } finally {
      if (mounted) setState(() => _sending = false);
      _scrollToBottom();
    }
  }

  /// Prior turns (excluding the just-added user message) for
  /// Gemini memory: last ~20, confirmation summaries included so
  /// the model knows what was already added.
  List<(bool, String)> _priorHistory() {
    final prior = _messages.length <= 1
        ? <_ChatMessage>[]
        : _messages.sublist(0, _messages.length - 1);
    return [
      for (final m in prior)
        (
          m.isUser,
          m.addedSummary.isEmpty
              ? m.text
              : '${m.text} ${m.addedSummary.join('; ')}',
        ),
    ];
  }

  bool _isDuplicateOfLastAdded(
    List<AiParsedTransaction> parsed,
    PartialIntent partial,
  ) {
    final last = _lastAdded;
    if (last == null) return false;
    final at = DateTime.tryParse(last['at']?.toString() ?? '');
    if (at == null || DateTime.now().difference(at).inMinutes > 15) {
      return false;
    }
    for (final tx in parsed) {
      if (tx.amountMinor == last['amountMinor'] &&
          tx.personName?.toLowerCase() ==
              (last['personName']?.toString().toLowerCase()) &&
          tx.khataAction == last['khataAction']) {
        return true;
      }
    }
    // Fragment repeating part of the last add, e.g. "1000 liye
    // hain" or "rashid se" right after it was added.
    final personMatch =
        partial.personName != null &&
        partial.personName!.toLowerCase() ==
            last['personName']?.toString().toLowerCase();
    final amountMatch =
        partial.amountMinor != null &&
        partial.amountMinor == last['amountMinor'];
    // Only pure fragments count as repeats: "rashid se" (no
    // action/amount) or "1000 liye hain" (amount, no person).
    // "Ahmed ko paise de diye" has an action but no amount — that
    // is a new intent needing clarification, not a repeat.
    return (personMatch &&
            partial.amountMinor == null &&
            partial.khataAction == null) ||
        (amountMatch && partial.personName == null);
  }

  String _alreadyAddedText() {
    final last = _lastAdded!;
    final currency = ref.read(appDataProvider).settings.currencyCode;
    final amount = Money.format(last['amountMinor'] as int? ?? 0, currency);
    final person = last['personName'];
    return person == null
        ? 'Ye entry pehle hi add ho chuki hai ($amount) — dobara '
              'add nahi ki. Nayi entry hai to tafseel ke saath '
              'likhein.'
        : 'Ye pehle hi add ho chuka hai: $person se $amount '
              'udhar. Dobara add nahi kiya — nayi entry hai to '
              'tafseel ke saath likhein.';
  }

  Future<void> _handle(String text) async {
    final data = ref.read(appDataProvider);
    final ai = ref.read(aiServiceProvider);
    final now = DateTime.now();
    final partial = extractPartialIntent(text);
    final merged = _pending?.merge(partial) ?? partial;

    // Questions go straight to grounded answering (unless a
    // partial transaction intent is being completed).
    if (isQuestionLike(text) && _pending == null) {
      await _answerQuestion(text, data, now);
      return;
    }

    // Fragment of the entry just added: acknowledge, never dup.
    if (_isDuplicateOfLastAdded(const [], partial) &&
        parseQuickAdd(text, now: now) == null) {
      _pending = null;
      _persistPending();
      _addMessage(_ChatMessage(isUser: false, text: _alreadyAddedText()));
      return;
    }

    AiParseResult result;
    var sourceNote = '';
    if (ai.isConfigured) {
      try {
        result = await ai.parseQuickAdd(
          input: text,
          data: data,
          now: now,
          history: _priorHistory(),
        );
      } on AiException catch (e) {
        result = _localParseMerged(text, merged, now);
        sourceNote = result.transactions.isEmpty
            ? ''
            : ' (Gemini unavailable, parsed on-device)';
        if (result.transactions.isEmpty) {
          _rememberPending(merged);
          _addMessage(_ChatMessage(isUser: false, text: e.message));
          return;
        }
      }
      // Gemini unsure but remembered fragments complete it.
      if (result.transactions.isEmpty) {
        final local = _localParseMerged(text, merged, now);
        if (local.transactions.isNotEmpty) {
          result = local;
          sourceNote = ' (parsed on-device)';
        }
      }
    } else {
      result = _localParseMerged(text, merged, now);
      sourceNote = result.transactions.isEmpty
          ? ''
          : ' (parsed on-device; Gemini not connected)';
    }

    final confident = result.transactions
        .where((t) => t.confidence >= 0.55)
        .toList();
    if (confident.isEmpty) {
      _rememberPending(merged);
      _addMessage(
        _ChatMessage(
          isUser: false,
          text: _clarificationFor(merged, result.clarification),
        ),
      );
      return;
    }
    if (_isDuplicateOfLastAdded(confident, partial)) {
      _pending = null;
      _persistPending();
      _addMessage(_ChatMessage(isUser: false, text: _alreadyAddedText()));
      return;
    }

    _pending = null;
    _autoAdd(confident, sourceNote);
    final first = confident.first;
    _lastAdded = {
      'amountMinor': first.amountMinor,
      'personName': first.personName,
      'khataAction': first.khataAction,
      'at': DateTime.now().toIso8601String(),
    };
    _persistPending();
  }

  void _rememberPending(PartialIntent merged) {
    _pending = merged.isEmpty ? null : merged;
    _persistPending();
  }

  String _clarificationFor(PartialIntent merged, String? fromAi) {
    final person = merged.personName;
    if (person != null && merged.amountMinor == null) {
      return '$person se kitne liye thay? Amount likh dein, '
          'main yaad rakh raha hun — kuch add nahi kiya abhi.';
    }
    if (merged.amountMinor != null && person == null) {
      return 'Amount mil gaya. Ye kis ke saath tha, ya kis cheez '
          'par kharcha hua? Kuch add nahi kiya abhi.';
    }
    final clarification = fromAi?.trim() ?? '';
    return clarification.isNotEmpty
        ? clarification
        : 'Samajh nahi aaya — amount ke saath likhein, '
              'e.g. "rashid se hazar manga" ya '
              '"aaj 2000 ka khana khaya". Kuch add nahi kiya.';
  }

  /// Local parse that completes remembered fragments: tries the
  /// message alone, then merged raw text, then synthesizes a
  /// khata entry from a complete remembered intent.
  AiParseResult _localParseMerged(
    String text,
    PartialIntent merged,
    DateTime now,
  ) {
    final alone = _localParse(text, now);
    if (alone.transactions.isNotEmpty) return alone;
    if (merged.rawText != text) {
      final combined = _localParse(merged.rawText, now);
      if (combined.transactions.isNotEmpty) return combined;
    }
    if (merged.isCompleteKhata) {
      final moneyIn =
          merged.khataAction == 'borrowed' ||
          merged.khataAction == 'repaid_received' ||
          merged.khataAction == 'received';
      return AiParseResult(
        transactions: [
          AiParsedTransaction(
            type: moneyIn ? TxType.income : TxType.expense,
            amountMinor: merged.amountMinor!,
            name: 'Udhar — ${merged.personName}',
            category: kUdharCategory,
            date: now,
            note: merged.rawText,
            confidence: 0.85,
            khataAction: merged.khataAction,
            personName: merged.personName,
          ),
        ],
      );
    }
    return alone;
  }

  AiParseResult _localParse(String text, DateTime now) {
    final parsed = parseQuickAdd(text, now: now);
    if (parsed == null) {
      return const AiParseResult(
        transactions: [],
        clarification:
            'Amount clear nahi mila. Amount ke saath likhein, '
            'e.g. "Ahmed se 5000 udhar liye hain" — kuch add '
            'nahi kiya.',
      );
    }
    return AiParseResult(
      transactions: [
        AiParsedTransaction(
          type: parsed.type,
          amountMinor: parsed.amountMinor,
          name: parsed.name,
          category: parsed.category,
          date: parsed.date ?? now,
          note: parsed.note,
          confidence: 0.8,
          khataAction: parsed.khataAction,
          personName: parsed.personName,
        ),
      ],
    );
  }

  void _autoAdd(List<AiParsedTransaction> parsedList, String sourceNote) {
    final controller = ref.read(appDataProvider.notifier);
    final currency = ref.read(appDataProvider).settings.currencyCode;
    final summary = <String>[];
    final txIds = <String>[];
    final entryIds = <String>[];
    String? personId;

    for (final parsed in parsedList) {
      final data = ref.read(appDataProvider);
      final person = parsed.personName == null
          ? null
          : controller.khataPersonByName(parsed.personName!);
      final balance = person == null ? 0 : Calc.khataBalance(data, person.id);
      final kind = resolveKhataKind(parsed.khataAction, balance);
      if (kind != null && parsed.personName != null) {
        final entry = controller.addKhataEntry(
          personName: parsed.personName!,
          kind: kind,
          amountMinor: parsed.amountMinor,
          dateTime: DateTime(
            parsed.date.year,
            parsed.date.month,
            parsed.date.day,
            DateTime.now().hour,
            DateTime.now().minute,
          ),
          note: parsed.note,
          source: 'ai_quick_add',
        );
        entryIds.add(entry.id);
        if (entry.transactionId != null) txIds.add(entry.transactionId!);
        personId = entry.personId;
        final newBalance = Calc.khataBalance(
          ref.read(appDataProvider),
          entry.personId,
        );
        summary.add(
          '${kind.label.split(' (').first}: '
          '${Money.format(parsed.amountMinor, currency)} · '
          '${parsed.personName} · ab '
          '${khataBalanceLabel(newBalance, currency)}',
        );
      } else {
        final accountId = _matchAccountId(parsed.accountName, data);
        final toAccountId = parsed.toAccountName == null
            ? null
            : _matchAccountId(parsed.toAccountName, data);
        if (parsed.type == TxType.transfer &&
            (toAccountId == null || toAccountId == accountId)) {
          summary.add(
            'Transfer add nahi kiya — do alag accounts clear '
            'nahi thay. Manual add kar lein.',
          );
          continue;
        }
        final transaction = Transaction(
          id: newId(),
          name: parsed.name,
          amountMinor: parsed.amountMinor,
          type: parsed.type,
          category: parsed.type == TxType.transfer
              ? 'Transfer'
              : parsed.category,
          accountId: accountId,
          toAccountId: parsed.type == TxType.transfer ? toAccountId : null,
          date: parsed.date,
          note: parsed.note,
          source: 'ai_quick_add',
        );
        controller.addTransaction(transaction);
        txIds.add(transaction.id);
        summary.add(
          '${parsed.type.label}: '
          '${Money.format(parsed.amountMinor, currency)} · '
          '${parsed.category} · ${parsed.name}',
        );
      }
    }

    _addMessage(
      _ChatMessage(
        isUser: false,
        text: 'Add kar diya ✅$sourceNote',
        addedSummary: summary,
        transactionIds: txIds,
        khataEntryIds: entryIds,
        khataPersonId: personId,
      ),
    );
  }

  String _matchAccountId(String? name, AppData data) {
    if (data.accounts.isEmpty) return '';
    if (name != null) {
      final needle = name.toLowerCase();
      for (final account in data.accounts) {
        final candidate = account.name.toLowerCase();
        if (candidate == needle ||
            candidate.contains(needle) ||
            needle.contains(candidate)) {
          return account.id;
        }
      }
    }
    return data.accounts.first.id;
  }

  Future<void> _answerQuestion(String text, AppData data, DateTime now) async {
    final ai = ref.read(aiServiceProvider);
    if (!ai.isConfigured) {
      final answer = const LocalAiAssistantService().answer(text, data, now);
      _addMessage(
        _ChatMessage(
          isUser: false,
          text:
              '${answer.text}\n(${answer.dateRangeLabel} · '
              'on-device, Gemini not connected)',
        ),
      );
      return;
    }
    try {
      final answer = await ai.ask(
        question: text,
        data: data,
        now: now,
        history: _priorHistory(),
      );
      if (!mounted) return;
      _addMessage(_ChatMessage(isUser: false, text: answer));
    } on AiException catch (e) {
      if (!mounted) return;
      // Grounded on-device fallback, clearly labeled.
      final local = const LocalAiAssistantService().answer(text, data, now);
      _addMessage(
        _ChatMessage(
          isUser: false,
          text: '${e.message}\n\nOn-device jawab: ${local.text}',
        ),
      );
    }
  }

  void _undo(_ChatMessage message) {
    final controller = ref.read(appDataProvider.notifier);
    for (final entryId in message.khataEntryIds) {
      controller.deleteKhataEntry(entryId);
    }
    final khataTxIds = ref
        .read(appDataProvider)
        .khataEntries
        .map((e) => e.transactionId)
        .toSet();
    for (final txId in message.transactionIds) {
      // Khata-linked transactions were already removed with their
      // entries; delete the rest.
      if (!khataTxIds.contains(txId)) {
        controller.deleteTransaction(txId);
      }
    }
    setState(() => message.undone = true);
    _persist();
  }

  void _edit(_ChatMessage message) {
    if (message.khataPersonId != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => KhataPersonScreen(personId: message.khataPersonId!),
        ),
      );
    } else if (message.transactionIds.isNotEmpty) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TransactionDetailScreen(
            transactionId: message.transactionIds.first,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final ai = ref.watch(aiServiceProvider);
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('AI assistant'),
            Text(
              ai.isConfigured
                  ? 'Gemini · not a financial adviser'
                  : 'On-device · not a financial adviser',
              style: context.text.bodySmall,
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'clear') {
                setState(_messages.clear);
                _pending = null;
                _lastAdded = null;
                _persist();
                _persistPending();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'clear', child: Text('Clear chat')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Compact, always-visible disclaimer (Ahmed's rule).
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            color: context.scheme.surfaceContainerHighest,
            child: Text(
              'Ye AI financial adviser nahi hai, sirf aapki madad '
              'ke liye hai. Message bhejte hi entry add ho jati '
              'hai — card par Undo/Edit hai.',
              style: context.text.bodySmall,
            ),
          ),
          Expanded(
            child: !_loaded
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                ? _EmptyChat(
                      onExample: (example) {
                        _inputController.text = example;
                        _inputController.selection =
                            TextSelection.collapsed(offset: example.length);
                      },
                    )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: _messages.length + (_sending ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return const _TypingBubble();
                      }
                      final message = _messages[index];
                      return _Bubble(
                        message: message,
                        onUndo: message.addedSummary.isEmpty || message.undone
                            ? null
                            : () => _undo(message),
                        onEdit: message.addedSummary.isEmpty || message.undone
                            ? null
                            : () => _edit(message),
                      );
                    },
                  ),
          ),
          // Compact WhatsApp-like input bar (Ahmed, Phase 10: the
          // writing box was too big). Single line, grows to 4,
          // dense padding, 40dp mic/send aligned to the bottom.
          // SafeArea keeps it clear of the system nav; the
          // Scaffold resizes for the keyboard.
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.sm,
                AppSpacing.xs,
                AppSpacing.sm,
                AppSpacing.sm,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: _toggleVoice,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    padding: EdgeInsets.zero,
                    iconSize: 22,
                    icon: Icon(
                      _listening ? Icons.stop_circle_outlined : Icons.mic_none,
                    ),
                    tooltip: _listening ? 'Stop' : 'Speak',
                  ),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('ai_chat_input'),
                      controller: _inputController,
                      minLines: 1,
                      maxLines: 4,
                      style: context.text.bodyMedium,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Message…',
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(color: context.borderColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(color: context.borderColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: context.accent,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  IconButton.filled(
                    key: const ValueKey('ai_chat_send'),
                    onPressed: _sending ? null : () => _send(),
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    padding: EdgeInsets.zero,
                    iconSize: 20,
                    icon: const Icon(Icons.send),
                    tooltip: 'Send',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.onExample});
  final void Function(String) onExample;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.auto_awesome_outlined,
              size: 40,
              color: context.secondaryText,
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Bol kar ya likh kar entry add karein, ya apne '
              'records ke baare mein poochhein.',
              style: context.text.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.md),
            // Few example chips only (Ahmed: keywords kam kar dein).
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              alignment: WrapAlignment.center,
              children: [
                for (final example in const [
                  'Ahmed se 5000 udhar liye hain aaj',
                  'aaj 2000 ka khana khaya',
                ])
                  ActionChip(
                    label: Text(example),
                    onPressed: () => onExample(example),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: context.scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('AI likh raha hai…', style: context.text.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, this.onUndo, this.onEdit});

  final _ChatMessage message;
  final VoidCallback? onUndo;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: isUser
              ? context.accent
              : context.scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.lg),
            topRight: const Radius.circular(AppRadius.lg),
            bottomLeft: Radius.circular(isUser ? AppRadius.lg : 4),
            bottomRight: Radius.circular(isUser ? 4 : AppRadius.lg),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.text,
              style: context.text.bodyMedium?.copyWith(
                color: isUser ? context.scheme.onPrimary : null,
              ),
            ),
            if (message.addedSummary.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              for (final line in message.addedSummary)
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        message.undone
                            ? Icons.undo_outlined
                            : Icons.check_circle_outline,
                        size: 16,
                        color: context.secondaryText,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          message.undone ? '$line (undone)' : line,
                          style: context.text.bodySmall?.copyWith(
                            decoration: message.undone
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (!message.undone)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextButton.icon(
                      onPressed: onUndo,
                      icon: const Icon(Icons.undo_outlined, size: 16),
                      label: const Text('Undo'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: const Text('Edit'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }
}
