// ignore_for_file: prefer_interpolation_to_compose_strings
import 'dart:math' as math;

import '../../app/strings.dart';

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/models.dart';
import '../core/money.dart';

/// Brand mark: deep-green rounded square + mint wallet glyph
/// (same as launcher/splash icon). One widget so splash, welcome
/// and auth headers can never drift apart.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'AI Money Management',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0xFF175E4D),
          borderRadius: BorderRadius.circular(size * 0.27),
        ),
        child: Icon(
          Icons.account_balance_wallet_outlined,
          size: size * 0.5,
          color: const Color(0xFF8BCEB8),
        ),
      ),
    );
  }
}

/// Shows a snackbar with an Undo action.
///
/// The messenger is captured BEFORE the caller pops its sheet/route,
/// and [onUndo] must close over already-read objects (e.g. the
/// AppDataController), never over a WidgetRef or BuildContext of a
/// widget that is about to be disposed. The old inline snackbars
/// captured `ref` from the Add sheet / detail screen; by the time
/// Undo was tapped that widget was unmounted and Riverpod threw
/// "Using ref when a widget is about to or has been unmounted",
/// so Undo silently did nothing on device (Ahmed, 2026-12-27).
void showUndoSnackBar(
  BuildContext context, {
  required String message,
  required VoidCallback onUndo,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message),
      // Long enough to read and reach, short of lingering.
      duration: const Duration(seconds: 6),
      action: SnackBarAction(label: tr('Undo'), onPressed: onUndo),
    ),
  );
}

/// Bottom padding for bottom-sheet content: standard spacing plus
/// the system navigation bar inset, so the last button is never
/// hidden behind Android's navigation buttons (Ahmed, 2026-12-27).
/// `useSafeArea: true` on showModalBottomSheet does not pad the
/// sheet's bottom edge, and viewInsets only covers the keyboard.
double sheetBottomPadding(BuildContext context) =>
    AppSpacing.xl + MediaQuery.viewPaddingOf(context).bottom;

/// Outer bottom inset for a sheet: whichever is larger, the
/// keyboard or the system navigation bar.
double sheetOuterBottomInset(BuildContext context) => math.max(
  MediaQuery.viewInsetsOf(context).bottom,
  MediaQuery.viewPaddingOf(context).bottom,
);

enum DialogChoiceKind { primary, secondary, destructive }

/// Phase 17: one full-width stacked dialog choice. Long localized
/// labels (Urdu/Roman/English, large text) get the whole dialog
/// width and a 52dp target instead of sharing an actions row.
/// Destructive is outlined in the negative color with a delete
/// icon — distinct by shape + icon + text, never color alone.
class DialogChoiceButton extends StatelessWidget {
  const DialogChoiceButton({
    super.key,
    required this.label,
    required this.icon,
    required this.kind,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final DialogChoiceKind kind;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = switch (kind) {
      DialogChoiceKind.primary => FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
      ),
      DialogChoiceKind.secondary => OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
      ),
      DialogChoiceKind.destructive => OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: context.negativeColor,
        side: BorderSide(color: context.negativeColor),
      ),
    };
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 20),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(label, textAlign: TextAlign.center)),
      ],
    );
    return Semantics(
      button: true,
      label: label,
      child: kind == DialogChoiceKind.primary
          ? FilledButton(style: style, onPressed: onPressed, child: child)
          : OutlinedButton(style: style, onPressed: onPressed, child: child),
    );
  }
}

/// Guards a data-entry bottom sheet against accidental dismissal
/// (Ahmed, 2026-12-27: a stray slide-down wiped the whole budget /
/// goal / bill form). Pair with `isDismissible: false` +
/// `enableDrag: false` on showModalBottomSheet so swipe and
/// scrim-tap cannot close it; the explicit close button and the
/// system back button land here and ask before discarding a dirty
/// form. Saving still pops directly (Navigator.pop is the
/// documented PopScope escape), so Add/Save is never blocked.
class FormSheetGuard extends StatelessWidget {
  const FormSheetGuard({
    super.key,
    required this.isDirty,
    this.onSave,
    required this.child,
  });

  /// Read at close time, so it sees the latest field values.
  final bool Function() isDirty;

