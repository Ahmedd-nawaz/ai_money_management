// ignore_for_file: prefer_interpolation_to_compose_strings
import 'dart:convert';

import '../../app/strings.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/motion.dart';
import '../../shared/skeleton.dart';

import '../insights/ai_assistant_service.dart';
import '../khata/khata_screens.dart';
import '../zakat/metal_rates.dart';
import '../transactions/transaction_detail_screen.dart';
import 'app_manual.dart';
import 'gemini_service.dart';
import 'zakat_chat.dart';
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
    this.planGoalIds = const [],
    this.planBudgetIds = const [],
    this.planBillIds = const [],
    this.planRestores = const [],
    this.commitmentIds = const [],
    this.committeeIds = const [],
    this.committeePaymentIds = const [],
    this.zakatRecordIds = const [],
    this.undone = false,
  });

  final bool isUser;
  final String text;

  /// Confirmation-card lines for auto-added entries.
  final List<String> addedSummary;
  final List<String> transactionIds;
  final List<String> khataEntryIds;
  final String? khataPersonId;

  /// Phase 12 plan actions auto-added by this message, for Undo.
  final List<String> planGoalIds;
  final List<String> planBudgetIds;
  final List<String> planBillIds;

  /// Previous goal/budget/bill JSON replaced by an upsert (e.g. a
  /// duplicate-category budget), restored on Undo instead of
  /// deleting something that existed before.
  final List<Map<String, dynamic>> planRestores;
  final List<String> commitmentIds;
  final List<String> committeeIds;
  final List<String> committeePaymentIds;
  final List<String> zakatRecordIds;
  bool undone;

  Map<String, dynamic> toJson() => {
    'isUser': isUser,
    'text': text,
    'addedSummary': addedSummary,
    'transactionIds': transactionIds,
    'khataEntryIds': khataEntryIds,
    'khataPersonId': khataPersonId,
    'planGoalIds': planGoalIds,
    'planBudgetIds': planBudgetIds,
    'planBillIds': planBillIds,
    'planRestores': planRestores,
    'commitmentIds': commitmentIds,
    'committeeIds': committeeIds,
    'committeePaymentIds': committeePaymentIds,
    'zakatRecordIds': zakatRecordIds,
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
    planGoalIds: ((json['planGoalIds'] as List?) ?? const []).cast<String>(),
    planBudgetIds: ((json['planBudgetIds'] as List?) ?? const [])
        .cast<String>(),
    planBillIds: ((json['planBillIds'] as List?) ?? const []).cast<String>(),
    planRestores: ((json['planRestores'] as List?) ?? const [])
        .map((e) => (e as Map).cast<String, dynamic>())
        .toList(),
    commitmentIds: ((json['commitmentIds'] as List?) ?? const [])
        .cast<String>(),
    committeeIds: ((json['committeeIds'] as List?) ?? const []).cast<String>(),
    committeePaymentIds: ((json['committeePaymentIds'] as List?) ?? const [])
        .cast<String>(),
    zakatRecordIds: ((json['zakatRecordIds'] as List?) ?? const [])
        .cast<String>(),
    undone: json['undone'] as bool? ?? false,
  );
}

