// ignore_for_file: prefer_interpolation_to_compose_strings
/// Account deletion (Phase 10).
///
/// Deleting a Supabase auth user needs the service-role key, which
/// must never ship in the app. So the app calls the `delete-account`
/// Edge Function (supabase/functions/delete-account/index.ts): the
/// function verifies the caller's JWT, deletes that user's rows,
/// then deletes the auth user with the admin API. The user id comes
/// from the verified token, never from the request body.
///
/// If the function is not deployed yet, the app says exactly that
/// and deletes nothing — locally or in the cloud. Local cache is
/// cleared only after the server confirms deletion.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/strings.dart';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/theme.dart';
import '../../core/app_state.dart';
import '../../shared/widgets.dart';
import '../auth/auth_providers.dart';

/// Owned tables in deletion order (children first), mirrored from
/// supabase/functions/delete-account/index.ts OWNED_TABLES so a
/// test can pin the FK-safe order: khata_entries before
/// khata_people/accounts/transactions, transactions before
/// accounts, profiles last.
const List<String> accountDeletionTableOrder = [
  'ai_usage',
  'committee_payments',
  'khata_commitments',
  'committees',
  'zakat_records',
  'khata_entries',
  'khata_people',
  'goal_contributions',
  'bills',
  'recurring_transactions',
  'budgets',
  'goals',
  'transactions',
  'accounts',
  'categories',
  'reports',
  'ai_insights',
  'ai_chat_messages',
  'notifications',
  'user_devices',
  'audit_logs',
  'user_entitlements',
  'subscription_events',
  'user_preferences',
  'profiles',
];

sealed class DeletionResult {
  const DeletionResult();
}

class DeletionSuccess extends DeletionResult {
  const DeletionSuccess();
}

class DeletionFailure extends DeletionResult {
  const DeletionFailure(this.message, {this.code});
  final String message;

  /// Machine-readable cause, e.g. 'function_not_deployed'.
  final String? code;
}

abstract interface class AccountDeletionService {
  Future<DeletionResult> deleteAccount();
}

/// Invokes the Edge Function and returns its decoded body.
/// Injectable so tests can fake success/failure without a backend.
typedef DeleteAccountInvoker = Future<dynamic> Function();

class SupabaseAccountDeletionService implements AccountDeletionService {
  SupabaseAccountDeletionService(this._invoke);

  factory SupabaseAccountDeletionService.fromClient(SupabaseClient client) =>
      SupabaseAccountDeletionService(() async {
        final response = await client.functions.invoke(
          'delete-account',
          body: const {'confirm': true},
        );
        return response.data;
      });

  final DeleteAccountInvoker _invoke;

  @override
  Future<DeletionResult> deleteAccount() async {
    try {
      final data = await _invoke();
      if (data is Map && data['deleted'] == true) {
        return const DeletionSuccess();
      }
      return DeletionFailure(
        tr(
          'The server did not confirm deletion, so nothing was deleted. Please try again.',
        ),
        code: 'unconfirmed',
      );
    } on FunctionException catch (e) {
      return DeletionFailure(
        deletionErrorMessage(e.status, e.details),
        code: e.status == 404 ? 'function_not_deployed' : 'http_${e.status}',
      );
    } catch (_) {
      return DeletionFailure(
        tr(
          'Could not reach the server, so nothing was deleted. Check your connection and try again.',
        ),
        code: 'network',
      );
    }
  }
}

/// Accurate, non-generic copy per failure. A 404 means Ahmed has
/// not deployed the function yet — name the exact setup step.
String deletionErrorMessage(int status, dynamic details) {
  final serverMessage = details is Map ? details['error'] : null;
  return switch (status) {
    404 => tr(
      'Account deletion is not set up on the server yet: deploy the delete-account Edge Function (docs/PHASE_10_SETUP.md), then try again. Nothing was deleted.',
    ),
    401 || 403 => tr(
      'Your session has expired. Sign in again, then delete the account. Nothing was deleted.',
    ),
    _ =>
      serverMessage is String && serverMessage.isNotEmpty
          ? trTemplate('{message} Nothing was deleted.', {
              'message': serverMessage,
            })
          : trTemplate(
              'Account deletion failed on the server (error {status}). Nothing was deleted — please try again.',
              {'status': '$status'},
            ),
  };
}

/// Null when Supabase is not configured (guest build): deletion is
/// then honestly unavailable and the UI says so. main() overrides
/// this with the real service when Supabase initializes.
final accountDeletionServiceProvider = Provider<AccountDeletionService?>(
  (ref) => null,
);

/// Type-to-confirm deletion screen. Only reachable signed-in.
/// On server-confirmed success it clears this user's local cache,
/// signs out, and returns to guest mode. On any failure the
/// account and local data stay exactly as they were.
class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _confirmController = TextEditingController();
  bool _deleting = false;
  String? _error;

  bool get _confirmed => _confirmController.text.trim() == 'DELETE';

  @override
  void dispose() {
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    final user = ref.read(authUserProvider).value;
    final service = ref.read(accountDeletionServiceProvider);
    if (user == null || !_confirmed || _deleting) return;
    if (service == null) {
      setState(
        () => _error = tr(
          'Account deletion is not connected in this build (no backend configuration). Nothing was deleted.',
        ),
      );
      return;
    }
    setState(() {
      _deleting = true;
      _error = null;
    });
    final result = await service.deleteAccount();
    if (!mounted) return;
    switch (result) {
      case DeletionFailure(:final message):
        // Account + local data untouched; user can fix and retry.
        setState(() {
          _deleting = false;
          _error = message;
        });
      case DeletionSuccess():
        // Server confirmed: clear this user's local cache, then
        // sign out (best-effort — the auth user no longer exists)
        // and return to guest mode.
        await ref
            .read(appDataProvider.notifier)
            .clearOwnerCacheAfterAccountDeletion(user.id);
        await ref.read(authServiceProvider).signOut();
        if (!mounted) return;
        Navigator.of(context).popUntil((route) => route.isFirst);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(tr('Account deleted. You are in guest mode.')),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authUserProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(tr('Delete account'))),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg + MediaQuery.viewPaddingOf(context).bottom,
        ),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.warning_amber_outlined,
                  size: 32,
                  color: context.negativeColor,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  tr('Delete your account permanently?'),
                  style: context.text.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  trTemplate(
                    'This deletes your account ({email}) and ALL synced data from the server — transactions, budgets, goals, bills and Udhar Khata — and clears this account\'s data from this device. This cannot be undone.\n\nTip: export your data first from Profile → Export my data. Guest data on this device is not touched.',
                    {'email': user?.email ?? ''},
                  ),
                  style: context.text.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  key: const ValueKey('delete_confirm_input'),
                  controller: _confirmController,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: tr('Type DELETE to confirm'),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    _error!,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.negativeColor,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  key: const ValueKey('delete_account_confirm'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.negative,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: _confirmed && !_deleting ? _delete : null,
                  child: _deleting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(tr('Delete my account')),
                ),
                const SizedBox(height: AppSpacing.sm),
                OutlinedButton(
                  onPressed: _deleting
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: Text(tr('Cancel')),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
