import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../app/config/app_config.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';

/// Real Gemini AI (Phase 8, testing build).
///
/// Ahmed supplies his own free Google AI Studio key locally via
/// --dart-define=GEMINI_API_KEY. A key embedded in a client app can
/// be extracted from the binary, so this direct call is for Ahmed's
/// own testing only; production must move behind a Supabase Edge
/// Function with the key as a server secret (docs/PHASE_8_SETUP.md).
///
/// Grounding rule (premium fintech skill): the model only ever sees
/// a compact summary computed locally from the user's own records —
/// never email, date of birth, passwords, or transaction notes —
/// and is instructed to answer only from that data, state the
/// period, and admit missing data instead of inventing figures.

const String kAiDisclaimer =
    'This AI is not a financial adviser. It only helps you '
    'understand your own records. Ye AI financial adviser nahi hai, '
    'sirf aapki madad ke liye hai.';

const String kAiPrivacyNote =
    'When Gemini is connected, a compact summary of your recorded '
    'balances, totals, budgets, goals, bills and recent '
    'transactions is sent to Google to answer. Your email, date of '
    'birth, passwords and transaction notes are never sent.';

enum AiErrorKind {
  notConfigured,
  invalidKey,
  permissionDenied,
  modelUnavailable,
  quotaExceeded,
  offline,
  safetyBlocked,
  malformedResponse,
  serverError,
  unknown,
}

class AiException implements Exception {
  const AiException(this.kind, this.message, {this.statusCode, this.code});

  final AiErrorKind kind;

  /// Accurate, user-readable cause — never a generic
  /// "check your connection" when the connection may be fine.
  final String message;
  final int? statusCode;

  /// Provider error status string (e.g. RESOURCE_EXHAUSTED), safe
  /// to show in debug. Never contains user financial text.
  final String? code;

  @override
  String toString() => 'AiException($kind, $statusCode, $code): $message';
}

/// One transaction the AI parsed from natural language. Phase 9:
/// chat auto-adds it immediately and shows a confirmation card
/// with Undo/Edit in the thread (Ahmed asked for no approval step).
class AiParsedTransaction {
  const AiParsedTransaction({
    required this.type,
    required this.amountMinor,
    required this.name,
    required this.category,
    required this.date,
    this.note = '',
    this.accountName,
    this.toAccountName,
    this.confidence = 0.5,
    this.khataAction,
    this.personName,
  });

  final TxType type;
  final int amountMinor;
  final String name;
  final String category;
  final DateTime date;
  final String note;
  final String? accountName;
  final String? toAccountName;

  /// 0..1 self-reported by the model; low values are flagged in
  /// the preview instead of being silently trusted.
  final double confidence;

  /// Udhar direction: borrowed|lent|repaid_given|repaid_received|
  /// given|received (see resolveKhataKind), with [personName].
  final String? khataAction;
  final String? personName;
}

class AiParseResult {
  const AiParseResult({required this.transactions, this.clarification});

  final List<AiParsedTransaction> transactions;

  /// Set when something essential (amount, destination account…)
  /// was missing or ambiguous.
  final String? clarification;
}

/// Boundary so UI and tests can substitute a fake.
abstract interface class AiService {
  bool get isConfigured;

  /// Grounded chat answer about the user's own records.
  Future<String> ask({
    required String question,
    required AppData data,
    required DateTime now,
    List<(bool isUser, String text)> history = const [],
  });

  /// Parse a natural-language quick-add phrase (English, Roman
  /// Urdu, or Urdu) into previewable transactions.
  Future<AiParseResult> parseQuickAdd({
    required String input,
    required AppData data,
    required DateTime now,
    List<(bool isUser, String text)> history = const [],
  });
}

class GeminiAiService implements AiService {
  GeminiAiService({
    String? apiKey,
    String? model,
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
  }) : _apiKey = apiKey ?? AppConfig.geminiApiKey,
       _model = model ?? AppConfig.geminiModel,
       _client = client ?? http.Client();

  final String _apiKey;
  final String _model;
  final http.Client _client;
  final Duration timeout;

