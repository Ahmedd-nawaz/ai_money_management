// Phase 12: AI Plan intents (goal/budget/bill) + personality.
//
// Ahmed's bug: "plan bnao k mujhe aik macbook leni hai jo 10000
// ki hai aur meri savings 1000 hain aur target date hai 31 dec
// 2027" became an EXPENSE of 10000. It must become a SavingsGoal:
// MacBook, target 10000, saved 1000, target date 2027-12-31.
import 'dart:convert';

import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/gemini_service.dart';
import 'package:ai_money_management/features/ai/voice_input.dart';
import 'package:ai_money_management/features/insights/ai_assistant_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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

class _NoVoice implements VoiceInputService {
  @override
  bool get isListening => false;
  @override
  Future<bool> start({
    required void Function(String, bool) onWords,
    void Function(String)? onError,
  }) async => false;
  @override
  Future<void> stop() async {}
}

const _macbookSentence =
    'plan bnao k mujhe aik macbook leni hai jo 10000 ki hai aur '
    'meri savings 1000 hain aur target date hai 31 dec 2027';

void main() {
  final now = DateTime(2026, 12, 27);
  AppData seed() => AppData(
    accounts: [Account(id: newId(), name: 'Cash', type: AccountType.cash)],
    settings: const AppSettings(onboarded: true, language: 'roman'),
  );

  group('MacBook goal (Ahmed bug)', () {
    test('local parser: goal, not expense', () {
      final plan = parsePlanIntent(_macbookSentence, now)!;
      expect(plan.kind, PlanIntentKind.goal);
      expect(plan.name, 'MacBook');
      expect(plan.amountMinor, 1000000); // target 10000
      expect(plan.currentMinor, 100000); // saved 1000
      expect(plan.targetDate, DateTime(2027, 12, 31));
      expect(planNeedsClarification(plan), isFalse);
    });

    test('variant without amount/date asks, remembers', () {
      final plan = parsePlanIntent(
        'Ek plan bnao mein aik macbook lena chahta hun',
        now,
      )!;
      expect(plan.kind, PlanIntentKind.goal);
      expect(plan.name, 'MacBook');
      expect(plan.amountMinor, 0);
      expect(planNeedsClarification(plan), isTrue);
    });

    test('Gemini decode: planActions goal, zero transactions', () {
      final result = decodeParseResult(
        jsonEncode({
          'transactions': [],
          'planActions': [
            {
              'kind': 'goal',
              'name': 'MacBook',
              'amount': 10000,
              'currentAmount': 1000,
              'targetDate': '2027-12-31',
              'confidence': 0.95,
            },
          ],
        }),
        data: seed(),
        now: now,
        input: _macbookSentence,
      );
      expect(result.transactions, isEmpty);
      expect(result.planActions, hasLength(1));
      final plan = result.planActions.single;
      expect(plan.kind, PlanIntentKind.goal);
      expect(plan.amountMinor, 1000000);
      expect(plan.currentMinor, 100000);
      expect(plan.targetDate, DateTime(2027, 12, 31));
    });

    test('Gemini decode guard: expense reply becomes the goal', () {
      // The original bug shape: Gemini returns EXPENSE 10000.
      final result = decodeParseResult(
        jsonEncode({
          'transactions': [
            {
              'type': 'expense',
              'amount': 10000,
              'name': 'MacBook',
              'category': 'Shopping',
              'confidence': 0.9,
            },
          ],
        }),
        data: seed(),
        now: now,
        input: _macbookSentence,
      );
      expect(
        result.transactions.where((t) => t.type == TxType.expense),
        isEmpty,
      );
      expect(result.planActions.single.kind, PlanIntentKind.goal);
      expect(result.planActions.single.name, 'MacBook');
      expect(result.planActions.single.currentMinor, 100000);
    });

    test('target date variants: dec 2027, agle saal', () {
      expect(
        parsePlanIntent(
          'macbook leni hai 50000 ki, dec 2027 tak',
          now,
        )!.targetDate,
        DateTime(2027, 12, 31),
      );
      expect(
        parsePlanIntent(
          'bike lena hai 200000 ka agle saal tak bachat karni hai',
          now,
        )!.targetDate,
        DateTime(2027, 12, 31),
      );
    });
  });

  group('budget and bill plans', () {
    test('khana ka budget 20000 monthly', () {
      final plan = parsePlanIntent('khana ka budget 20000 monthly', now)!;
      expect(plan.kind, PlanIntentKind.budget);
      expect(plan.category, 'Food & Dining');
      expect(plan.amountMinor, 2000000);
    });

    test('mahine ka budget is overall', () {
      final plan = parsePlanIntent('mahine ka budget 50000 rakho', now)!;
      expect(plan.kind, PlanIntentKind.budget);
      expect(plan.category, isNull);
      expect(plan.amountMinor, 5000000);
    });

    test('bijli ka bill har mahine 5 tareekh ko 8000', () {
      final plan = parsePlanIntent(
        'bijli ka bill har mahine 5 tareekh ko 8000',
        now,
      )!;
      expect(plan.kind, PlanIntentKind.bill);
      expect(plan.name, 'Bijli bill');
      expect(plan.amountMinor, 800000);
      expect(plan.cadence, 'Monthly');
      // Said 27 Dec -> next 5th is 5 Jan 2027.
      expect(plan.dueDate, DateTime(2027, 1, 5));
    });

    test('recurring rent: kiraya 25000 har month', () {
      final plan = parsePlanIntent('kiraya 25000 har month', now)!;
      expect(plan.kind, PlanIntentKind.bill);
      expect(plan.name, 'Rent (kiraya)');
      expect(plan.amountMinor, 2500000);
      expect(plan.cadence, 'Monthly');
      expect(plan.dueDate, DateTime(2027, 1, 1));
    });

    test('a bill already paid stays an expense, not a plan', () {
      expect(parsePlanIntent('bijli ka bill 4500 bhara', now), isNull);
      final parsed = parseQuickAdd('bijli ka bill 4500 bhara', now: now)!;
      expect(parsed.type, TxType.expense);
      expect(parsed.amountMinor, 450000);
    });

    test('questions about plans are not plan creation', () {
      expect(parsePlanIntent('mera budget kitna hai?', now), isNull);
      expect(parsePlanIntent('macbook goal kitna bacha hai?', now), isNull);
      expect(parsePlanIntent('bijli ka bill kitna hai?', now), isNull);
    });

    test('Gemini decode drops invalid plan actions', () {
      final result = decodeParseResult(
        jsonEncode({
          'transactions': [],
          'planActions': [
            {'kind': 'goal', 'name': 'X', 'amount': -5, 'confidence': 0.9},
            {'kind': 'nope', 'name': 'Y', 'amount': 100, 'confidence': 0.9},
            {
              'kind': 'budget',
              'name': 'Food & Dining',
              'amount': 20000,
              'category': 'Food & Dining',
              'cadence': 'Monthly',
              'confidence': 0.9,
            },
          ],
        }),
        data: seed(),
        now: now,
      );
      expect(result.planActions, hasLength(1));
      expect(result.planActions.single.kind, PlanIntentKind.budget);
      expect(result.clarification, contains('left out'));
    });
  });

  group('khata due date', () {
    test('"30 dec ko ahmed k 1000 dene hain" = commitment (Phase 13)', () {
      // Ahmed corrected Phase 12 semantics: future date + dene
      // hain is a scheduled payable, NOT borrowed/repaid now.
      final parsed = parseQuickAdd(
        '30 dec ko ahmed k 1000 dene hain',
        now: now,
      )!;
      expect(parsed.khataAction, 'commitment_pay');
      expect(parsed.personName, 'Ahmed');
      expect(parsed.amountMinor, 100000); // not 30!
      expect(parsed.dueAt, DateTime(2026, 12, 30));
    });

    test('"ahmed se liye thay, 30 dec ko wapas karne hain"', () {
      final parsed = parseQuickAdd(
        'ahmed se 1000 liye thay, 30 dec ko wapas karne hain',
        now: now,
      )!;
      expect(parsed.khataAction, 'borrowed');
      expect(parsed.dueAt, DateTime(2026, 12, 30));
    });

    test('next-occurrence year logic after the date passes', () {
      final parsed = parseQuickAdd(
        '30 dec ko ahmed k 1000 dene hain',
        now: DateTime(2027, 1, 2),
      )!;
      expect(parsed.dueAt, DateTime(2027, 12, 30));
    });

    test('obligation statement is not a question', () {
      expect(isQuestionLike('30 dec ko ahmed k 1000 dene hain'), isFalse);
      expect(isQuestionLike('Ahmed ko kitne dene hain?'), isTrue);
    });

    test('Gemini decode guard: commitment never becomes borrowed', () {
      final result = decodeParseResult(
        jsonEncode({
          'transactions': [
            {
              'type': 'income',
              'amount': 1000,
              'name': 'Udhar liye — Ahmed',
              'category': 'Udhar',
              'khataAction': 'borrowed',
              'personName': 'Ahmed',
              'confidence': 0.9,
            },
          ],
        }),
        data: seed(),
        now: now,
        input: '30 dec ko ahmed k 1000 dene hain',
      );
      expect(result.transactions.single.khataAction, 'commitment_pay');
      expect(result.transactions.single.dueAt, DateTime(2026, 12, 30));
    });
  });

  group('personality', () {
    test('greeting is friendly, not a clarification error', () {
      expect(isGreeting('salam'), isTrue);
      expect(isGreeting('Assalam o alaikum'), isTrue);
      expect(isGreeting('hello'), isTrue);
      expect(isGreeting('aaj 2000 ka khana khaya'), isFalse);
      final answer = const LocalAiAssistantService().answer(
        'salam',
        seed(),
        now,
      );
      expect(answer.text, contains('Wa alaikum assalam'));
      expect(answer.text, isNot(contains('Samajh nahi')));
    });
  });

  group('chat', () {
    late ProviderContainer container;

    Future<void> pumpChat(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(
        overrides: [
          initialDataProvider.overrideWithValue(seed()),
          sharedPreferencesProvider.overrideWithValue(prefs),
          aiServiceProvider.overrideWithValue(_UnconfiguredAi()),
          voiceInputProvider.overrideWithValue(_NoVoice()),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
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

    testWidgets('MacBook sentence creates goal, no expense; Undo removes', (
      tester,
    ) async {
      await pumpChat(tester);
      await send(tester, _macbookSentence);
      final data = container.read(appDataProvider);
      expect(data.transactions, isEmpty);
      expect(data.goals, hasLength(1));
      expect(data.goals.single.name, 'MacBook');
      expect(data.goals.single.targetMinor, 1000000);
      expect(data.goals.single.currentMinor, 100000);
      expect(data.goals.single.targetDate, DateTime(2027, 12, 31));
      expect(find.textContaining('MacBook goal bana diya'), findsWidgets);
      expect(find.textContaining('jama karne honge'), findsWidgets);

      await tester.tap(find.text('Wapas karein'));
      await tester.pumpAndSettle();
      expect(container.read(appDataProvider).goals, isEmpty);
    });

    testWidgets('ambiguous plan asks, next turn completes it', (tester) async {
      await pumpChat(tester);
      await send(tester, 'Ek plan bnao mein aik macbook lena chahta hun');
      expect(container.read(appDataProvider).goals, isEmpty);
      expect(find.textContaining('kitne ki leni hai'), findsWidgets);
      await send(tester, '10000 ki hai, 31 dec 2027 tak');
      final goals = container.read(appDataProvider).goals;
      expect(goals, hasLength(1));
      expect(goals.single.name, 'MacBook');
      expect(goals.single.targetMinor, 1000000);
      expect(goals.single.targetDate, DateTime(2027, 12, 31));
    });

    testWidgets('budget duplicate category upserts, Undo restores', (
      tester,
    ) async {
      await pumpChat(tester);
      await send(tester, 'khana ka budget 20000 monthly');
      await send(tester, 'khana ka budget 25000 monthly');
      var budgets = container.read(appDataProvider).budgets;
      expect(budgets, hasLength(1));
      expect(budgets.single.amountMinor, 2500000);
      await tester.tap(find.text('Wapas karein').last);
      await tester.pumpAndSettle();
      budgets = container.read(appDataProvider).budgets;
      expect(budgets, hasLength(1));
      expect(budgets.single.amountMinor, 2000000);
    });

    testWidgets('future obligation = commitment, no entry/balance move', (
      tester,
    ) async {
      await pumpChat(tester);
      await send(tester, '30 dec ko ahmed k 1000 dene hain');
      final data = container.read(appDataProvider);
      expect(data.khataEntries, isEmpty);
      expect(data.transactions, isEmpty);
      expect(data.khataCommitments, hasLength(1));
      expect(data.khataCommitments.single.direction, CommitmentDirection.pay);
      expect(data.khataCommitments.single.dueAt.month, 12);
      expect(data.khataCommitments.single.dueAt.day, 30);
      expect(find.textContaining('dene hain, yaad dila dunga'), findsWidgets);
    });

    testWidgets('salam gets a friendly reply', (tester) async {
      await pumpChat(tester);
      await send(tester, 'salam');
      expect(find.textContaining('Wa alaikum assalam'), findsWidgets);
      expect(container.read(appDataProvider).transactions, isEmpty);
    });
  });
}
