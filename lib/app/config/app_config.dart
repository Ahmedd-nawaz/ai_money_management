/// Central app configuration.
///
/// Phase 0 is local-first: every external provider flag is off and the
/// UI shows honest "not connected yet" states. Later phases flip these
/// flags as Supabase (auth/database), Resend (email), and RevenueCat
/// (subscriptions) are wired in. See docs/PHASE_0_NOTES.md.
///
/// No secrets live here. Future keys come from environment configuration
/// (see .env.example) and server-side secrets never ship in the app.
abstract final class AppConfig {
  static const String appName = 'AI Money Management';

  // Provider feature flags (all off in Phase 0).
  static const bool supabaseAuthEnabled = false;
  static const bool googleSignInEnabled = false;
  static const bool phoneOtpEnabled = false;
  static const bool emailAuthEnabled = false;
  static const bool bankLinkingEnabled = false;
  static const bool revenueCatEnabled = false;
  static const bool pushNotificationsEnabled = false;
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