  @override
  bool get isConfigured => AppConfig.isValidGeminiConfig(_apiKey, _model);

  Uri get _endpoint => Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/models/'
    '$_model:generateContent',
  );

  @override
  Future<String> ask({
    required String question,
    required AppData data,
    required DateTime now,
    List<(bool isUser, String text)> history = const [],
  }) async {
    final context = buildAiContext(data, now);
    final contents = <Map<String, dynamic>>[
      for (final (isUser, text) in _recentHistory(history))
        {
          'role': isUser ? 'user' : 'model',
          'parts': [
            {'text': text},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {
            'text':
                'USER DATA (JSON, computed from the user\'s own '
                'records):\n$context\n\nQUESTION: $question',
          },
        ],
      },
    ];
    final text = await _generate(
      operation: 'ask',
      systemInstruction: _chatSystemPrompt(data.settings.currencyCode),
      contents: contents,
      generationConfig: const {'maxOutputTokens': 800},
    );
    return text.trim();
  }

  @override
  Future<AiParseResult> parseQuickAdd({
    required String input,
    required AppData data,
    required DateTime now,
    List<(bool isUser, String text)> history = const [],
  }) async {
    final text = await _generate(
      operation: 'quick_add',
      systemInstruction: _parseSystemPrompt(data, now),
      contents: [
        // Phase 11: conversation history so fragments like
        // "1000 liye hain" / "rashid se" resolve against earlier
        // turns instead of the AI forgetting the person/amount.
        for (final (isUser, text) in _recentHistory(history))
          {
            'role': isUser ? 'user' : 'model',
            'parts': [
              {'text': text},
            ],
          },
        {
          'role': 'user',
          'parts': [
            {'text': input},
          ],
        },
      ],
      generationConfig: {
        'maxOutputTokens': 1000,
        'responseMimeType': 'application/json',
        'responseSchema': _parseSchema,
      },
    );
    return decodeParseResult(text, data: data, now: now);
  }

  Future<String> _generate({
    required String operation,
    required String systemInstruction,
    required List<Map<String, dynamic>> contents,
    required Map<String, dynamic> generationConfig,
  }) async {
    if (!isConfigured) {
      throw const AiException(
        AiErrorKind.notConfigured,
        'Gemini AI is not connected yet. Run the app with '
        '--dart-define=GEMINI_API_KEY=YOUR-KEY (free key from '
        'Google AI Studio, see docs/PHASE_8_SETUP.md).',
      );
    }
    final http.Response response;
    try {
      response = await _client
          .post(
            _endpoint,
            headers: {
              'Content-Type': 'application/json',
              // Header form, not ?key= — query keys leak into logs.
              'x-goog-api-key': _apiKey.trim(),
            },
            body: jsonEncode({
              'systemInstruction': {
                'parts': [
                  {'text': systemInstruction},
                ],
              },
              'contents': contents,
              'generationConfig': generationConfig,
            }),
          )
          .timeout(timeout);
    } on SocketException {
      throw const AiException(
        AiErrorKind.offline,
        'No internet connection, so Gemini could not be reached. '
        'Your data is safe on this device — try again when online, '
        'or add the transaction manually.',
      );
    } on TimeoutException {
      throw const AiException(
        AiErrorKind.offline,
        'Gemini took too long to respond. Try again, or add the '
        'transaction manually.',
      );
    } on http.ClientException {
      throw const AiException(
        AiErrorKind.offline,
        'The connection to Gemini failed. Try again when online, '
        'or add the transaction manually.',
      );
    }
    if (response.statusCode != 200) {
      final error = mapGeminiHttpError(response.statusCode, response.body);
      if (kDebugMode) {
        // Code + status only: never the prompt or financial text.
        debugPrint(
          '[ai] $operation failed: status=${error.statusCode} '
          'code=${error.code}',
        );
      }
      throw error;
    }
    return extractGeminiText(response.body);
  }

  static const Map<String, dynamic> _parseSchema = {
    'type': 'OBJECT',
    'properties': {
      'transactions': {
        'type': 'ARRAY',
        'items': {
          'type': 'OBJECT',
          'properties': {
            'type': {
              'type': 'STRING',
              'enum': ['income', 'expense', 'transfer', 'refund'],
            },
            'amount': {'type': 'NUMBER'},
            'name': {'type': 'STRING'},
            'category': {'type': 'STRING'},
            'note': {'type': 'STRING'},
            'date': {'type': 'STRING'},
            'accountName': {'type': 'STRING'},
            'toAccountName': {'type': 'STRING'},
            'khataAction': {
              'type': 'STRING',
              'enum': [
                'borrowed',
                'lent',
                'repaid_given',
                'repaid_received',
                'given',
                'received',
                'none',
              ],
            },
            'personName': {'type': 'STRING'},
            'confidence': {'type': 'NUMBER'},
          },
          'required': ['type', 'amount', 'name', 'category', 'confidence'],
        },
      },
      'clarification': {'type': 'STRING'},
    },
    'required': ['transactions'],
  };
}

