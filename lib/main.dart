import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final initialData = await LocalStore.load(prefs);
  runApp(
    ProviderScope(
      overrides: [
        initialDataProvider.overrideWithValue(initialData),
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const MoneyApp(),
    ),
  );
}
