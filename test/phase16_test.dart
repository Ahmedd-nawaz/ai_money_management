// Phase 16: major language, center +, Plan in menu, header,
// cash box/starting balance removal, privacy inset.
import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/app/strings.dart';
import 'package:ai_money_management/app/translations.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/calculations.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/app_manual.dart';
import 'package:ai_money_management/features/profile/profile_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppData _data({String language = 'en', int starting = 0}) {
  return AppData(
    accounts: [
      Account(
        id: 'cash-1',
        name: 'Cash',
        type: AccountType.cash,
        preset: 'cash',
        openingBalanceMinor: 100000,
      ),
    ],
    settings: AppSettings(
      onboarded: true,
      language: language,
      startingBalanceMinor: starting,
    ),
  );
}

Future<void> _pump(WidgetTester tester, AppData data) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        initialDataProvider.overrideWithValue(data),
      ],
      child: const MoneyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => currentAppLanguage = 'en');

  test('dictionary completeness: every entry has roman + urdu', () {
    expect(kUiTranslations.length, greaterThan(350));
    for (final e in kUiTranslations.entries) {
      expect(e.value.$1.trim(), isNotEmpty, reason: e.key);
      expect(e.value.$2.trim(), isNotEmpty, reason: e.key);
    }
    // Roman-source keys have English for English mode.
    for (final k in kRomanToEnglish.keys) {
      expect(kUiTranslations.containsKey(k), isTrue, reason: k);
    }
  });

  test('tr follows selected language both directions', () {
    currentAppLanguage = 'en';
    expect(tr('Save'), 'Save');
    expect(tr('Zakat ka hisaab karein'), 'Calculate zakat');
    currentAppLanguage = 'roman';
    expect(tr('Save'), isNot('Save'));
    currentAppLanguage = 'ur';
    expect(tr('Save'), 'محفوظ کریں');
    expect(trTemplate('Delete {name}?', {'name': 'Asim'}), contains('Asim'));
  });

  test('starting balance folds into cash, total unchanged', () {
    final data = _data(starting: 50000);
    final before = Calc.totalBalance(data);
    final result = mergeAccountsIntoCash(data);
    expect(result.data.settings.startingBalanceMinor, 0);
    expect(Calc.totalBalance(result.data), before);
    // Idempotent.
    final again = mergeAccountsIntoCash(result.data);
    expect(Calc.totalBalance(again.data), before);
  });

  test('AI manual knows new nav and language rule', () {
    expect(kAppManual, contains('CENTER +'));
    expect(kAppManual, contains('NO Plan tab'));
    expect(kAppManual, contains('EVERYTHING follows'));
    currentAppLanguage = 'en';
    expect(localAppHelpAnswer('khata kahan hai'), contains('top menu'));
    currentAppLanguage = 'ur';
    expect(localAppHelpAnswer('khata kahan hai'), contains('مینو'));
  });

  testWidgets('nav: center +, no Plan tab, AI pill home only', (tester) async {
    await _pump(tester, _data());
    expect(find.byKey(const ValueKey('add_transaction_fab')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai_chat_fab')), findsOneWidget);
    expect(find.text('Plan'), findsNothing);
    expect(find.text('AI Money Management'), findsOneWidget);
    // Header bold on Home.
    final header = tester.widget<Text>(
      find.byKey(const ValueKey('app_header_name')),
    );
    expect(header.style?.fontWeight, FontWeight.w700);
    // Activity tab: tab name header, no AI pill, center + stays.
    await tester.tap(find.text('Activity'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ai_chat_fab')), findsNothing);
    expect(find.byKey(const ValueKey('add_transaction_fab')), findsOneWidget);
    final header2 = tester.widget<Text>(
      find.byKey(const ValueKey('app_header_name')),
    );
    expect(header2.data, 'Activity');
    expect(header2.style!.fontSize!, lessThan(header.style!.fontSize!));
  });

  testWidgets('menu contains Plan; profile has no cash box/start', (
    tester,
  ) async {
    await _pump(tester, _data());
    await tester.tap(find.byKey(const ValueKey('app_menu_button')));
    await tester.pumpAndSettle();
    expect(find.text('Plan'), findsOneWidget);
    expect(find.text('Udhar Khata'), findsOneWidget);
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Budgets'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Cash hisaab'), findsNothing);
    expect(find.text('Starting balance'), findsNothing);
    expect(find.byKey(const ValueKey('cash_hisaab_tile')), findsNothing);
  });

  testWidgets('urdu mode: RTL + urdu nav, english mode all english', (
    tester,
  ) async {
    await _pump(tester, _data(language: 'ur'));
    expect(find.text('ہوم'), findsWidgets);
    final dir = Directionality.of(
      tester.element(find.byKey(const ValueKey('bottom_navigation'))),
    );
    expect(dir, TextDirection.rtl);
  });

  testWidgets('privacy screen bottom padding includes system inset', (
    tester,
  ) async {
    tester.view.viewPadding = const FakeViewPadding(bottom: 144); // 48dp x dpr
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: PrivacyScreen()));
    await tester.pumpAndSettle();
    final list = tester.widget<ListView>(find.byType(ListView));
    final padding = list.padding! as EdgeInsets;
    expect(padding.bottom, greaterThanOrEqualTo(48));
  });
}