  /// Phase 14 (Ahmed): back/X on a dirty form asks "entry save
  /// karein ya delete kar dein?" — Save entry / Discard / Keep
  /// editing. [onSave] runs the sheet's own save (validation +
  /// pop); if validation fails the sheet simply stays open.
  final void Function(BuildContext context)? onSave;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (!isDirty()) {
          Navigator.of(context).pop();
          return;
        }
        // Phase 17 (Ahmed): the old AlertDialog squeezed three
        // long localized labels into one actions row — they
        // wrapped/overflowed and were hard to tap, and the second
        // sentence was hardcoded Roman Urdu in every language.
        // Now: clear stacked full-width choices, 52dp+, primary
        // first, destructive last and visually distinct.
        final choice = await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            // Large text / narrow screens: content scrolls instead
            // of overflowing (Phase 17 widget test at 320dp, 2x).
            scrollable: true,
            title: Text(tr('Save this entry?')),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr(
                    'You have typed something that has not been saved yet. Save it, keep editing, or delete it?',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (onSave != null) ...[
                  DialogChoiceButton(
                    key: const ValueKey('dirty_save'),
                    label: tr('Save entry'),
                    icon: Icons.check,
                    kind: DialogChoiceKind.primary,
                    onPressed: () => Navigator.of(dialogContext).pop('save'),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                DialogChoiceButton(
                  key: const ValueKey('dirty_keep'),
                  label: tr('Keep editing'),
                  icon: Icons.edit_outlined,
                  kind: DialogChoiceKind.secondary,
                  onPressed: () => Navigator.of(dialogContext).pop('keep'),
                ),
                const SizedBox(height: AppSpacing.sm),
                DialogChoiceButton(
                  key: const ValueKey('dirty_delete'),
                  label: tr('Delete it'),
                  icon: Icons.delete_outline,
                  kind: DialogChoiceKind.destructive,
                  onPressed: () => Navigator.of(dialogContext).pop('discard'),
                ),
              ],
            ),
          ),
        );
        if (!context.mounted) return;
        if (choice == 'discard') {
          Navigator.of(context).pop();
        } else if (choice == 'save') {
          onSave?.call(context);
        }
      },
      child: child,
    );
  }
}

/// Sheet title row with an explicit close (X) button. Closing goes
/// through maybePop so [FormSheetGuard] can ask about discarding.
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: context.text.titleLarge)),
        IconButton(
          icon: const Icon(Icons.close),
          tooltip: tr('Close'),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ],
    );
  }
}

/// Slim grouped surface used instead of heavy dashboard cards.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: padding ?? const EdgeInsets.all(AppSpacing.lg),
        child: child,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
    this.actionSemanticLabel,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Screen-reader name when [actionLabel] alone is ambiguous
  /// (five identical "Add" buttons, audit F7).
  final String? actionSemanticLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.text.titleMedium),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                // Full 48dp touch target (was a 32dp shrink-wrapped
                // target, below platform guidance).
                minimumSize: const Size(48, 48),
              ),
              child: Semantics(
                label: actionSemanticLabel,
                child: Text(actionLabel!),
              ),
            ),
        ],
      ),
    );
  }
}

/// Money text with tabular figures. [signedMinor] colours income/refunds
/// with the muted positive tone only when [colorize] is true; expenses
/// stay in primary text (calm, non-judgmental).
class MoneyText extends StatelessWidget {
  const MoneyText(
    this.minor, {
    super.key,
    required this.currencyCode,
    this.style,
    this.showSign = false,
    this.colorize = false,
  });

  final int minor;
  final String currencyCode;
  final TextStyle? style;
  final bool showSign;
  final bool colorize;

