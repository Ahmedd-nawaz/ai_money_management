import 'dart:convert';

import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('persistence is debounced and coalesces rapid changes', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        initialDataProvider.overrideWithValue(AppData.initial()),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(appDataProvider.notifier);
    controller.updateSettings(
      container.read(appDataProvider).settings.copyWith(appearance: 'dark'),
    );
    controller.updateSettings(
      container.read(appDataProvider).settings.copyWith(currencyCode: 'USD'),
    );

    // Nothing written yet: the two changes coalesce into one save.
    expect(prefs.getString('app_data_v1'), isNull);

    await Future<void>.delayed(const Duration(milliseconds: 450));

    final raw = prefs.getString('app_data_v1');
    expect(raw, isNotNull);
    final saved = AppData.fromJson(jsonDecode(raw!) as Map<String, dynamic>);
    expect(saved.settings.appearance, 'dark');
    expect(saved.settings.currencyCode, 'USD');
  });
}
