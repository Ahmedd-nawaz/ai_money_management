/// Subscription service boundary.
///
/// Phase 0 ships [NotConnectedSubscriptionService]. A later phase adds
/// a RevenueCat-backed implementation; entitlements will be verified
/// server-side (RevenueCat webhook -> Supabase), never by a local flag
/// alone. Core financial data stays accessible on every plan.
library;

import '../../app/strings.dart';

sealed class SubscriptionResult {
  const SubscriptionResult();
}

class SubscriptionNotConnected extends SubscriptionResult {
  const SubscriptionNotConnected(this.action);

  final String action;

  String get message => trTemplate(
    '{action} is not connected yet. Premium billing arrives with the RevenueCat phase. Until then every core feature stays available and your data is never locked behind a plan.',
    {'action': tr(action)},
  );
}

class SubscriptionActive extends SubscriptionResult {
  const SubscriptionActive(this.entitlementId);
  final String entitlementId;
}

abstract interface class SubscriptionService {
  Future<SubscriptionResult> purchase(String planId);
  Future<SubscriptionResult> restorePurchases();
  Future<SubscriptionResult> manageSubscription();
  Future<bool> hasPremiumEntitlement();
}

class NotConnectedSubscriptionService implements SubscriptionService {
  const NotConnectedSubscriptionService();

  @override
  Future<SubscriptionResult> purchase(String planId) async =>
      const SubscriptionNotConnected('Premium purchase');

  @override
  Future<SubscriptionResult> restorePurchases() async =>
      const SubscriptionNotConnected('Restore purchases');

  @override
  Future<SubscriptionResult> manageSubscription() async =>
      const SubscriptionNotConnected('Manage subscription');

  @override
  Future<bool> hasPremiumEntitlement() async => false;
}