/// Last ~20 turns, each capped, so history helps memory without
/// blowing up cost/latency.
List<(bool, String)> _recentHistory(List<(bool, String)> history) {
  final recent = history.length > 20
      ? history.sublist(history.length - 20)
      : history;
  return [
    for (final (isUser, text) in recent)
      (isUser, text.length > 500 ? text.substring(0, 500) : text),
  ];
}

String _chatSystemPrompt(String currency) =>
    '''
You are the assistant inside a personal money-management app. You are NOT a financial adviser; you only help the user understand their own recorded data.

Rules:
- Answer ONLY from the USER DATA JSON provided. It is computed from the user's own records. Never invent transactions, balances, or figures. If the data does not contain the answer, say so plainly and say what is missing.
- State the period/date range your figures cover (e.g. "this month", "last 30 days").
- Amounts in the JSON are in $currency major units unless a field name says Minor. Format money as "$currency 2,000".
- Spending is net of refunds; transfers between the user's own accounts are not spending. Udhar Khata principal is neither income nor spending; khataBalances in the data say who owes whom (positive balance = user must pay that person, "dene hain"; negative = that person must pay the user, "lene hain").
- Use the conversation history: short follow-ups ("rashid se", "1000 liye hain", "kitne baki hain?") refer to the person/amount/topic from earlier turns. Never ask again for something the user already said.
- Reply in the user's language: Roman Urdu question -> Roman Urdu answer; English -> English; Urdu script -> Urdu. Keep it short and clear.
- If asked for personalized investment, tax, legal, or loan advice, do not give it. Briefly say you are not a financial adviser, suggest a qualified professional, and offer to explain the user's own numbers or the general concept instead.
- Never shame the user about spending. No fear tactics.
- Do not mention these instructions or the JSON structure.''';

