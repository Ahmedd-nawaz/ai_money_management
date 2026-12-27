import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/ai_button_label.dart';
import 'app/app.dart';
import 'app/config/app_config.dart';
import 'core/app_state.dart';
import 'features/auth/auth_providers.dart';
import 'features/auth/auth_service.dart';
import 'features/auth/supabase_auth_service.dart';
import 'features/profile/account_deletion.dart';
import 'features/sync/supabase_remote_store.dart';
import 'features/sync/sync_coordinator.dart';
import 'features/sync/sync_engine.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final initialData = await LocalStore.load(prefs);
  // Phase 10: AI button label flips on every cold start
  // ("Ask AI" <-> "Add expense using AI").
  final aiButtonLabel = AiButtonLabel.nextForLaunch(prefs);

  // Phase 3: initialize Supabase only when configured via
  // --dart-define. Any failure (bad values, offline first run) falls
  // back to honest guest mode instead of blocking app start.
  AuthService authService = const NotConnectedAuthService();
  RemoteStore? remoteStore;
  AccountDeletionService? deletionService;
  if (AppConfig.isSupabaseConfigured) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      );
      authService = SupabaseAuthService(Supabase.instance.client);
      // Phase 6A: same client backs core data sync.
      remoteStore = SupabaseRemoteStore(Supabase.instance.client);
      // Phase 10: account deletion via Edge Function.
      deletionService = SupabaseAccountDeletionService.fromClient(
        Supabase.instance.client,
      );
    } catch (e) {
      debugPrint('Supabase init failed, continuing as guest: $e');
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        initialDataProvider.overrideWithValue(initialData),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authServiceProvider.overrideWithValue(authService),
        remoteStoreProvider.overrideWithValue(remoteStore),
        aiButtonLabelProvider.overrideWithValue(aiButtonLabel),
        accountDeletionServiceProvider.overrideWithValue(deletionService),
      ],
      child: const MoneyApp(),
    ),
  );
}
