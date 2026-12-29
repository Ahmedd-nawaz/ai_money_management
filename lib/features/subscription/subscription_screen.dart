// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';

import '../../app/config/app_config.dart';
import '../../app/theme.dart';
import '../../shared/widgets.dart';
import 'subscription_service.dart';

/// Free vs Premium comparison. Prices are placeholders until approved;
/// billing is not connected in Phase 0 and says so honestly.
class SubscriptionScreen extends StatelessWidget {
  const SubscriptionScreen({super.key});

  static const SubscriptionService _service = NotConnectedSubscriptionService();

  Future<void> _handle(BuildContext context, SubscriptionResult result) async {
    if (result is SubscriptionNotConnected) {
      await showNotConnectedDialog(
        context,
        title: trTemplate('{action} not connected yet', {
          'action': tr(result.action),
        }),
        message: result.message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Plans'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        children: [
          Text(tr('Choose your plan'), style: context.text.headlineSmall),
          const SizedBox(height: AppSpacing.sm),
          Text(
            tr(
              'Core money tracking stays free and your data is always accessible, whatever plan you are on. Premium prices will be announced before billing launches — nothing is charged in this build.',
            ),
            style: context.text.bodySmall,
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final plan in AppConfig.plans) ...[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr(plan.name),
                          style: context.text.titleMedium,
                        ),
                      ),
                      if (plan.id == 'free')
                        Chip(
                          label: Text(tr('Current plan')),
                          visualDensity: VisualDensity.compact,
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(tr(plan.priceLabel), style: context.text.titleLarge),
                      const SizedBox(width: AppSpacing.sm),
                      Text(tr(plan.periodLabel), style: context.text.bodySmall),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  for (final feature in plan.features)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.check, size: 18, color: context.accent),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              tr(feature),
                              style: context.text.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (plan.id != 'free') ...[
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: () async {
                        final result = await _service.purchase(plan.id);
                        if (!context.mounted) return;
                        await _handle(context, result);
                      },
                      child: Text(
                        trTemplate('Choose {plan}', {'plan': tr(plan.name)}),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          OutlinedButton(
            onPressed: () async {
              final result = await _service.restorePurchases();
              if (!context.mounted) return;
              await _handle(context, result);
            },
            child: Text(tr('Restore purchases')),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: () async {
              final result = await _service.manageSubscription();
              if (!context.mounted) return;
              await _handle(context, result);
            },
            child: Text(tr('Manage subscription')),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            tr(
              'When billing launches: exact price, billing period, renewal terms, and any trial will be shown before purchase. Cancellation stays in your App Store / Google Play subscription settings, and Premium features — never your data — are what change if a subscription ends.',
            ),
            style: context.text.bodySmall,
          ),
        ],
      ),
    );
  }
}
