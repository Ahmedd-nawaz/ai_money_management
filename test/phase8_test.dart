// Phase 8: Gemini AI + Quick add with AI + Ahmed's 2026-12-27
// changes (red category circle, form-sheet discard guard).
import 'dart:convert';

import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/app/config/app_config.dart';
import 'package:ai_money_management/app/theme.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/gemini_service.dart';
import 'package:ai_money_management/features/ai/quick_add_ai_screen.dart';
import 'package:ai_money_management/features/ai/voice_input.dart';
import 'package:ai_money_management/features/insights/ai_assistant_service.dart';
import 'package:ai_money_management/shared/charts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAi implements AiService {
  _FakeAi({this.configured = true, this.error});

  final bool configured;
  final AiException? error;

  @override
  bool get isConfigured => configured;

  @override
  Future<String> ask({
    required String question,
    required AppData data,
    required DateTime now,
    List<(bool, String)> history = const [],
  }) async {
    if (error != null) throw error!;
    return 'Is mahine Food & Dining par PKR 2,000 kharcha hua.';
  }

  @override
  Future<AiParseResult> parseQuickAdd({
    required String input,
    required AppData data,
    required DateTime now,
  }) async {
    if (error != null) throw error!;
    // Ahmed's example, as Gemini should parse it.
    return AiParseResult(
      transactions: [
        AiParsedTransaction(
          type: TxType.expense,
          amountMinor: 200000,
          name: 'Food with friends',
          category: 'Food & Dining',
          date: DateTime(now.year, now.month, now.day),
          note: 'Doston ne treat mang li thi',
          confidence: 0.9,
        ),
      ],
    );
  }
}

class _FakeVoice implements VoiceInputService {
  _FakeVoice({this.available = true, this.words = ''});

  final bool available;
  final String words;
  bool _listening = false;

  @override
  bool get isListening => _listening;

  @override
  Future<bool> start({
    required void Function(String words, bool isFinal) onWords,
    void Function(String message)? onError,
  }) async {
    if (!available) return false;
    _listening = true;
    onWords(words, true);
    _listening = false;
    return true;
  }

  @override
  Future<void> stop() async => _listening = false;
}

