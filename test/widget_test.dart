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

      // It sits in the bottom-right corner, above the navigation
      // bar, and does not cover the Plan destination.
      final fab = find.byKey(const ValueKey('add_transaction_fab'));
      expect(fab, findsOneWidget);
      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;
      final fabCenter = tester.getCenter(fab);
      expect(
        fabCenter.dx,
        greaterThan(screenWidth * 0.75),
        reason: 'FAB should be in the bottom-right, not centered',
      );
      final navTop = tester.getTopLeft(nav).dy;
      expect(
        tester.getBottomLeft(fab).dy,
        lessThanOrEqualTo(navTop),
        reason: 'FAB should sit above the navigation bar',
      );
      final planRect = tester.getRect(
        find.descendant(of: nav, matching: find.text('Plan')),
      );
      expect(
        tester.getRect(fab).overlaps(planRect),
        isFalse,
        reason: 'FAB must not cover the Plan destination',
      );

      // Phase 9: AI button floats ABOVE the + FAB (WhatsApp style),
      // and the + menu has only manual types.
      final aiFab = find.byKey(const ValueKey('ai_chat_fab'));
      expect(aiFab, findsOneWidget);
      expect(
        tester.getBottomLeft(aiFab).dy,
        lessThanOrEqualTo(tester.getTopLeft(fab).dy),
        reason: 'AI button should sit above the + FAB',
      );
      await tester.tap(find.bySemanticsLabel('Add transaction'));
      await tester.pumpAndSettle();
      expect(find.text('Quick add with AI'), findsNothing);
      await tester.tap(find.text('Add expense').last);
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
    // Phase 10 (Ahmed): AI assistant removed from Insights;
    // reports remain, AI entry is the Home button only.
    expect(find.text('AI assistant'), findsNothing);
    expect(find.text('Open AI chat (voice or type)'), findsNothing);
    expect(find.text('Spending by category (this month)'), findsOneWidget);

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

  testWidgets('empty Home copy is natural, with no bill(s) placeholder', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Total balance'), findsOneWidget);
    expect(find.text('Available to spend'), findsOneWidget);
    expect(
      find.textContaining('No confirmed bills due in the next 30 days'),
      findsOneWidget,
    );
    expect(find.textContaining('bill(s)'), findsNothing);
  });
}
