import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpApp(WidgetTester tester) async {
    final data = AppData.initial().copyWith(
      settings: const AppSettings(onboarded: true),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialDataProvider.overrideWithValue(data),
          sharedPreferencesProvider.overrideWithValue(null),
        ],
        child: const MoneyApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'bottom navigation has exactly 5 destinations and the FAB is separate',
    (tester) async {
      await pumpApp(tester);

      // Exactly five navigation destinations with visible labels.
      final nav = find.byKey(const ValueKey('bottom_navigation'));
      expect(nav, findsOneWidget);
      for (final label in ['Home', 'Activity', 'Plan', 'Insights', 'Profile']) {
        expect(
          find.descendant(of: nav, matching: find.text(label)),
          findsOneWidget,
          reason: '$label should appear once in the bottom navigation',
        );
      }
      // Five tappable destinations, no sixth item.
      expect(
        find.descendant(of: nav, matching: find.byType(InkWell)),
        findsNWidgets(5),
      );

      // The + button exists as a separate floating action button,
      // not as a sixth navigation item.
      expect(find.bySemanticsLabel('Add transaction'), findsOneWidget);
      expect(find.byIcon(Icons.add), findsWidgets);

      // Tapping the FAB opens the Add Transaction sheet.
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();
      expect(find.text('Add transaction'), findsWidgets);
      expect(find.text('Expense'), findsWidgets);
      expect(find.text('Income'), findsWidgets);
    },
  );

  testWidgets('tapping each tab switches screens', (tester) async {
    await pumpApp(tester);
    final nav = find.byKey(const ValueKey('bottom_navigation'));
    Finder tab(String label) =>
        find.descendant(of: nav, matching: find.text(label));

    await tester.tap(tab('Activity'));
    await tester.pumpAndSettle();
    expect(find.text('Search transactions'), findsOneWidget);

    await tester.tap(tab('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Budgets'), findsOneWidget);

    await tester.tap(tab('Insights'));
    await tester.pumpAndSettle();
    expect(find.text('AI assistant'), findsOneWidget);

    await tester.tap(tab('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Guest mode'), findsOneWidget);

    await tester.tap(tab('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Total balance'), findsOneWidget);
  });

  testWidgets('add expense and add income entry points are clear', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Add expense'), findsOneWidget);
    expect(find.text('Add income'), findsOneWidget);
  });
}
