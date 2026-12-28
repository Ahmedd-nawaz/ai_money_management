// Phase 11: AI memory (history + pending intent + Roman Urdu
// manga/hazar), mic clear-on-send, distinct category colors.
import 'dart:convert';

import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/app/theme.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/gemini_service.dart';
import 'package:ai_money_management/features/ai/voice_input.dart';
import 'package:ai_money_management/features/insights/ai_assistant_service.dart';
import 'package:ai_money_management/shared/charts.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _UnconfiguredAi implements AiService {
  @override
  bool get isConfigured => false;
  @override
  Future<String> ask({
    required String question,
    required AppData data,
    required DateTime now,
    List<(bool, String)> history = const [],
  }) async => '';
  @override
  Future<AiParseResult> parseQuickAdd({
    required String input,
    required AppData data,
    required DateTime now,
    List<(bool, String)> history = const [],
  }) async => const AiParseResult(transactions: []);
}

class _LateVoice implements VoiceInputService {
  void Function(String, bool)? callback;
  bool stopped = false;
  @override
  bool get isListening => callback != null;
  @override
  Future<bool> start({
    required void Function(String, bool) onWords,
    void Function(String)? onError,
  }) async {
    callback = onWords;
    onWords('rashid se hazar manga', false);
    return true;
  }

  @override
  Future<void> stop() async => stopped = true;
}

void main() {
  final now = DateTime(2026, 12, 27);

  group('Roman Urdu manga + amount words', () {
    test('"rashid se hazar manga" = borrowed 1000 from Rashid', () {
      final parsed = parseQuickAdd('rashid se hazar manga', now: now)!;
      expect(parsed.khataAction, 'borrowed');
      expect(parsed.personName, 'Rashid');
      expect(parsed.amountMinor, 100000);
      expect(parsed.type, TxType.income);
    });
    test('amount words', () {
      expect(extractAmount('hazar manga')?.$1, 100000);
      expect(extractAmount('paanch sau diye')?.$1, 50000);
      expect(extractAmount('dhai hazar liye')?.$1, 250000);
      expect(extractAmount('dedh hazar')?.$1, 150000);
      expect(extractAmount('do hazar paanch sau')?.$1, 250000);
      expect(extractAmount('bees hazar tankhwa')?.$1, 2000000);
      expect(
        parseQuickAdd('rashid se paanch sau mangay', now: now)?.amountMinor,
        50000,
      );
    });
    test('partial intent merges fragments', () {
      final merged = extractPartialIntent('rashid se')
          .merge(extractPartialIntent('1000 liye hain'));
      expect(merged.personName, 'Rashid');
      expect(merged.amountMinor, 100000);
      expect(merged.isCompleteKhata, isTrue);
    });
  });

  test('gemini parse + ask include conversation history', () async {
    final bodies = <Map<String, dynamic>>[];
    final client = MockClient((request) async {
      bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
      final isParse = request.body.contains('responseSchema');
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text': isParse
                        ? jsonEncode({
                            'transactions': [
                              {
                                'type': 'income',
                                'amount': 1000,
                                'name': 'Udhar - Rashid',
                                'category': 'Udhar',
                                'khataAction': 'borrowed',
                                'personName': 'Rashid',
                                'confidence': 0.9,
                              },
                            ],
                          })
                        : 'Rashid ko 1,000 dene hain.',
                  },
                ],
              },
            },
          ],
        }),
        200,
      );
    });
    final service = GeminiAiService(
      apiKey: 'test-key-123456789012345',
      client: client,
    );
    final data = AppData(
      accounts: [Account(id: newId(), name: 'Cash', type: AccountType.cash)],
      settings: const AppSettings(onboarded: true, language: 'roman'),
    );
    const history = [
      (true, 'rashid se hazar manga'),
      (false, 'Rashid se kitne liye thay?'),
    ];
    final result = await service.parseQuickAdd(
      input: '1000 liye hain',
      data: data,
      now: now,
      history: history,
    );
    expect(result.transactions.single.personName, 'Rashid');
    expect(jsonEncode(bodies.last), contains('rashid se hazar manga'));
    await service.ask(
      question: 'kitne dene hain?',
      data: data,
      now: now,
      history: history,
    );
    expect(jsonEncode(bodies.last), contains('rashid se hazar manga'));
  });

  AppData seed() => AppData(
    accounts: [Account(id: newId(), name: 'Cash', type: AccountType.cash)],
    settings: const AppSettings(onboarded: true, language: 'roman'),
  );

  Future<void> pumpChat(WidgetTester tester, {VoiceInputService? voice}) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialDataProvider.overrideWithValue(seed()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          aiServiceProvider.overrideWithValue(_UnconfiguredAi()),
          voiceInputProvider.overrideWithValue(voice ?? _LateVoice()),
        ],
        child: const MoneyApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ai_chat_fab')));
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const ValueKey('ai_chat_input')), text);
    await tester.tap(find.byKey(const ValueKey('ai_chat_send')));
    await tester.pumpAndSettle();
  }

  testWidgets('Rashid 3-message sequence = ONE khata entry', (tester) async {
    await pumpChat(tester);
    await send(tester, 'rashid se hazar manga');
    expect(find.textContaining('1,000 dene hain'), findsWidgets);
    await send(tester, '1000 liye hain');
    await send(tester, 'rashid se');
    // Still one confirmation card, duplicates acknowledged.
    expect(find.textContaining('Add kar diya'), findsOneWidget);
    expect(find.textContaining('pehle hi add'), findsWidgets);
  });

  testWidgets('pending intent: person first, amount completes', (tester) async {
    await pumpChat(tester);
    await send(tester, 'rashid se udhar liye thay');
    expect(find.textContaining('kitne liye thay'), findsWidgets);
    await send(tester, 'hazar');
    expect(find.textContaining('Add kar diya'), findsOneWidget);
    expect(find.textContaining('1,000 dene hain'), findsWidgets);
  });

  testWidgets('mic text clears on send, late partial does not refill', (
    tester,
  ) async {
    final voice = _LateVoice();
    await pumpChat(tester, voice: voice);
    await tester.tap(find.byTooltip('Speak'));
    await tester.pumpAndSettle();
    expect(find.text('rashid se hazar manga'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ai_chat_send')));
    await tester.pumpAndSettle();
    expect(voice.stopped, isTrue);
    final field = tester.widget<TextField>(
      find.byKey(const ValueKey('ai_chat_input')),
    );
    expect(field.controller!.text, isEmpty);
    // Late speech callback from the finished dictation.
    voice.callback!('rashid se hazar manga', true);
    await tester.pumpAndSettle();
    expect(field.controller!.text, isEmpty);
  });

  testWidgets('category colors distinct + stable per category', (tester) async {
    late List<Color> light;
    late Map<String, Color> byName;
    await tester.pumpWidget(
      MaterialApp(
        theme: appLightTheme,
        home: Builder(
          builder: (context) {
            light = DonutChart.palette(context);
            byName = {
              for (final c in kCategories)
                c: DonutChart.colorForCategory(context, c),
            };
            return const SizedBox();
          },
        ),
      ),
    );
    expect(light.toSet(), hasLength(light.length));
    expect(byName.values.toSet(), hasLength(kCategories.length));
    expect(byName['Food & Dining'], AppColors.categoryChartLight.first);
    expect(byName['Health'], isNot(byName['Transport']));
  });
}