class _AiChatScreenState extends ConsumerState<AiChatScreen>
    with WidgetsBindingObserver {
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

  /// Phase 14 guided zakat conversation state.
  ZakatChatState? _pendingZakat;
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
    WidgetsBinding.instance.addObserver(this);
    _loadHistory();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  double _lastKeyboardInset = 0;

  /// Phase 15 (Ahmed): keyboard khulne par aakhri messages keyboard
  /// ke neeche reh jate thay. Jab keyboard upar aaye to list ko
  /// bottom par le jao (agar user pehle se neeche ke qareeb tha —
  /// purani chat parh raha ho to zabardasti na ghaseeto), aur
  /// keyboard band honay par bhi bottom par rakho. Composer
  /// Scaffold resize se keyboard ke saath upar/neeche hota hai.
  @override
  void didChangeMetrics() {
    final inset = WidgetsBinding
        .instance
        .platformDispatcher
        .views
        .first
        .viewInsets
        .bottom;
    if (inset == _lastKeyboardInset) return;
    final opening = inset > _lastKeyboardInset;
    _lastKeyboardInset = inset;
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    final nearBottom =
        position.maxScrollExtent - position.pixels < 240 || opening;
    if (nearBottom) _scrollToBottom();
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
        if (decoded['zakat'] is Map) {
          _pendingZakat = ZakatChatState.fromJson(
            (decoded['zakat'] as Map).cast<String, dynamic>(),
          );
        }
        if (decoded['lastAdded'] is Map) {
          _lastAdded = (decoded['lastAdded'] as Map).cast<String, dynamic>();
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
          jsonEncode({
            'pending': _pending?.toJson(),
            'lastAdded': _lastAdded,
            'zakat': _pendingZakat?.toJson(),
          }),
        );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        if (MediaQuery.disableAnimationsOf(context)) {
          _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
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
          text: tr(
            'Voice input is unavailable or microphone permission was denied. Type instead — typing always works.',
          ),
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
    HapticFeedback.lightImpact();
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
        ? trTemplate(
            'This entry was already added ({amount}) — I did not add it again. If it is a new entry, write it with details.',
            {'amount': amount},
          )
        : trTemplate(
            'This was already added: {amount} credit with {person}. I did not add it again — if it is a new entry, write it with details.',
            {'amount': amount, 'person': '$person'},
          );
  }

  Future<void> _handle(String text) async {
    final data = ref.read(appDataProvider);
    final ai = ref.read(aiServiceProvider);
    final now = DateTime.now();
    final partial = extractPartialIntent(text);
    final merged = _pending?.merge(partial) ?? partial;

    // Phase 12 personality: a salam/hello is a hello, never a
    // clarification error.
    if (isGreeting(text) && _pending?.hasPendingPlan != true) {
      _addMessage(_ChatMessage(isUser: false, text: greetingReply(text)));
      return;
    }

    // Phase 12 multi-turn plan: a remembered goal/budget/bill
    // missing its amount or target date is completed by this
    // message ("10000, dec 2027 tak") instead of being forgotten.
    if (_pending?.hasPendingPlan == true) {
      if (await _completePendingPlan(text, now)) return;
    }

    // Phase 14 guided zakat: an in-progress zakat conversation
    // consumes the reply (gold/silver/rate answers).
    if (_pendingZakat != null) {
      await _advanceZakat(text, data, now);
      return;
    }
    // Phase 15: "aaj sona ka rate kitna hai" — fetch real rate,
    // never let Gemini invent one.
    if (isMetalRateQuestion(text) && _pending == null) {
      final rates = await MetalRateService().todayRates();
      if (!mounted) return;
      _addMessage(
        _ChatMessage(
          isUser: false,
          text: rates == null
              ? tr(
                  'Friend, the rate could not be fetched just now (please check your internet). I never invent a rate — ask again in a little while, or tell me today\'s rate from your sarafa and I will calculate zakat.',
                )
              : metalRateAnswer(rates, data.settings.currencyCode),
        ),
      );
      return;
    }
    // Phase 15 app help: AI knows the whole app (manual) and
    // answers "khata kahan hai / committee kaise banau" itself,
    // offering to do the work here instead of sending the user
    // hunting through menus.
    final help = localAppHelpAnswer(text);
    if (help != null && _pending == null) {
      _addMessage(_ChatMessage(isUser: false, text: help));
      return;
    }
    // Phase 13 committee intent.
    final committeeIntent = parseCommitteeIntent(text);
    if (committeeIntent != null && _pending == null) {
      _handleCommittee(committeeIntent, text);
      return;
    }
    // Phase 14: "zakat kitni banti hai" starts the guided flow —
    // AI asks gold/silver, explains the rate, uses app money.
    if (isZakatChatIntent(text) && _pending == null) {
      _pendingZakat = const ZakatChatState();
      _persistPending();
      _addMessage(
        _ChatMessage(isUser: false, text: zakatOpeningQuestion(data)),
      );
      return;
    }

    // Local plan intent first when plan cues are present: a plan
    // must NEVER reach the expense parser (Ahmed's MacBook bug).
    final localPlan = parsePlanIntent(text, now);

    // Questions go straight to grounded answering (unless a
    // partial intent or a plan is being completed/created).
    if (isQuestionLike(text) && _pending == null && localPlan == null) {
      await _answerQuestion(text, data, now);
      return;
    }

    // Fragment of the entry just added: acknowledge, never dup.
    if (localPlan == null &&
        _isDuplicateOfLastAdded(const [], partial) &&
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
        final hasAnything =
            result.transactions.isNotEmpty || result.planActions.isNotEmpty;
        sourceNote = hasAnything
            ? tr(' (AI unavailable, parsed on-device)')
            : '';
        if (!hasAnything) {
          if (localPlan != null) {
            _askPlanClarification(localPlan, text);
          } else {
            _rememberPending(merged);
            _addMessage(_ChatMessage(isUser: false, text: e.message));
          }
          return;
        }
      }
      // Gemini unsure but remembered/local fragments complete it.
      if (result.transactions.isEmpty && result.planActions.isEmpty) {
        final local = _localParseMerged(text, merged, now);
        if (local.transactions.isNotEmpty || local.planActions.isNotEmpty) {
          result = local;
          sourceNote = tr(' (parsed on-device)');
        }
      }
      // Ahmed-bug guard: Gemini said "expense", the user's own
      // words confidently say "plan" — the plan wins.
      if (localPlan != null &&
          localPlan.amountMinor > 0 &&
          localPlan.confidence >= 0.8 &&
          result.planActions.isEmpty &&
          result.transactions.any((t) => t.type == TxType.expense)) {
        result = AiParseResult(
          transactions: result.transactions
              .where(
                (t) =>
                    !(t.type == TxType.expense &&
                        t.amountMinor == localPlan.amountMinor),
              )
              .toList(),
          planActions: [localPlan],
        );
        sourceNote = tr(' (parsed on-device)');
      }
    } else {
      result = _localParseMerged(text, merged, now);
      sourceNote = (result.transactions.isEmpty && result.planActions.isEmpty)
          ? ''
          : tr(' (parsed on-device; full AI needs sign-in)');
    }

    // Plan actions: complete ones auto-add; incomplete ones ask a
    // friendly clarification and are remembered for next turn.
    final plans = result.planActions
        .where((plan) => plan.confidence >= 0.55)
        .toList();
    if (plans.isNotEmpty) {
      final incomplete = plans.where(planNeedsClarification).firstOrNull;
      if (incomplete != null && plans.length == 1) {
        _askPlanClarification(incomplete, text);
        return;
      }
      _pending = null;
      _persistPending();
      _autoAddPlanActions(
        plans.where((plan) => !planNeedsClarification(plan)).toList(),
        sourceNote,
      );
      if (result.transactions.isEmpty) return;
    } else if (localPlan != null && planNeedsClarification(localPlan)) {
      // Plan understood locally but details missing (and Gemini,
      // if any, did not complete it): ask, remember, add nothing.
      _askPlanClarification(localPlan, text);
      return;
    }

    final confident = result.transactions
        .where((t) => t.confidence >= 0.55)
        .toList();
    if (confident.isEmpty) {
      if (plans.isNotEmpty) return; // plan already handled above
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

  /// Friendly clarification for an incomplete plan; the plan is
  /// remembered so the next message completes it.
  void _askPlanClarification(PlanIntent plan, String rawText) {
    _pending = PartialIntent.fromPlanIntent(plan, rawText);
    _persistPending();
    final currency = ref.read(appDataProvider).settings.currencyCode;
    final String text;
    if (plan.amountMinor <= 0) {
      text = switch (plan.kind) {
        PlanIntentKind.goal => trTemplate(
          'Great plan! 🎯 How much does {name} cost? Tell me the amount, and by when the target should be — I will make the plan. Nothing added yet.',
          {'name': plan.name},
        ),
        PlanIntentKind.budget => trTemplate(
          'Sure! What monthly budget should I keep for {name}? Tell me the amount and I will set it.',
          {'name': plan.name},
        ),
        PlanIntentKind.bill => trTemplate(
          'Okay friend! How much is {name}? Tell me the amount and I will remember it.',
          {'name': plan.name},
        ),
      };
    } else {
      // Goal with amount but no target date.
      final savedNote = plan.currentMinor > 0
          ? trTemplate(', {amount} already saved', {
              'amount': Money.format(plan.currentMinor, currency),
            })
          : '';
      text = trTemplate(
        'Great! 🎯 Noted the {name} target {amount}{saved}. By when do you want it? Tell me a date (e.g. "31 dec 2027" or "next year"), or write "no date" and I will create it like that.',
        {
          'name': plan.name,
          'amount': Money.format(plan.amountMinor, currency),
          'saved': savedNote,
        },
      );
    }
    _addMessage(_ChatMessage(isUser: false, text: text));
  }

  /// Completes a remembered plan from this message. Returns true
  /// when the message was consumed by the pending plan.
  Future<bool> _completePendingPlan(String text, DateTime now) async {
    final pending = _pending!.toPlanIntent()!;
    final lower = text.toLowerCase();
    if (RegExp(r'\b(cancel|rehne do|rehnay do|nahi banana|mat banao)\b')
        .hasMatch(lower)) {
      _pending = null;
      _persistPending();
      _addMessage(
        _ChatMessage(
          isUser: false,
          text: tr(
            'Okay friend, the plan is cancelled. Whenever you feel like it, just say so — I am here! 😊',
          ),
        ),
      );
      return true;
    }
    // A brand-new complete plan replaces the pending one.
    final fresh = parsePlanIntent(text, now);
    if (fresh != null &&
        !planNeedsClarification(fresh) &&
        (fresh.kind != pending.kind || fresh.name != pending.name)) {
      _pending = null;
      _persistPending();
      return false;
    }
    final amounts = extractAllAmounts(lower);
    var amount = pending.amountMinor;
    var current = pending.currentMinor;
    if (amounts.isNotEmpty) {
      if (amount <= 0) {
        amount = amounts.first.$1;
        if (amounts.length > 1 && current == 0) {
          current = amounts[1].$1.clamp(0, amount);
        }
      } else if (current == 0 &&
          RegExp(r'\b(savings?|bachat|pas|saved|jama)\b').hasMatch(lower)) {
        current = amounts.first.$1.clamp(0, amount);
      }
    }
    var targetDate = pending.targetDate ?? extractTargetDate(lower, now);
    final noDate = RegExp(
      r'\b(bina date|date nahi|koi date nahi|abhi nahi|no date)\b',
    ).hasMatch(lower);
    final completed = PlanIntent(
      kind: pending.kind,
      name: pending.name,
      amountMinor: amount,
      currentMinor: current,
      targetDate: targetDate,
      category: pending.category,
      cadence: pending.cadence,
      dueDate: pending.dueDate,
      confidence: 0.9,
      note: pending.note,
    );
    final stillMissing =
        amount <= 0 ||
        (completed.kind == PlanIntentKind.goal &&
            targetDate == null &&
            !noDate);
    if (stillMissing) {
      // Only consume short fragment replies; a full new sentence
      // with its own intent falls through to normal handling.
      final looksLikeFragment =
          amounts.isNotEmpty ||
          targetDate != null ||
          text.trim().split(RegExp(r'\s+')).length <= 6;
      if (!looksLikeFragment) return false;
      _askPlanClarification(completed, text);
      return true;
    }
    _pending = null;
    _persistPending();
    _autoAddPlanActions([completed], '');
    return true;
  }

  /// Auto-adds goal/budget/bill plans via the controller with a
  /// warm confirmation card. Duplicate budget category (and same
  /// goal/bill) upserts the existing record; Undo restores it.
  void _autoAddPlanActions(List<PlanIntent> plans, String sourceNote) {
    final controller = ref.read(appDataProvider.notifier);
    final currency = ref.read(appDataProvider).settings.currencyCode;
    final now = DateTime.now();
    final summary = <String>[];
    final goalIds = <String>[];
    final budgetIds = <String>[];
    final billIds = <String>[];
    final restores = <Map<String, dynamic>>[];
    String headline = tr('Done! 🎯');

    for (final plan in plans) {
      final data = ref.read(appDataProvider);
      switch (plan.kind) {
        case PlanIntentKind.goal:
          final existing = data.goals
              .where(
                (g) =>
                    g.status == GoalStatus.active &&
                    g.name.toLowerCase() == plan.name.toLowerCase(),
              )
              .firstOrNull;
          final goal = SavingsGoal(
            id: existing?.id ?? newId(),
            name: plan.name,
            targetMinor: plan.amountMinor,
            currentMinor: plan.currentMinor.clamp(0, plan.amountMinor),
            targetDate: plan.targetDate,
          );
          if (existing != null) {
            restores.add({'kind': 'goal', ...existing.toJson()});
          } else {
            goalIds.add(goal.id);
          }
          controller.upsertGoal(goal);
          final pace = Calc.goalMonthlyPace(goal, now);
          headline = trTemplate('Done! {name} goal created 🎯', {
            'name': plan.name,
          });
          final paceNote = plan.targetDate == null
              ? ''
              : trTemplate(' — by {date}', {
                      'date': formatDate(plan.targetDate!),
                    }) +
                    (pace == null
                        ? ''
                        : trTemplate(', save about {amount} every month', {
                            'amount': Money.format(pace, currency),
                          }));
          summary.add(
            trTemplate(
              '{name} goal: {target} target, {saved} saved{pace}. You can do it! 💪',
              {
                'name': plan.name,
                'target': Money.format(plan.amountMinor, currency),
                'saved': Money.format(goal.currentMinor, currency),
                'pace': paceNote,
              },
            ),
          );
        case PlanIntentKind.budget:
          final existing = data.budgets
              .where((b) => b.category == plan.category)
              .firstOrNull;
          final budget = Budget(
            id: existing?.id ?? newId(),
            category: plan.category,
            amountMinor: plan.amountMinor,
            rollover: existing?.rollover ?? false,
          );
          if (existing != null) {
            restores.add({'kind': 'budget', ...existing.toJson()});
          } else {
            budgetIds.add(budget.id);
          }
          controller.upsertBudget(budget);
          headline = existing == null
              ? tr('Done! Budget set ✅')
              : tr('Done! Budget updated ✅');
          summary.add(
            trTemplate(
              '{category} budget: {amount} every month. I will keep an eye on it, do not worry! 😊',
              {
                'category': tr(plan.category ?? 'Overall'),
                'amount': Money.format(plan.amountMinor, currency),
              },
            ),
          );
        case PlanIntentKind.bill:
          final today = DateTime(now.year, now.month, now.day);
          var due = plan.dueDate;
          if (due == null || due.isBefore(today)) {
            due = nextDueDate(due?.day ?? 1, now, cadence: plan.cadence);
          }
          final existing = data.bills
              .where(
                (b) =>
                    b.name.toLowerCase() == plan.name.toLowerCase() &&
                    b.cadence == plan.cadence &&
                    b.state == BillState.confirmed,
              )
              .firstOrNull;
          final bill = Bill(
            id: existing?.id ?? newId(),
            name: plan.name,
            amountMinor: plan.amountMinor,
            dueDate: due,
            cadence: plan.cadence,
          );
          if (existing != null) {
            restores.add({'kind': 'bill', ...existing.toJson()});
          } else {
            billIds.add(bill.id);
          }
          controller.upsertBill(bill);
          headline = tr('Done! Bill remembered 🧾');
          summary.add(
            trTemplate(
              '{name}: {amount} · {cadence} · next due date {date}. I will remind you on time!',
              {
                'name': plan.name,
                'amount': Money.format(plan.amountMinor, currency),
                'cadence': tr(plan.cadence).toLowerCase(),
                'date': formatDate(due),
              },
            ),
          );
      }
    }

    _addMessage(
      _ChatMessage(
        isUser: false,
        text: '$headline$sourceNote',
        addedSummary: summary,
        planGoalIds: goalIds,
        planBudgetIds: budgetIds,
        planBillIds: billIds,
        planRestores: restores,
      ),
    );
  }

  void _rememberPending(PartialIntent merged) {
    _pending = merged.isEmpty ? null : merged;
    _persistPending();
  }

  String _clarificationFor(PartialIntent merged, String? fromAi) {
    final person = merged.personName;
    if (person != null && merged.amountMinor == null) {
      return trTemplate(
        'How much did you take from {person}, friend? Write the amount, I am remembering it — nothing added yet. 😊',
        {'person': person},
      );
    }
    if (merged.amountMinor != null && person == null) {
      return tr(
        'Got the amount, thank you! Who was this with, or what was it spent on? Nothing added yet.',
      );
    }
    final clarification = fromAi?.trim() ?? '';
    return clarification.isNotEmpty
        ? clarification
        : tr(
            'I did not understand, friend — write it with an amount, e.g. "rashid se hazar manga", "aaj 2000 ka khana khaya" or "macbook ke liye plan bnao". Nothing added, do not worry.',
          );
  }

  /// Local parse that completes remembered fragments: tries the
  /// message alone, then merged raw text, then synthesizes a
  /// khata entry from a complete remembered intent.
  AiParseResult _localParseMerged(
    String text,
    PartialIntent merged,
    DateTime now,
  ) {
    // Plan cues route to plan handling before any transaction
    // parse, so a goal/budget/bill can never become an expense.
    final plan = parsePlanIntent(text, now);
    if (plan != null) {
      return AiParseResult(transactions: const [], planActions: [plan]);
    }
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
          merged.khataAction == 'received' ||
          merged.khataAction == 'commitment_receive';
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
            dueAt: merged.dueAt,
          ),
        ],
      );
    }
    return alone;
  }

  AiParseResult _localParse(String text, DateTime now) {
    final parsed = parseQuickAdd(text, now: now);
    if (parsed == null) {
      return AiParseResult(
        transactions: const [],
        clarification: tr(
          'I could not find a clear amount. Write it with an amount, e.g. "Ahmed se 5000 udhar liye hain" — nothing added.',
        ),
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
          dueAt: parsed.dueAt,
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
    final commitmentIds = <String>[];
    String? personId;

    for (final parsed in parsedList) {
      final data = ref.read(appDataProvider);
      final person = parsed.personName == null
          ? null
          : controller.khataPersonByName(parsed.personName!);
      final balance = person == null ? 0 : Calc.khataBalance(data, person.id);
      final kind = resolveKhataKind(parsed.khataAction, balance);
      if ((parsed.khataAction == 'commitment_pay' ||
              parsed.khataAction == 'commitment_receive') &&
          parsed.personName != null) {
        if (parsed.dueAt == null) {
          summary.add(
            parsed.khataAction == 'commitment_pay'
                ? trTemplate(
                    'When do you have to pay {name}, friend? Tell me the date (e.g. "30 dec") — nothing added yet.',
                    {'name': parsed.personName!},
                  )
                : trTemplate(
                    'When do you have to receive from {name}, friend? Tell me the date (e.g. "30 dec") — nothing added yet.',
                    {'name': parsed.personName!},
                  ),
          );
          continue;
        }
        final commitment = controller.addKhataCommitment(
          personName: parsed.personName!,
          direction: parsed.khataAction == 'commitment_pay'
              ? CommitmentDirection.pay
              : CommitmentDirection.receive,
          amountMinor: parsed.amountMinor,
          dueAt: parsed.dueAt!,
          note: parsed.note,
        );
        commitmentIds.add(commitment.id);
        personId = commitment.personId;
        final dateLabel = formatDate(parsed.dueAt!);
        summary.add(
          parsed.khataAction == 'commitment_pay'
              ? trTemplate(
                  'Noted, friend — on {date} you have to pay {name} {amount}, I will remind you. Balance is still: {balance}.',
                  {
                    'date': dateLabel,
                    'name': parsed.personName!,
                    'amount': Money.format(parsed.amountMinor, currency),
                    'balance': khataBalanceLabel(balance, currency),
                  },
                )
              : trTemplate(
                  'Noted, friend — on {date} you have to receive {amount} from {name}, I will remind you. Balance is still: {balance}.',
                  {
                    'date': dateLabel,
                    'name': parsed.personName!,
                    'amount': Money.format(parsed.amountMinor, currency),
                    'balance': khataBalanceLabel(balance, currency),
                  },
                ),
        );
      } else if (kind != null && parsed.personName != null) {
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
          dueAt: parsed.dueAt,
        );
        entryIds.add(entry.id);
        if (entry.transactionId != null) txIds.add(entry.transactionId!);
        personId = entry.personId;
        final newBalance = Calc.khataBalance(
          ref.read(appDataProvider),
          entry.personId,
        );
        final dueNote = parsed.dueAt == null
            ? ''
            : trTemplate(' · due {date} — I will remind you on time!', {
                'date': formatDate(parsed.dueAt!),
              });
        summary.add(
          trTemplate('{kind}: {amount} · {name} · now {balance}{due}', {
            'kind': tr(kind.label.split(' (').first),
            'amount': Money.format(parsed.amountMinor, currency),
            'name': parsed.personName!,
            'balance': khataBalanceLabel(newBalance, currency),
            'due': dueNote,
          }),
        );
      } else {
        // Phase 15 cash-only: everything lands in Cash. A named
        // wallet/bank ("easypaisa se 500 bheje") is kept in the
        // note, never turned into an account; a Gemini "transfer"
        // becomes money out (expense) since there is no second
        // account.
        final cashId = data.accounts.isEmpty ? '' : data.accounts.first.id;
        final via = parsed.accountName?.trim();
        final note = via == null || via.isEmpty || via.toLowerCase() == 'cash'
            ? parsed.note
            : (parsed.note.isEmpty ? 'via $via' : '${parsed.note} · via $via');
        final type = parsed.type == TxType.transfer
            ? TxType.expense
            : parsed.type;
        final transaction = Transaction(
          id: newId(),
          name: parsed.name,
          amountMinor: parsed.amountMinor,
          type: type,
          category: parsed.category == 'Transfer' ? 'Other' : parsed.category,
          accountId: cashId,
          date: parsed.date,
          note: note,
          source: 'ai_quick_add',
        );
        controller.addTransaction(transaction);
        txIds.add(transaction.id);
        summary.add(
          trTemplate('{type}: {amount} · {category} · {name}', {
            'type': tr(type.label),
            'amount': Money.format(parsed.amountMinor, currency),
            'category': tr(parsed.category),
            'name': parsed.name,
          }),
        );
      }
    }

    _addMessage(
      _ChatMessage(
        isUser: false,
        text: trTemplate('Done, friend! Added ✅{note}', {'note': sourceNote}),
        addedSummary: summary,
        transactionIds: txIds,
        khataEntryIds: entryIds,
        khataPersonId: personId,
        commitmentIds: commitmentIds,
      ),
    );
  }

  void _handleCommittee(CommitteeIntent intent, String text) {
    final controller = ref.read(appDataProvider.notifier);
    final data = ref.read(appDataProvider);
    final currency = data.settings.currencyCode;
    if (intent.isPayment) {
      if (data.committees.isEmpty) {
        _addMessage(
          _ChatMessage(
            isUser: false,
            text: tr(
              'Friend, there is no committee record yet. Create a committee first — from the menu (☰), or write "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai". Nothing added.',
            ),
          ),
        );
        return;
      }
      final committee = data.committees.first;
      final next = Calc.committeeNextMonth(data, committee);
      if (next == null) {
        _addMessage(
          _ChatMessage(
            isUser: false,
            text: trTemplate('All instalments of {name} are paid, friend! 🎉', {
              'name': committee.name,
            }),
          ),
        );
        return;
      }
      final payment = controller.markCommitteePayment(
        committee.id,
        monthIndex: next,
        kind: CommitteePaymentKind.instalment,
      );
      final paid = Calc.committeePaidCount(
        ref.read(appDataProvider),
        committee.id,
      );
      _addMessage(
        _ChatMessage(
          isUser: false,
          text: tr('Done, friend! Committee instalment noted ✅'),
          addedSummary: [
            trTemplate(
              '{name} month {month} instalment: {amount} · {paid}/{members} instalments done. You will get the pot {pot} in month {turn}.',
              {
                'name': committee.name,
                'month': '$next',
                'amount': Money.format(committee.installmentMinor, currency),
                'paid': '$paid',
                'members': '${committee.members}',
                'pot': Money.format(committee.potMinor, currency),
                'turn': '${committee.myTurn}',
              },
            ),
          ],
          committeePaymentIds: payment == null ? const [] : [payment.id],
          transactionIds: payment?.transactionId == null
              ? const []
              : [payment!.transactionId!],
        ),
      );
      return;
    }
    if (!intent.isCompleteCreate) {
      _addMessage(
        _ChatMessage(
          isUser: false,
          text: tr(
            'I will create the committee, friend! How many members are there and what is the monthly instalment? E.g. "committee shuru ki hai 10 banday hain har mahine 5000 meri bari 6th month hai". Nothing added yet.',
          ),
        ),
      );
      return;
    }
    final now = DateTime.now();
    final committee = Committee(
      id: newId(),
      name: 'Committee ${data.committees.length + 1}',
      members: intent.members!,
      installmentMinor: intent.installmentMinor!,
      startDate: DateTime(now.year, now.month),
      paymentDay: now.day,
      myTurn: (intent.myTurn ?? 1).clamp(1, intent.members!),
    );
    controller.upsertCommittee(committee);
    _addMessage(
      _ChatMessage(
        isUser: false,
        text: tr('Done, friend! Committee created 🎉'),
        addedSummary: [
          trTemplate(
            '{members} members · {instalment} every month · pot {pot} · your turn month {turn} ({date}). I will remind you before every instalment!',
            {
              'members': '${committee.members}',
              'instalment': Money.format(committee.installmentMinor, currency),
              'pot': Money.format(committee.potMinor, currency),
              'turn': '${committee.myTurn}',
              'date': formatDate(committee.turnDate),
            },
          ),
        ],
        committeeIds: [committee.id],
      ),
    );
  }

  Future<void> _advanceZakat(String text, AppData data, DateTime now) async {
    var (next, reply) = advanceZakatChat(_pendingZakat!, text, data);
    // Phase 15: when the flow reaches "rate bata dein", fetch
    // today's rate ourselves instead of asking the lazy user.
    // Manual entry remains if fetch fails (offline/stale handled
    // in the service; stale cache is date-labelled in the reply).
    if (next.step == ZakatChatStep.goldRate ||
        next.step == ZakatChatStep.silverRate) {
      _addMessage(
        _ChatMessage(
          isUser: false,
          text: tr(
            'You do not need to tell me the rate, friend, I will fetch today\'s rate myself… ✨',
          ),
        ),
      );
      final rates = await MetalRateService().todayRates();
      if (!mounted) return;
      if (rates != null) {
        next = applyFetchedRates(next, rates);
        reply = '';
      } else {
        reply = trTemplate(
          'Friend, the rate could not be fetched from the internet just now and I never invent a rate. {reply}',
          {'reply': reply},
        );
      }
    }
    if (next.step != ZakatChatStep.done) {
      _pendingZakat = next;
      _persistPending();
      _addMessage(_ChatMessage(isUser: false, text: reply));
      return;
    }
    _pendingZakat = null;
    _persistPending();
    if (reply.isNotEmpty) {
      // Cancelled mid-flow: nothing saved.
      _addMessage(_ChatMessage(isUser: false, text: reply));
      return;
    }
    final computed = computeZakatFromChat(next, data, now);
    ref.read(appDataProvider.notifier).upsertZakatRecord(computed.record);
    _addMessage(
      _ChatMessage(
        isUser: false,
        text: computed.reply,
        addedSummary: [
          trTemplate('Zakat calculation saved: {amount} zakat', {
            'amount': Money.format(
              computed.result.zakatMinor,
              data.settings.currencyCode,
            ),
          }),
        ],
        zakatRecordIds: [computed.record.id],
      ),
    );
  }

  Future<void> _answerQuestion(String text, AppData data, DateTime now) async {
    final ai = ref.read(aiServiceProvider);
    if (!ai.isConfigured) {
      final answer = const LocalAiAssistantService().answer(text, data, now);
      _addMessage(
        _ChatMessage(
          isUser: false,
          text: trTemplate(
            '{text}\n({label} · on-device answer; sign in for full AI)',
            {'text': answer.text, 'label': answer.dateRangeLabel},
          ),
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
          text: trTemplate('{error}\n\nOn-device answer: {text}', {
            'error': e.message,
            'text': local.text,
          }),
        ),
      );
    }
  }

  void _undo(_ChatMessage message) {
    final controller = ref.read(appDataProvider.notifier);
    for (final id in message.planGoalIds) {
      controller.deleteGoal(id);
    }
    for (final id in message.planBudgetIds) {
      controller.deleteBudget(id);
    }
    for (final id in message.planBillIds) {
      controller.deleteBill(id);
    }
    // Records replaced by an upsert come back as they were.
    for (final restore in message.planRestores) {
      switch (restore['kind']) {
        case 'goal':
          controller.upsertGoal(SavingsGoal.fromJson(restore));
        case 'budget':
          controller.upsertBudget(Budget.fromJson(restore));
        case 'bill':
          controller.upsertBill(Bill.fromJson(restore));
      }
    }
    for (final entryId in message.khataEntryIds) {
      controller.deleteKhataEntry(entryId);
    }
    for (final id in message.commitmentIds) {
      controller.deleteKhataCommitment(id);
    }
    for (final id in message.committeePaymentIds) {
      controller.deleteCommitteePayment(id);
    }
    for (final id in message.committeeIds) {
      controller.deleteCommittee(id);
    }
    for (final id in message.zakatRecordIds) {
      controller.deleteZakatRecord(id);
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
    if (message.committeeIds.isNotEmpty ||
        message.committeePaymentIds.isNotEmpty) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            tr('Menu (☰) → Committee / BC se edit kar lein, dost!'),
          ),
        ),
      );
    } else if (message.planGoalIds.isNotEmpty ||
        message.planBudgetIds.isNotEmpty ||
        message.planBillIds.isNotEmpty ||
        message.planRestores.isNotEmpty) {
      // Goals/budgets/bills are edited in the Plan tab; pop back
      // there with a note instead of a second editor in chat.
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            tr(
              'Menu (☰) → Plan mein ja kar goal/budget/bill edit kar lein, dost!',
            ),
          ),
        ),
      );
    } else if (message.khataPersonId != null) {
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
      // Composer rides the keyboard; list shrinks above it.
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(tr('AI assistant')),
            Text(
              ai.isConfigured
                  ? tr('AI · not a financial adviser')
                  : tr('On-device · not a financial adviser'),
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
            itemBuilder: (_) => [
              PopupMenuItem(value: 'clear', child: Text(tr('Clear chat'))),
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
              tr(
                'This AI is not a financial adviser, it only helps you. Sending a message adds the entry at once — Undo/Edit is on the card.',
              ),
              style: context.text.bodySmall,
            ),
          ),
          // Phase 17: guest mode — on-device parser still works,
          // full AI needs sign-in (server proxy verifies JWT).
          if (!ai.isConfigured)
            Container(
              key: const ValueKey('ai_guest_banner'),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              color: context.accent.withValues(alpha: 0.10),
              child: Row(
                children: [
                  Icon(Icons.lock_outline, size: 18, color: context.accent),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      tr(
                        'You are in guest mode, friend — entries still add on-device. Sign in from Profile for full AI.',
                      ),
                      style: context.text.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: !_loaded
                ? ListView(
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    children: const [
                      SkeletonBlock(height: 44, width: 220, radius: 16),
                      SizedBox(height: AppSpacing.md),
                      SkeletonBlock(height: 44, width: 170, radius: 16),
                      SizedBox(height: AppSpacing.md),
                      SkeletonBlock(height: 64, width: 260, radius: 16),
                    ],
                  )
                : _messages.isEmpty
                ? _EmptyChat(
                    onExample: (example) {
                      _inputController.text = example;
                      _inputController.selection = TextSelection.collapsed(
                        offset: example.length,
                      );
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
                    tooltip: _listening ? tr('Stop') : tr('Speak'),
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
                        hintText: tr('Message…'),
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
                    tooltip: tr('Send'),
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
              tr(
                'Bol kar ya likh kar entry add karein, ya apne records ke baare mein poochhein.',
              ),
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
                for (final example in [
                  tr('I borrowed 5000 from Ahmed today'),
                  tr('Make a plan for a MacBook'),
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
            Text(tr('AI likh raha hai…'), style: context.text.bodySmall),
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
                      // Phase 17: drawn success check (reduced
                      // motion shows it complete at once).
                      if (message.undone)
                        Icon(
                          Icons.undo_outlined,
                          size: 16,
                          color: context.secondaryText,
                        )
                      else
                        const SuccessCheck(size: 16),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          message.undone
                              ? trTemplate('{line} (undone)', {'line': line})
                              : line,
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
                      label: Text(tr('Undo')),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 16),
                      label: Text(tr('Edit')),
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