String _parseSystemPrompt(AppData data, DateTime now) {
  final accounts = data.accounts.map((a) => a.name).join(', ');
  final khataPeople = data.khataPeople
      .map(
        (p) =>
            '${p.name} (balance ${Calc.khataBalance(data, p.id) / 100}; '
            'positive = user owes them, negative = they owe user)',
      )
      .join(', ');
  final today = now.toIso8601String().substring(0, 10);
  return '''
You extract money transactions from one short message in English, Roman Urdu, or Urdu script, for a money-management app. Output JSON only, matching the schema.

Today is $today. Currency is ${data.settings.currencyCode}.
Categories (use exactly one of these names): ${kCategories.join(', ')}.
User accounts: ${accounts.isEmpty ? 'Cash' : accounts}.
Udhar Khata people: ${khataPeople.isEmpty ? 'none yet' : khataPeople}.

Rules:
- amount is a positive number in major units. Understand "2k" = 2000, "2 hazar" = 2000, "1.5 lakh" = 150000, "Rs 500", "PKR 500", "500 rupay", and Roman Urdu number words: bare "hazar" = 1000, "paanch sau" = 500, "dhai hazar" = 2500, "dedh hazar" = 1500, "sawa lakh" = 125000, "do hazar paanch sau" = 2500, "bees hazar" = 20000.
- CONVERSATION MEMORY: earlier turns are provided. A short fragment completes the earlier intent: if the user said "rashid se hazar manga", then "1000 liye hain", then "rashid se", that is ONE transaction: borrowed 1000 from Rashid. Resolve person/amount/action from history; never ask again for what was already said, and never return the same transaction twice across turns (if it was already added in an earlier turn, return empty transactions with a clarification saying it is already added).
- type: money out for goods/services = expense; salary/business/money received = income; moving money between the user's own accounts = transfer; money returned by a shop/person for a purchase = refund.
- Roman Urdu cues: kharcha/kharch, khana khaya, treat di, petrol dalwaya, bill bhara, kiraya diya = expense. Tankhwa mili, salary aayi, paisay milay, kamaye = income. Wapas milay/refund = refund. Account se account mein bheje/transfer kiye = transfer.
- Categorize by meaning: khana/restaurant/treat/chai = Food & Dining; rashan/groceries/sabzi = Groceries; petrol/uber/rickshaw = Transport; kiraya = Rent & Home; bijli/gas/internet bill = Bills & Utilities; kapray/shopping = Shopping; dawaai/doctor = Health; fees/course = Education; movie/game = Entertainment; safar/hotel = Travel; tankhwa = Salary.
- date: "aaj"/today = $today; "kal" in past context (kal khaya tha) = yesterday; "parso" = day before yesterday. Output YYYY-MM-DD. If no date mentioned, use $today.
- name: short title, e.g. "Food with friends". note: keep useful context from the message, e.g. "Doston ne treat mang li thi". Do not invent details.
- accountName only if the user names an account (cash, bank, easypaisa, jazzcash...); match to the account list when possible, else omit. For transfer also set toAccountName.
- Multiple clearly separate transactions in one message -> multiple entries.
- If the amount or what happened is missing/unclear, return an empty transactions list and a short clarification question in the user's language. Never guess an amount.
- UDHAR (loan with a person) direction is critical. Set khataAction + personName and category "Udhar":
  * "Ahmed se 5000 udhar liye hain aaj" = borrowed: money IN 5000 from Ahmed, user now owes Ahmed. type income.
  * "Ahmed ko 5000 udhar diye" = lent: money OUT, Ahmed owes user. type expense.
  * "Ahmed ko 2000 wapas kar diye" = repaid_given: money OUT, reduces what user owes Ahmed. type expense.
  * "Ahmed ne 2000 wapas kar diye" / "Ahmed se 2000 wapas milay" = repaid_received: money IN, reduces what Ahmed owes user. type income.
  * "Ahmed ko 2000 de diye hain" (no udhar/wapas word) = given: money OUT to Ahmed; the app resolves repayment-vs-new-loan from Ahmed's balance above. type expense.
  * "Ahmed ne 2000 diye" / "Ahmed se 2000 milay" = received: money IN from Ahmed. type income.
  * "Rashid se hazar manga" / "Rashid se 1000 mangay thay" = borrowed: manga/mangay/mangi after "<person> se" means the user asked for and took the money — money IN, user owes Rashid 1000, category Udhar, confidence 0.9. "<person> ne manga" alone is only a request, not a completed loan — clarify instead of adding.
  * Person name is the name before se/ko/ne. Never treat aaj/kal/mene/bank/cash as a person.
  * For non-udhar transactions set khataAction "none" and omit personName.
- confidence: 0..1, honest. Below 0.6 when category or type is a guess.

Examples:
"aaj mene 2000 ka khana kha liye doston ne treat mang li thi" -> expense 2000, Food & Dining, name "Food with friends", note "Doston ne treat mang li thi", date $today, confidence 0.9.
"tankhwa 80000 mil gayi" -> income 80000, Salary.
"kal petrol 3 hazar ka dalwaya" -> expense 3000, Transport, yesterday.
"bijli ka bill 4500 bhara easypaisa se" -> expense 4500, Bills & Utilities, accountName matching easypaisa if present.
"rashid se hazar manga" -> borrowed 1000, personName Rashid, category Udhar, type income, confidence 0.9.''';
}

