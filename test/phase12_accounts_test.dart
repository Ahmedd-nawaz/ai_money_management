import 'package:ai_money_management/app/theme.dart';
import 'package:ai_money_management/core/account_presets.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/insights/insights_screen.dart';
import 'package:ai_money_management/features/profile/profile_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('account presets (Phase 12)', () {
    test('catalog contains the Pakistani wallets and banks', () {
      final keys = kAccountPresets.map((p) => p.key).toSet();
      for (final key in [
        'cash',
        'easypaisa',
        'jazzcash',
        'raast',
        'sadapay',
        'nayapay',
        'hbl',
        'meezan',
        'ubl',
        'mcb',
        'allied',
        'alfalah',
        'faysal',
        'habibmetro',
        'askari',
        'bankislami',
        'standard_chartered',
        'other_bank',
        'other_wallet',
      ]) {
        expect(keys, contains(key), reason: 'missing preset $key');
      }
      // Keys are unique (they are stored on Account.preset).
      expect(keys.length, kAccountPresets.length);
    });

    test('cash preset is type cash; wallets/banks map to their types', () {
      expect(presetByKey('cash')!.type, AccountType.cash);
      expect(presetByKey('cash')!.isManualProvider, isFalse);
      expect(presetByKey('easypaisa')!.type, AccountType.wallet);
      expect(presetByKey('jazzcash')!.type, AccountType.wallet);
      expect(presetByKey('hbl')!.type, AccountType.checking);
      expect(presetByKey('meezan')!.type, AccountType.checking);
      expect(presetByKey('easypaisa')!.isManualProvider, isTrue);
      expect(presetByKey('hbl')!.isManualProvider, isTrue);
      // Legacy/custom accounts and unknown keys resolve to null.
      expect(presetByKey(null), isNull);
      expect(presetByKey('no_such_bank'), isNull);
    });

    test('every preset has initials and a distinct color', () {
      for (final preset in kAccountPresets) {
        expect(preset.initials, isNotEmpty, reason: preset.key);
        expect(preset.displayName, isNotEmpty, reason: preset.key);
      }
      final colors = kAccountPresets.map((p) => p.color).toSet();
      expect(colors.length, kAccountPresets.length);
    });

    test('picker groups: wallets, banks, other (no second Cash)', () {
      expect(
        presetsInGroup(AccountPresetGroup.wallets).map((p) => p.key),
        containsAll(['easypaisa', 'jazzcash', 'raast', 'sadapay', 'nayapay']),
      );
      expect(
        presetsInGroup(AccountPresetGroup.banks).map((p) => p.key),
        containsAll(['hbl', 'meezan', 'ubl', 'mcb']),
      );
      expect(
        presetsInGroup(AccountPresetGroup.other).map((p) => p.key),
        containsAll(['other_bank', 'other_wallet']),
      );
    });

    test('isCashAccount mirrors the controller guard', () {
      expect(
        isCashAccount(
          const Account(
            id: '1',
            name: 'Naqdi',
            type: AccountType.cash,
            preset: 'cash',
          ),
        ),
        isTrue,
      );
      // Legacy pre-preset Cash.
      expect(
        isCashAccount(
          const Account(id: '2', name: 'Cash', type: AccountType.cash),
        ),
        isTrue,
      );
      expect(
        isCashAccount(
          const Account(
            id: '3',
            name: 'Easypaisa',
            type: AccountType.wallet,
            preset: 'easypaisa',
          ),
        ),
        isFalse,
      );
      expect(accountInitials('Meri bachat'), 'MB');
      expect(accountInitials(''), '?');
    });
  });

  group('Insights category legend (Phase 12)', () {
    testWidgets('full category names at 360dp, no overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final now = DateTime.now();
      // Merchant names differ from categories so Top merchants
      // rows cannot duplicate the legend text.
      Transaction expense(String id, String category, int amount) =>
          Transaction(
            id: id,
            name: 'Merchant $id',
            amountMinor: amount,
            type: TxType.expense,
            category: category,
            accountId: 'cash-1',
            date: now,
          );
      final data = AppData(
        accounts: const [
          Account(
            id: 'cash-1',
            name: 'Cash',
            type: AccountType.cash,
            preset: 'cash',
          ),
        ],
        transactions: [
          expense('t1', 'Rent & Home', 4500000),
          expense('t2', 'Bills & Utilities', 1234500),
          expense('t3', 'Education', 800000),
        ],
        settings: const AppSettings(onboarded: true),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialDataProvider.overrideWithValue(data),
            sharedPreferencesProvider.overrideWithValue(null),
          ],
          child: MaterialApp(
            theme: appLightTheme,
            home: const InsightsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final name in ['Rent & Home', 'Education', 'Bills & Utilities']) {
        final finder = find.text(name);
        expect(finder, findsOneWidget, reason: '$name must be fully shown');
        final text = tester.widget<Text>(finder);
        expect(
          text.overflow,
          isNot(TextOverflow.ellipsis),
          reason: '$name must wrap, never ellipsize',
        );
        // The rendered text fits inside the 360dp screen.
        expect(tester.getRect(finder).right, lessThanOrEqualTo(360));
      }
      // Center total still shown in the donut (also in Month over
      // month below, hence findsWidgets).
      expect(find.text('PKR 65,345'), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });

  group('Profile accounts (Phase 12)', () {
    Future<void> pumpProfile(WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      const data = AppData(
        accounts: [
          Account(
            id: 'cash-1',
            name: 'Cash',
            type: AccountType.cash,
            preset: 'cash',
            openingBalanceMinor: 500000,
          ),
          Account(
            id: 'ep-1',
            name: 'Easypaisa',
            type: AccountType.wallet,
            preset: 'easypaisa',
            openingBalanceMinor: 250000,
          ),
          // Legacy account without a preset still works.
          Account(id: 'old-1', name: 'Purana bank', type: AccountType.checking),
        ],
        settings: AppSettings(onboarded: true),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialDataProvider.overrideWithValue(data),
            sharedPreferencesProvider.overrideWithValue(null),
          ],
          child: MaterialApp(theme: appLightTheme, home: const ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Cash switch is disabled/always ON with lock label', (
      tester,
    ) async {
      await pumpProfile(tester);
      final cashSwitch = find.byKey(const ValueKey('cash_always_on_switch'));
      await tester.scrollUntilVisible(cashSwitch, 200);
      await tester.pumpAndSettle();

      expect(find.text('Always on'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsWidgets);
      final switchWidget = tester.widget<Switch>(cashSwitch);
      expect(switchWidget.value, isTrue);
      expect(
        switchWidget.onChanged,
        isNull,
        reason: 'Cash overview switch must be disabled',
      );

      // Bank/wallet preset rows are honest about manual balances;
      // the legacy preset-less account still renders.
      expect(
        find.textContaining('Manual balance · not connected'),
        findsOneWidget,
      );
      expect(find.text('Purana bank'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Cash edit sheet has no delete and a locked switch', (
      tester,
    ) async {
      await pumpProfile(tester);
      final cashRow = find.text('Cash');
      await tester.scrollUntilVisible(cashRow, 200);
      await tester.pumpAndSettle();
      await tester.tap(cashRow);
      await tester.pumpAndSettle();

      expect(find.text('Edit account'), findsOneWidget);
      expect(find.text('Delete account'), findsNothing);
      final sheetSwitch = find.byKey(
        const ValueKey('cash_always_on_sheet_switch'),
      );
      expect(sheetSwitch, findsOneWidget);
      final tile = tester.widget<SwitchListTile>(sheetSwitch);
      expect(tile.value, isTrue);
      expect(tile.onChanged, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Add account sheet: preset picker prefills the name', (
      tester,
    ) async {
      await pumpProfile(tester);
      final addButton = find.text('Add');
      await tester.scrollUntilVisible(addButton, 200);
      await tester.pumpAndSettle();
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      expect(find.text('Add account'), findsOneWidget);
      expect(find.text('Wallets'), findsOneWidget);
      expect(find.text('Banks'), findsOneWidget);
      expect(
        find.textContaining('bank/wallet se connect nahi hota'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('account_preset_easypaisa')));
      await tester.pumpAndSettle();
      // Name prefilled from the preset, still editable.
      final nameField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'Account name'),
      );
      expect(nameField.controller!.text, 'Easypaisa');
      expect(tester.takeException(), isNull);
    });
  });
}