void main() {
  AppData seed() {
    final account = Account(id: newId(), name: 'Cash', type: AccountType.cash);
    return AppData(
      accounts: [account],
      transactions: [
        Transaction(
          id: newId(),
          name: 'Secret note merchant',
          amountMinor: 200000,
          type: TxType.expense,
          category: 'Food & Dining',
          accountId: account.id,
          date: DateTime(2026, 12, 27),
          note: 'private note text',
        ),
      ],
      settings: const AppSettings(onboarded: true),
    );
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    AiService? ai,
    VoiceInputService? voice,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialDataProvider.overrideWithValue(seed()),
          sharedPreferencesProvider.overrideWithValue(null),
          if (ai != null) aiServiceProvider.overrideWithValue(ai),
          if (voice != null) voiceInputProvider.overrideWithValue(voice),
        ],
        child: const MoneyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  // ---- Config + context -------------------------------------------

  test('gemini config rejects placeholders, accepts plausible key', () {
    expect(AppConfig.isValidGeminiConfig('', 'gemini-3.5-flash-lite'), false);
    expect(
      AppConfig.isValidGeminiConfig('YOUR-GEMINI-KEY', 'gemini-3.5-flash-lite'),
      false,
    );
    expect(
      AppConfig.isValidGeminiConfig(
        'AIzaSyA1234567890abcdefghijklmnopqrstu',
        'gemini-3.5-flash-lite',
      ),
      true,
    );
    expect(AppConfig.isValidGeminiConfig('x' * 30, 'bad model!'), false);
  });

  test('ai context excludes notes/sensitive fields and is capped', () {
    final context = buildAiContext(seed(), DateTime(2026, 12, 27));
    expect(context, contains('spendingByCategoryThisMonth'));
    expect(context, isNot(contains('private note text')));
    expect(context.toLowerCase(), isNot(contains('email')));
    expect(context.toLowerCase(), isNot(contains('dateofbirth')));
    expect(context.toLowerCase(), isNot(contains('password')));
    expect(context.length, lessThanOrEqualTo(12000));
  });

  // ---- Gemini HTTP layer (fake HTTP) ------------------------------

  test('gemini parse sends structured request, decodes preview', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text': jsonEncode({
                      'transactions': [
                        {
                          'type': 'expense',
                          'amount': 2000,
                          'name': 'Food with friends',
                          'category': 'Food & Dining',
                          'note': 'Doston ne treat mang li thi',
                          'date': '2026-12-27',
                          'confidence': 0.9,
                        },
                      ],
                    }),
                  },
                ],
              },
              'finishReason': 'STOP',
            },
          ],
        }),
        200,
      );
    });
    final service = GeminiAiService(
      apiKey: 'test-key-1234567890abcdefghij',
      model: 'gemini-3.5-flash-lite',
      client: client,
    );
    final result = await service.parseQuickAdd(
      input: 'aaj mene 2000 ka khana kha liye doston ne treat mang li thi',
      data: seed(),
      now: DateTime(2026, 12, 27),
    );
    expect(result.transactions.single.amountMinor, 200000);
    expect(result.transactions.single.category, 'Food & Dining');
    // Key travels in the header, never the URL.
    expect(captured.headers['x-goog-api-key'], isNotNull);
    expect(captured.url.toString(), isNot(contains('test-key')));
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    final config = body['generationConfig'] as Map<String, dynamic>;
    expect(config['responseMimeType'], 'application/json');
    expect(config['responseSchema'], isNotNull);
    expect(captured.body, contains('Food & Dining'));
    expect(captured.body, contains('treat'));
  });

  test('gemini error mapping names quota, key, model, safety', () {
    expect(
      mapGeminiHttpError(429, '{"error":{"status":"RESOURCE_EXHAUSTED"}}').kind,
      AiErrorKind.quotaExceeded,
    );
    expect(
      mapGeminiHttpError(
        400,
        '{"error":{"status":"INVALID_ARGUMENT",'
        '"message":"API key not valid. Please pass a valid API key."}}',
      ).kind,
      AiErrorKind.invalidKey,
    );
    expect(mapGeminiHttpError(403, '{}').kind, AiErrorKind.permissionDenied);
    expect(mapGeminiHttpError(404, '{}').kind, AiErrorKind.modelUnavailable);
    expect(mapGeminiHttpError(503, '{}').kind, AiErrorKind.serverError);
    expect(
      () => extractGeminiText('{"promptFeedback":{"blockReason":"SAFETY"}}'),
      throwsA(
        isA<AiException>().having(
          (e) => e.kind,
          'kind',
          AiErrorKind.safetyBlocked,
        ),
      ),
    );
    expect(
      () => extractGeminiText('not json'),
      throwsA(
        isA<AiException>().having(
          (e) => e.kind,
          'kind',
          AiErrorKind.malformedResponse,
        ),
      ),
    );
  });

  test('bad AI JSON is rejected or sanitized before preview', () {
    final result = decodeParseResult(
      jsonEncode({
        'transactions': [
          {
            'type': 'expense',
            'amount': -50,
            'name': 'Bad amount',
            'category': 'Food & Dining',
            'confidence': 0.9,
          },
          {
            'type': 'expense',
            'amount': 500,
            'name': 'Mystery',
            'category': 'Not A Category',
            'date': '2999-01-01',
            'confidence': 7,
          },
          {'type': 'lottery', 'amount': 10, 'name': 'Bad type'},
        ],
      }),
      data: seed(),
      now: DateTime(2026, 12, 27),
    );
    expect(result.transactions, hasLength(1));
    expect(result.transactions.single.category, 'Other');
    expect(result.transactions.single.confidence, 1.0);
    expect(result.transactions.single.date.year, 2026);
    expect(result.clarification, contains('left out'));
    expect(
      () => decodeParseResult('oops', data: seed(), now: DateTime.now()),
      throwsA(isA<AiException>()),
    );
  });

  test('local fallback parser understands Roman Urdu amounts', () {
    final treat = parseQuickAdd(
      'aaj mene 2000 ka khana kha liye doston ne treat mang li thi',
      now: DateTime(2026, 12, 27),
    );
    expect(treat, isNotNull);
    expect(treat!.type, TxType.expense);
    expect(treat.amountMinor, 200000);
    expect(treat.category, 'Food & Dining');

    final petrol = parseQuickAdd(
      'kal petrol 3 hazar ka dalwaya',
      now: DateTime(2026, 12, 27),
    );
    expect(petrol!.amountMinor, 300000);
    expect(petrol.category, 'Transport');
    expect(petrol.date, DateTime(2026, 12, 26));

    final salary = parseQuickAdd('tankhwa 80k mil gayi');
    expect(salary!.type, TxType.income);
    expect(salary.amountMinor, 8000000);
    expect(salary.category, 'Salary');
  });

  // ---- Category circle red ----------------------------------------

  testWidgets('spend-by-category donut palette is red family', (tester) async {
    late List<Color> light;
    late List<Color> dark;
    await tester.pumpWidget(
      MaterialApp(
        theme: appLightTheme,
        home: Builder(
          builder: (context) {
            light = DonutChart.palette(context);
            return const SizedBox();
          },
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        key: const ValueKey('dark'),
        theme: appLightTheme,
        darkTheme: appDarkTheme,
        themeMode: ThemeMode.dark,
        home: Builder(
          builder: (context) {
            dark = DonutChart.palette(context);
            return const SizedBox();
          },
        ),
      ),
    );
    expect(light, AppColors.categoryChartLight);
    expect(dark, AppColors.categoryChartDark);
    for (final color in [...light, ...dark]) {
      // Red-dominant: red channel clearly above green/blue.
      expect(color.r, greaterThan(color.g));
      expect(color.r, greaterThan(color.b));
    }
    expect(light, contains(AppColors.expenseChart));
    expect(dark.first, AppColors.expenseChartDark);
  });

  // ---- Form sheet guard -------------------------------------------

  testWidgets('budget form: drag does not dismiss, dirty X asks', (
    tester,
  ) async {
    await pumpApp(tester, ai: _FakeAi());
    await tester.tap(find.text('Plan').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    expect(find.text('Add budget'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'Monthly amount'),
      '20000',
    );
    // Accidental slide-down must not lose the form.
    await tester.drag(find.text('Add budget'), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('Add budget'), findsOneWidget);
    expect(find.text('20000'), findsOneWidget);

    // Explicit close with unsaved data asks first.
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Add budget'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('Add budget'), findsNothing);
  });

  testWidgets('clean form sheet closes without asking', (tester) async {
    await pumpApp(tester, ai: _FakeAi());
    await tester.tap(find.text('Plan').last);
    await tester.pumpAndSettle();
    // Savings goals Add is the second Add action.
    await tester.tap(find.text('Add').at(1));
    await tester.pumpAndSettle();
    expect(find.text('Add savings goal'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.text('Add savings goal'), findsNothing);
  });

  // ---- Quick add with AI ------------------------------------------

  testWidgets('quick add: Roman Urdu preview, confirm saves, Undo removes', (
    tester,
  ) async {
    await pumpApp(tester, ai: _FakeAi(), voice: _FakeVoice());
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await tester.pumpAndSettle();
    expect(find.text('Quick add with AI'), findsOneWidget);
    await tester.tap(find.text('Quick add with AI'));
    await tester.pumpAndSettle();
    expect(find.byType(QuickAddAiScreen), findsOneWidget);
    // Disclaimer clearly visible.
    expect(find.textContaining('not a financial adviser'), findsOneWidget);
    expect(find.textContaining('financial adviser nahi hai'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, 'What happened?'),
      'aaj mene 2000 ka khana kha liye doston ne treat mang li thi',
    );
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    // Preview first — nothing saved yet.
    expect(find.text('Preview — check before saving'), findsOneWidget);
    expect(find.text('Food with friends'), findsOneWidget);
    expect(find.text('2000'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Save transaction'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save transaction'));
    await tester.pumpAndSettle();
    expect(find.byType(QuickAddAiScreen), findsNothing);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Activity').last);
    await tester.pumpAndSettle();
    expect(find.text('Food with friends'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Food with friends'), findsNothing);
  });

  testWidgets('quick add: voice fills text; denied mic falls to typing', (
    tester,
  ) async {
    await pumpApp(
      tester,
      ai: _FakeAi(),
      voice: _FakeVoice(words: 'kal petrol 3 hazar ka dalwaya'),
    );
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quick add with AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(find.text('kal petrol 3 hazar ka dalwaya'), findsWidgets);

    // Denied/unavailable microphone: typing still works.
    await tester.pumpWidget(const SizedBox());
    await pumpApp(tester, ai: _FakeAi(), voice: _FakeVoice(available: false));
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quick add with AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Speak'));
    await tester.pumpAndSettle();
    expect(find.textContaining('typing always works'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'What happened?'),
      'aaj 500 ki chai pi',
    );
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Save transaction'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save transaction'), findsOneWidget);
  });

  testWidgets('quick add unconfigured: honest state, local preview', (
    tester,
  ) async {
    await pumpApp(tester, ai: _FakeAi(configured: false), voice: _FakeVoice());
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quick add with AI'));
    await tester.pumpAndSettle();
    expect(find.textContaining('not connected yet'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'What happened?'),
      'aaj mene 2000 ka khana kha liye doston ne treat mang li thi',
    );
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Save transaction'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save transaction'), findsOneWidget);
  });

  testWidgets('quick add quota error falls back to local preview', (
    tester,
  ) async {
    await pumpApp(
      tester,
      ai: _FakeAi(
        error: const AiException(
          AiErrorKind.quotaExceeded,
          'Gemini free-tier limit reached for now.',
        ),
      ),
      voice: _FakeVoice(),
    );
    await tester.tap(find.bySemanticsLabel('Add transaction'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quick add with AI'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'What happened?'),
      'aaj 2000 ka khana khaya',
    );
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();
    expect(find.textContaining('free-tier limit'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Save transaction'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Save transaction'), findsOneWidget);
  });

  testWidgets('insights AI: disclaimer + grounded Gemini answer', (
    tester,
  ) async {
    await pumpApp(tester, ai: _FakeAi(), voice: _FakeVoice());
    await tester.tap(find.text('Insights').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('not a financial adviser'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.widgetWithText(TextField, 'Ask where your money went…'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Ask where your money went…'),
      'is mahine khana par kitna kharcha hua?',
    );
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(
      find.text('Is mahine Food & Dining par PKR 2,000 kharcha hua.'),
      findsOneWidget,
    );
    expect(find.textContaining('From your recorded data'), findsOneWidget);
  });
}