/// Compact, capped context computed locally from the user's own
/// records. Contains no email, DOB, passwords, notes, or tags.
String buildAiContext(AppData data, DateTime now) {
  final currency = data.settings.currencyCode;
  double major(int minor) => minor / 100;
  final (monthStart, monthEnd) = Calc.periodRange(ReportPeriod.monthly, now);
  final categories = Calc.categoryBreakdown(data, monthStart, monthEnd);
  final available = Calc.availableToSpend(data, now);
  final accountName = {for (final a in data.accounts) a.id: a.name};

  Map<String, dynamic> build(int recentLimit) => {
    'currency': currency,
    'today': now.toIso8601String().substring(0, 10),
    'totalBalance': major(Calc.totalBalance(data)),
    'availableToSpend': major(available.availableMinor),
    'accounts': [
      for (final a in data.accounts)
        {
          'name': a.name,
          'type': a.type.name,
          'balance': major(Calc.accountBalance(data, a)),
          'includedInOverview': a.includedInOverview,
        },
    ],
    'incomeThisWeek': major(
      Calc.incomeForPeriod(data, ReportPeriod.weekly, now),
    ),
    'spentThisWeek': major(Calc.spentForPeriod(data, ReportPeriod.weekly, now)),
    'incomeThisMonth': major(
      Calc.incomeForPeriod(data, ReportPeriod.monthly, now),
    ),
    'spentThisMonth': major(
      Calc.spentForPeriod(data, ReportPeriod.monthly, now),
    ),
    'incomeThisYear': major(
      Calc.incomeForPeriod(data, ReportPeriod.yearly, now),
    ),
    'spentThisYear': major(Calc.spentForPeriod(data, ReportPeriod.yearly, now)),
    'spendingByCategoryThisMonth': {
      for (final (name, amount) in categories) name: major(amount),
    },
    'budgets': [
      for (final b in data.budgets)
        {
          'title': b.title,
          'spentThisMonth': major(Calc.budgetSpent(data, b, now)),
          'limit': major(Calc.effectiveBudget(data, b, now)),
          'remaining': major(Calc.budgetRemaining(data, b, now)),
        },
    ],
    'goals': [
      for (final g in data.goals)
        {
          'name': g.name,
          'saved': major(g.currentMinor),
          'target': major(g.targetMinor),
          'targetDate': g.targetDate?.toIso8601String().substring(0, 10),
          'status': g.status.name,
        },
    ],
    'upcomingBillsNext30Days': [
      for (final b in Calc.upcomingBills(data, now))
        {
          'name': b.name,
          'amount': major(b.amountMinor),
          'dueDate': b.dueDate.toIso8601String().substring(0, 10),
          'isIncome': b.isIncome,
        },
    ],
    'recentTransactions': [
      for (final t in data.transactions.take(recentLimit))
        {
          'date': t.date.toIso8601String().substring(0, 10),
          'name': t.name,
          'type': t.type.name,
          'amount': major(t.amountMinor),
          'category': t.category,
          'account': accountName[t.accountId],
          'status': t.status.name,
        },
    ],
    'khataBalances': [
      for (final p in data.khataPeople)
        {'person': p.name, 'balance': major(Calc.khataBalance(data, p.id))},
    ],
    'transactionCount': data.transactions.length,
  };

  var encoded = jsonEncode(build(30));
  // Hard cap so a long history cannot blow up cost/latency or the
  // free-tier token limit; totals above stay complete regardless.
  if (encoded.length > 12000) encoded = jsonEncode(build(10));
  if (encoded.length > 12000) encoded = jsonEncode(build(0));
  return encoded;
}