  @override
  Widget build(BuildContext context) {
    final base = style ?? context.text.bodyMedium;
    final color = colorize && minor > 0 ? context.positiveColor : base?.color;
    return Text(
      Money.format(minor, currencyCode, showSign: showSign),
      style: base?.copyWith(
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Phase 15 alive feedback: balance counts smoothly to its new
/// value ONLY when it actually changes (research: animation must
/// communicate a state change, not decorate). Reduced-motion
/// users get the final number immediately.
class AnimatedMoneyText extends StatelessWidget {
  const AnimatedMoneyText(
    this.minor, {
    super.key,
    required this.currencyCode,
    this.style,
  });

  final int minor;
  final String currencyCode;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return MoneyText(minor, currencyCode: currencyCode, style: style);
    }
    return TweenAnimationBuilder<int>(
      tween: IntTween(begin: minor, end: minor),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) =>
          MoneyText(value, currencyCode: currencyCode, style: style),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Compact form for empty states inside a card on a scrolling
  /// screen, where the full-size version wastes vertical space and
  /// pushes real content below the fold. The full form remains for
  /// whole-screen empty states.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.lg : AppSpacing.xl,
        vertical: compact ? AppSpacing.lg : AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: compact ? 28 : 36, color: context.secondaryText),
          SizedBox(height: compact ? AppSpacing.sm : AppSpacing.md),
          Text(
            title,
            style: context.text.titleSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            message,
            style: context.text.bodySmall,
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.lg),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}

/// Consistent outline icon per category (one icon family).
IconData categoryIcon(String category) => switch (category) {
  'Food & Dining' => Icons.restaurant_outlined,
  'Groceries' => Icons.shopping_basket_outlined,
  'Transport' => Icons.directions_car_outlined,
  'Rent & Home' => Icons.home_outlined,
  'Bills & Utilities' => Icons.receipt_long_outlined,
  'Shopping' => Icons.shopping_bag_outlined,
  'Health' => Icons.favorite_border,
  'Education' => Icons.school_outlined,
  'Entertainment' => Icons.movie_outlined,
  'Travel' => Icons.flight_outlined,
  'Salary' => Icons.work_outline,
  'Business' => Icons.business_center_outlined,
  'Transfer' => Icons.swap_horiz_outlined,
  _ => Icons.category_outlined,
};

IconData accountIcon(AccountType type) => switch (type) {
  AccountType.checking => Icons.account_balance_outlined,
  AccountType.savings => Icons.savings_outlined,
  AccountType.creditCard => Icons.credit_card_outlined,
  AccountType.cash => Icons.payments_outlined,
  AccountType.wallet => Icons.account_balance_wallet_outlined,
};

/// One scannable transaction row: icon, name, signed amount.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.currencyCode,
    this.onTap,
    this.showDate = false,
  });

  final Transaction transaction;
  final String currencyCode;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final t = transaction;
    final subtitle = [
      t.category,
      if (t.status == TxStatus.pending) 'Pending',
      if (showDate) formatDate(t.date),
    ].join(' · ');
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: CircleAvatar(
        radius: 19,
        backgroundColor: context.scheme.surfaceContainerHighest,
        child: Icon(
          categoryIcon(t.category),
          size: 19,
          color: context.secondaryText,
        ),
      ),
      title: Text(
        t.name,
        style: context.text.bodyLarge,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(subtitle, style: context.text.bodySmall),
      trailing: MoneyText(
        t.signedMinor,
        currencyCode: currencyCode,
        showSign: true,
        colorize: true,
        style: context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    );
  }
}

/// Label/value row used in breakdowns and detail screens.
class DetailRow extends StatelessWidget {
  const DetailRow({
    super.key,
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = emphasize
        ? context.text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)
        : context.text.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: emphasize
                  ? style
                  : context.text.bodyMedium?.copyWith(
                      color: context.secondaryText,
                    ),
            ),
          ),
          Text(
            value,
            style: style?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Honest "provider not connected yet" dialog used by auth/subscription
/// flows in Phase 0. Never fakes success.
Future<void> showNotConnectedDialog(
  BuildContext context, {
  required String title,
  required String message,
}) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.cloud_off_outlined),
      title: Text(title),
      content: Text(message),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(tr('Got it')),
        ),
      ],
    ),
  );
}

Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message),
          const SizedBox(height: AppSpacing.lg),
          DialogChoiceButton(
            label: confirmLabel,
            icon: destructive ? Icons.delete_outline : Icons.check,
            kind: destructive
                ? DialogChoiceKind.destructive
                : DialogChoiceKind.primary,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: AppSpacing.sm),
          DialogChoiceButton(
            label: tr('Cancel'),
            icon: Icons.close,
            kind: DialogChoiceKind.secondary,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    ),
  );
  return result ?? false;
}

/// Chevron that points "forward" in both LTR and RTL (Phase 14
/// design audit: a right chevron in Urdu mode points backwards).
class ForwardChevron extends StatelessWidget {
  const ForwardChevron({super.key, this.size = 20});

  final double size;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Transform.flip(
      flipX: rtl,
      child: Icon(Icons.chevron_right, size: size),
    );
  }
}
