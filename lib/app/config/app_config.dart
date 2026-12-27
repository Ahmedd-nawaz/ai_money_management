/// Central app configuration.
///
/// Phase 3 wires Supabase email auth behind build-time configuration:
///
///   flutter run \
///     --dart-define=SUPABASE_URL=https://YOUR-PROJECT-REF.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=YOUR-ANON-OR-PUBLISHABLE-KEY
///
/// Why --dart-define instead of a bundled .env file: values are supplied
/// by Ahmed locally (or by CI) at build/run time, nothing secret-shaped
/// is committed or shipped as an asset, and an unconfigured build simply
/// stays in honest guest mode. The anon/publishable key is client-safe
/// only because Row Level Security protects every table; the
/// service-role/secret key must NEVER be passed to the app. See
/// docs/PHASE_3_SETUP.md. A VS Code launch config with placeholder
/// values lives in .vscode/launch.json.
abstract final class AppConfig {
  static const String appName = 'AI Money Management';

  // Supabase connection (empty unless supplied via --dart-define).
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  // Google sign-in (Phase 4). The WEB client ID is the serverClientId
  // google_sign_in needs so the ID token audience matches what
  // Supabase verifies; the iOS client ID is only used on iOS.
  // Client IDs are identifiers, not secrets — the client SECRET
  // lives only in the Supabase dashboard. See docs/PHASE_4_SETUP.md.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );

  // Gemini AI (Phase 8, TESTING ONLY). Ahmed supplies his own free
  // Google AI Studio key locally via --dart-define=GEMINI_API_KEY.
  // A client-embedded key can be extracted from the app binary, so
  // this is acceptable only for his own testing build; production
  // must proxy through a Supabase Edge Function with the key as a
  // server secret (docs/PHASE_8_SETUP.md). Never commit a real key.
  static const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

  /// Model is configurable because free-tier model availability
  /// changes (Gemini 2.5 was retired for new projects in Dec 2026).
  /// Default is the current free-tier Flash-Lite; override with
  /// --dart-define=GEMINI_MODEL=... if Google moves the free tier.
  static const String geminiModel = String.fromEnvironment(
    'GEMINI_MODEL',
    defaultValue: 'gemini-3.5-flash-lite',
  );

  static bool isValidGeminiConfig(String key, String model) {
    final k = key.trim();
    if (k.length < 20 || k.contains('<') || k.contains(' ')) return false;
    if (k.toUpperCase().contains('YOUR')) return false;
    return RegExp(r'^[a-z0-9][a-z0-9.\-]*$').hasMatch(model.trim());
  }

  static bool get geminiAiEnabled =>
      isValidGeminiConfig(geminiApiKey, geminiModel);

  /// Plausible Google OAuth client ID; rejects placeholders.
  static bool isValidGoogleClientId(String value) {
    final v = value.trim();
    return v.endsWith('.apps.googleusercontent.com') &&
        !v.toUpperCase().contains('YOUR') &&
        v.length > '.apps.googleusercontent.com'.length + 8;
  }

  /// Deep link Supabase auth emails redirect back to. Must match the
  /// Android intent filter / iOS URL scheme and the Redirect URLs
  /// allow-list in the Supabase dashboard (docs/PHASE_3_SETUP.md).
  static const String authRedirectUrl =
      'com.ahmed.aimoneymanagement://login-callback';

  /// True only when plausible Supabase values were supplied at build
  /// time. When false the app runs fully in guest/manual mode and auth
  /// screens show the honest "not connected yet" state.
  static bool get isSupabaseConfigured =>
      isValidSupabaseConfig(supabaseUrl, supabaseAnonKey);

  /// Pure validation, unit-tested: an https Supabase URL and a
  /// non-trivial key. Rejects placeholders and obvious mistakes so a
  /// half-configured build degrades to guest mode instead of crashing.
  static bool isValidSupabaseConfig(String url, String key) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      return false;
    }
    final trimmedKey = key.trim();
    if (trimmedKey.length < 20 || trimmedKey.contains('<')) return false;
    if (trimmedKey.toUpperCase().contains('YOUR-') ||
        url.toUpperCase().contains('YOUR-')) {
      return false;
    }
    // Never accept a secret/service-role key in the client.
    if (trimmedKey.startsWith('sb_secret_')) return false;
    return true;
  }

  // Provider feature flags. Email/Google auth follow configuration;
  // the rest arrive in later phases (phone 5, RevenueCat 7).
  static bool get supabaseAuthEnabled => isSupabaseConfigured;
  static bool get emailAuthEnabled => isSupabaseConfigured;
  static bool get googleSignInEnabled =>
      isSupabaseConfigured && isValidGoogleClientId(googleWebClientId);
  static const bool phoneOtpEnabled = false;
  static const bool bankLinkingEnabled = false;
  static const bool revenueCatEnabled = false;
  static const bool pushNotificationsEnabled = false;

  /// Server-proxied AI (production path) is not built yet; Phase 8
  /// uses the testing-only direct Gemini key above.
  static const bool backendAiEnabled = false;

  /// The single Premium entitlement identifier (RevenueCat, later phase).
  static const String premiumEntitlementId = 'premium';

  /// Subscription plans. Prices are placeholders until Ahmed approves
  /// final pricing — never invent prices in the UI.
  static const List<PlanConfig> plans = [
    PlanConfig(
      id: 'free',
      name: 'Free',
      priceLabel: 'Free',
      periodLabel: 'forever',
      features: [
        'Money overview and available-to-spend',
        'Manual income and expense tracking',
        'Basic categories and reports',
        'Budgets, goals, and bills',
        'AI answers from your recorded data',
      ],
    ),
    PlanConfig(
      id: 'premium_monthly',
      name: 'Premium Monthly',
      priceLabel: 'Price to be announced',
      periodLabel: 'per month',
      features: [
        'Everything in Free',
        'Expanded budgets and savings goals',
        'Advanced reports and insights',
        'Recurring-payment and subscription tracking',
        'Configurable alerts',
        'Enhanced AI assistance',
      ],
    ),
    PlanConfig(
      id: 'premium_annual',
      name: 'Premium Annual',
      priceLabel: 'Price to be announced',
      periodLabel: 'per year',
      features: [
        'Everything in Premium Monthly',
        'Annual billing (savings disclosed before purchase)',
      ],
    ),
  ];
}

class PlanConfig {
  const PlanConfig({
    required this.id,
    required this.name,
    required this.priceLabel,
    required this.periodLabel,
    required this.features,
  });

  final String id;
  final String name;
  final String priceLabel;
  final String periodLabel;
  final List<String> features;
}