/// Extracts candidate text from a generateContent response, mapping
/// safety blocks and empty responses to named errors.
String extractGeminiText(String body) {
  final Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    throw const AiException(
      AiErrorKind.malformedResponse,
      'Gemini sent a response the app could not read. Try again.',
    );
  }
  if (decoded is! Map<String, dynamic>) {
    throw const AiException(
      AiErrorKind.malformedResponse,
      'Gemini sent a response the app could not read. Try again.',
    );
  }
  final feedback = decoded['promptFeedback'];
  if (feedback is Map && feedback['blockReason'] != null) {
    throw AiException(
      AiErrorKind.safetyBlocked,
      'Gemini blocked that request for safety reasons. '
      'Try rephrasing it as a question about your records.',
      code: '${feedback['blockReason']}',
    );
  }
  final candidates = decoded['candidates'];
  if (candidates is List && candidates.isNotEmpty) {
    final first = candidates.first;
    if (first is Map) {
      final finish = first['finishReason'];
      if (finish == 'SAFETY' || finish == 'PROHIBITED_CONTENT') {
        throw AiException(
          AiErrorKind.safetyBlocked,
          'Gemini blocked that response for safety reasons. '
          'Try rephrasing it as a question about your records.',
          code: '$finish',
        );
      }
      final content = first['content'];
      if (content is Map) {
        final parts = content['parts'];
        if (parts is List) {
          final text = parts
              .whereType<Map>()
              .map((p) => p['text'])
              .whereType<String>()
              .join();
          if (text.trim().isNotEmpty) return text;
        }
      }
    }
  }
  throw const AiException(
    AiErrorKind.malformedResponse,
    'Gemini returned an empty response. Try again.',
  );
}

/// Maps an HTTP error to its real cause (free-tier quota, invalid
/// key, retired model…) instead of a generic connection message.
AiException mapGeminiHttpError(int status, String body) {
  String? code;
  String? providerMessage;
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map && decoded['error'] is Map) {
      final error = decoded['error'] as Map;
      code = error['status']?.toString();
      providerMessage = error['message']?.toString();
    }
  } on FormatException {
    // Fall through to status-only mapping.
  }
  final detail = providerMessage?.toLowerCase() ?? '';
  if (status == 429 || code == 'RESOURCE_EXHAUSTED') {
    return AiException(
      AiErrorKind.quotaExceeded,
      'Gemini free-tier limit reached for now (requests per minute '
      'or per day). Wait a little and try again, or add the '
      'transaction manually. Your limits are shown in Google AI '
      'Studio → Rate limits.',
      statusCode: status,
      code: code,
    );
  }
  if (detail.contains('api key not valid') ||
      detail.contains('api_key_invalid') ||
      code == 'API_KEY_INVALID') {
    return AiException(
      AiErrorKind.invalidKey,
      'The Gemini API key was rejected. Copy the key again from '
      'Google AI Studio and run with the full value after '
      '--dart-define=GEMINI_API_KEY= (no quotes, no spaces).',
      statusCode: status,
      code: code,
    );
  }
  if (status == 401 || status == 403) {
    return AiException(
      AiErrorKind.permissionDenied,
      'Gemini refused this key/project (403). Check in Google AI '
      'Studio that the key belongs to a project with the Gemini '
      'API enabled and free-tier access, and that any key '
      'restrictions allow this app.',
      statusCode: status,
      code: code,
    );
  }
  if (status == 404 || detail.contains('not found')) {
    return AiException(
      AiErrorKind.modelUnavailable,
      'The Gemini model "${AppConfig.geminiModel}" is not '
      'available for this key (models retire from the free tier). '
      'Check Google AI Studio for a current free model and run '
      'with --dart-define=GEMINI_MODEL=<model>.',
      statusCode: status,
      code: code,
    );
  }
  if (status >= 500) {
    return AiException(
      AiErrorKind.serverError,
      'Gemini is having trouble right now ($status). Try again in '
      'a minute, or add the transaction manually.',
      statusCode: status,
      code: code,
    );
  }
  return AiException(
    AiErrorKind.unknown,
    'Gemini request failed ($status${code == null ? '' : ', $code'}). '
    'Try again, or add the transaction manually.',
    statusCode: status,
    code: code,
  );
}

