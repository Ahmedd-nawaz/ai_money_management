// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:material_ui/material_ui.dart';

import 'app/strings.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/ai_button_label.dart';
import 'app/app.dart';
import 'app/config/app_config.dart';
import 'app/theme.dart';
import 'core/app_state.dart';
import 'features/auth/auth_providers.dart';
import 'features/auth/auth_service.dart';
import 'features/auth/supabase_auth_service.dart';
import 'features/profile/account_deletion.dart';
import 'features/sync/supabase_remote_store.dart';
import 'features/sync/sync_coordinator.dart';
import 'features/sync/sync_engine.dart';
import 'shared/widgets.dart' show AppLogo;

/// Phase 10 fix (Ahmed): no more black screen on open. The native
/// splash (app background + centered icon, light and dark) hands
/// over to this branded Flutter loading screen while preferences
/// and Supabase initialize, then the app appears.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Bootstrap());
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();

  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late final Future<Widget> _app = _init();

  Future<Widget> _init() async {
    // Phase 14: keep the branded loading screen (app name +
    // loader) visible briefly instead of a flash of logo.
    final minSplash = Future<void>.delayed(const Duration(milliseconds: 900));
    final prefs = await SharedPreferences.getInstance();
    final initialData = await LocalStore.load(prefs);
    // Phase 17 splash: apply the saved language immediately so the
    // loading screen tagline is already in the user's language.
    currentAppLanguage = initialData.settings.language;
    if (mounted) setState(() {});
    // Phase 10: AI button label flips on every cold start
    // ("Ask AI" <-> "Add expense using AI").
    final aiButtonLabel = AiButtonLabel.nextForLaunch(prefs);

    // Phase 3: initialize Supabase only when configured via
    // --dart-define. Any failure (bad values, offline first run)
    // falls back to honest guest mode instead of blocking start.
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
        remoteStore = SupabaseRemoteStore(Supabase.instance.client);
        deletionService = SupabaseAccountDeletionService.fromClient(
          Supabase.instance.client,
        );
      } catch (e) {
        debugPrint('Supabase init failed, continuing as guest: $e');
      }
    }

    await minSplash;
    return ProviderScope(
      overrides: [
        initialDataProvider.overrideWithValue(initialData),
        sharedPreferencesProvider.overrideWithValue(prefs),
        authServiceProvider.overrideWithValue(authService),
        remoteStoreProvider.overrideWithValue(remoteStore),
        aiButtonLabelProvider.overrideWithValue(aiButtonLabel),
        accountDeletionServiceProvider.overrideWithValue(deletionService),
      ],
      child: const MoneyApp(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _app,
      builder: (context, snapshot) {
        if (snapshot.hasData) return snapshot.data!;
        // Loading (or an unexpected init error): branded splash
        // following the system light/dark appearance.
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: appLightTheme,
          darkTheme: appDarkTheme,
          home: const AppLoadingScreen(),
        );
      },
    );
  }
}

/// Branded loading screen shown while the app restores the
/// session and local data. Background matches the app theme in
/// both modes — never a black flash.
class AppLoadingScreen extends StatelessWidget {
  const AppLoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Phase 17 (Ahmed: loader + app name under logo not showing):
    // logo, then the app name directly under it, then the tagline,
    // then a clearly visible spinning loader under the name. The
    // native Android 12 splash before this is icon-only by OS
    // design; this Flutter screen is the first frame we control.
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppLogo(size: 96),
              const SizedBox(height: AppSpacing.lg),
              Text(
                AppConfig.appName,
                style: context.text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                tr('Ledger · Committee · Zakat'),
                style: context.text.bodyMedium?.copyWith(
                  color: context.secondaryText,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.xl),
              Semantics(
                label: tr('Loading'),
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    color: context.accent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
