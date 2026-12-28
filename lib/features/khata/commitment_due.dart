import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/widgets.dart';

/// Phase 14 (Ahmed): when an Upcoming dene/lene date arrives, ask
/// "de diye ya nahi?" and only then change the khata. Haan creates
/// the real entry (Mark paid); Abhi nahi snoozes to tomorrow (no
/// balance change, reminder asks again); Cancel ends the
/// commitment. Nothing changes on dismiss/back.
enum CommitmentDueAction { paid, snoozed, cancelled, dismissed }

Future<CommitmentDueAction> showCommitmentDueDialog(
  BuildContext context,
  WidgetRef ref,
  KhataCommitment commitment,
) async {
  final data = ref.read(appDataProvider);
  final person = data.khataPeople
      .where((p) => p.id == commitment.personId)
      .firstOrNull;
  if (person == null || !commitment.isPending) {
    return CommitmentDueAction.dismissed;
  }
  final currency = data.settings.currencyCode;
  final amount = Money.format(commitment.amountMinor, currency);
  final pay = commitment.direction == CommitmentDirection.pay;
  final controller = ref.read(appDataProvider.notifier);
  final action = await showDialog<CommitmentDueAction>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.event_available_outlined),
      title: Text(
        pay
            ? '${person.name} ko $amount de diye?'
            : '${person.name} se $amount mil gaye?',
      ),
      content: Text(
        pay
            ? 'Ye ${formatDate(commitment.dueAt)} ko dene thay. '
                  'Haan kahein to khata entry ban jayegi aur balance '
                  'update ho jayega. Abhi nahi diye to kal phir '
                  'yaad dila dunga.'
            : 'Ye ${formatDate(commitment.dueAt)} ko lene thay. '
                  'Haan kahein to khata entry ban jayegi aur balance '
                  'update ho jayega. Abhi nahi mile to kal phir '
                  'yaad dila dunga.',
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(CommitmentDueAction.cancelled),
          child: const Text('Cancel commitment'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(CommitmentDueAction.snoozed),
          child: const Text('Abhi nahi'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(dialogContext).pop(CommitmentDueAction.paid),
          child: Text(pay ? 'Haan, de diye' : 'Haan, mil gaye'),
        ),
      ],
    ),
  );
  switch (action) {
    case CommitmentDueAction.paid:
      controller.markCommitmentPaid(commitment.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Ho gaya — khata entry ban gayi, balance update ho gaya ✅',
            ),
          ),
        );
      }
    case CommitmentDueAction.snoozed:
      final tomorrow = DateTime.now().add(const Duration(days: 1));
      controller.upsertKhataCommitment(
        commitment.copyWith(
          snoozedUntil: DateTime(tomorrow.year, tomorrow.month, tomorrow.day),
        ),
      );
    case CommitmentDueAction.cancelled:
      controller.upsertKhataCommitment(
        commitment.copyWith(status: CommitmentStatus.cancelled),
      );
      if (context.mounted) {
        showUndoSnackBar(
          context,
          message: 'Upcoming entry cancel kar di',
          onUndo: () => controller.upsertKhataCommitment(
            commitment.copyWith(status: CommitmentStatus.pending),
          ),
        );
      }
    case CommitmentDueAction.dismissed:
    case null:
      break;
  }
  return action ?? CommitmentDueAction.dismissed;
}

/// Banner listing due/overdue commitments awaiting confirmation.
/// Shown on Home and in Udhar Khata; tapping one opens the confirm
/// dialog. Renders nothing when none are due.
class DueCommitmentsBanner extends ConsumerWidget {
  const DueCommitmentsBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final now = DateTime.now();
    final due =
        data.khataCommitments.where((c) => c.needsDueConfirmation(now)).toList()
          ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    if (due.isEmpty) return const SizedBox.shrink();
    final currency = data.settings.currencyCode;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: SectionCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 20,
                  color: context.warningColor,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Confirm karein — waqt aa gaya hai',
                    style: context.text.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final c in due)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(() {
                  final name =
                      data.khataPeople
                          .where((p) => p.id == c.personId)
                          .firstOrNull
                          ?.name ??
                      '';
                  final amount = Money.format(c.amountMinor, currency);
                  return c.direction == CommitmentDirection.pay
                      ? '$name ko $amount de diye?'
                      : '$name se $amount mil gaye?';
                }()),
                subtitle: Text('Due ${formatDate(c.dueAt)}'),
                trailing: const ForwardChevron(),
                onTap: () => showCommitmentDueDialog(context, ref, c),
              ),
          ],
        ),
      ),
    );
  }
}