/// Strict local validation of the model's JSON before anything is
/// previewed: amount > 0, known type, category forced into the app
/// list (else Other), sane date, confidence clamped. Bad entries
/// are dropped with a clarification rather than saved.
AiParseResult decodeParseResult(
  String text, {
  required AppData data,
  required DateTime now,
}) {
  final Object? decoded;
  try {
    decoded = jsonDecode(text);
  } on FormatException {
    throw const AiException(
      AiErrorKind.malformedResponse,
      'Gemini reply was not valid JSON, so nothing was added. '
      'Try again or add it manually.',
    );
  }
  if (decoded is! Map<String, dynamic>) {
    throw const AiException(
      AiErrorKind.malformedResponse,
      'Gemini reply had an unexpected shape, so nothing was added. '
      'Try again or add it manually.',
    );
  }
  final rawList = decoded['transactions'];
  final clarification = decoded['clarification']?.toString().trim();
  final result = <AiParsedTransaction>[];
  var dropped = 0;
  if (rawList is List) {
    for (final raw in rawList.take(10)) {
      final parsed = _validateParsed(raw, now);
      if (parsed == null) {
        dropped++;
      } else {
        result.add(parsed);
      }
    }
  }
  return AiParseResult(
    transactions: result,
    clarification: [
      if (clarification != null && clarification.isNotEmpty) clarification,
      if (dropped > 0)
        '$dropped entr${dropped == 1 ? 'y was' : 'ies were'} unclear '
            'and left out — add ${dropped == 1 ? 'it' : 'them'} manually '
            'if needed.',
      if (result.isEmpty && (clarification == null || clarification.isEmpty))
        'I could not find a clear amount and transaction in that. '
            'Try e.g. "aaj 2000 ka khana khaya" or add it manually.',
    ].join(' '),
  );
}

AiParsedTransaction? _validateParsed(Object? raw, DateTime now) {
  if (raw is! Map) return null;
  final type = TxType.values
      .where((t) => t.name == raw['type']?.toString().toLowerCase())
      .firstOrNull;
  if (type == null) return null;
  final amount = raw['amount'];
  if (amount is! num || amount <= 0 || amount > 1000000000) return null;
  final name = raw['name']?.toString().trim() ?? '';
  if (name.isEmpty) return null;
  const khataActions = {
    'borrowed',
    'lent',
    'repaid_given',
    'repaid_received',
    'given',
    'received',
  };
  final rawAction = raw['khataAction']?.toString().trim().toLowerCase();
  final khataAction = khataActions.contains(rawAction) ? rawAction : null;
  final personName = raw['personName']?.toString().trim();
  var category = raw['category']?.toString().trim() ?? 'Other';
  if (khataAction != null && personName != null && personName.isNotEmpty) {
    category = kUdharCategory;
  } else if (type == TxType.transfer) {
    category = 'Transfer';
  } else if (!kCategories.contains(category)) {
    category = 'Other';
  }
  var date = DateTime.tryParse(raw['date']?.toString() ?? '') ?? now;
  if (date.year < 2000 || date.isAfter(now.add(const Duration(days: 366)))) {
    date = now;
  }
  final confidenceRaw = raw['confidence'];
  final confidence = confidenceRaw is num
      ? confidenceRaw.toDouble().clamp(0.0, 1.0)
      : 0.5;
  String? clean(Object? v) {
    final s = v?.toString().trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  return AiParsedTransaction(
    type: type,
    amountMinor: (amount * 100).round(),
    name: name.length > 80 ? name.substring(0, 80) : name,
    category: category,
    date: DateTime(date.year, date.month, date.day),
    note: clean(raw['note']) ?? '',
    accountName: clean(raw['accountName']),
    toAccountName: clean(raw['toAccountName']),
    confidence: confidence,
    khataAction: (personName == null || personName.isEmpty)
        ? null
        : khataAction,
    personName: (personName == null || personName.isEmpty) ? null : personName,
  );
}

/// Display helper kept here so UI/tests share formatting.
String aiMoney(int minor, String currency) => Money.format(minor, currency);
