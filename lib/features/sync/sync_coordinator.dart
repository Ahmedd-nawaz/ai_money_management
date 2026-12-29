/// Sync coordinator (Phase 6A core + 6B planning): owns per-user cache switching,
/// guest-data claiming, the offline queue (persisted [SyncMeta]),
/// and when syncs run (sign-in, app start with a restored session,
/// debounced after edits, app resume, manual "Sync now", and a
/// retry timer after an offline failure).
///
/// Sign-out switches the visible cache back to the guest document,
/// so a signed-in user's data is never visible to the next user or
/// guest on the device. Their cache + pending queue stay stored
/// under their own keys and resume on next sign-in.
library;

import 'dart:async';

import '../../app/strings.dart';

import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/app_state.dart';
import '../../core/models.dart';
import '../auth/auth_providers.dart';
import '../auth/auth_service.dart';
import 'sync_engine.dart';

/// Overridden in main() when Supabase is configured.
final remoteStoreProvider = Provider<RemoteStore?>((ref) => null);

enum SyncState {
  guest,
  notConnected,
  syncing,
  synced,

  /// Core synced; planning/khata paused until migrations 09+10 are
  /// applied. Calm state, not an error (Phase 9).
  partial,
  offline,
  error,
}

class SyncStatusInfo {
  const SyncStatusInfo({
    required this.state,
    this.message,
    this.lastSyncedAt,
    this.pendingCount = 0,
  });
  final SyncState state;
  final String? message;
  final DateTime? lastSyncedAt;
  final int pendingCount;
}

class SyncStatusNotifier extends Notifier<SyncStatusInfo> {
  @override
  SyncStatusInfo build() => const SyncStatusInfo(state: SyncState.guest);
  void set(SyncStatusInfo info) => state = info;
}

final syncStatusProvider = NotifierProvider<SyncStatusNotifier, SyncStatusInfo>(
  SyncStatusNotifier.new,
);

final syncCoordinatorProvider = Provider<SyncCoordinator>((ref) {
  final coordinator = SyncCoordinator(ref);
  ref.onDispose(coordinator.dispose);
  coordinator.start();
  return coordinator;
});

class SyncCoordinator {
  SyncCoordinator(this._ref);

  final Ref _ref;
  SyncMeta _meta = SyncMeta();
  Timer? _debounce;
  Timer? _retry;
  AppLifecycleListener? _lifecycle;
  bool _syncing = false;
  bool _rerunRequested = false;
  Future<void> _chain = Future.value();

  AppDataController get _controller => _ref.read(appDataProvider.notifier);
  SharedPreferences? get _prefs => _ref.read(sharedPreferencesProvider);
  RemoteStore? get _remote => _ref.read(remoteStoreProvider);

  void start() {
    _controller.onCoreChange = _onCoreChange;
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_controller.ownerId != null) syncNow();
      },
    );
    _ref.listen<AsyncValue<AuthUserInfo?>>(authUserProvider, (previous, next) {
      final user = next.value;
      // Serialize owner switches so a fast sign-out/in cannot race.
      _chain = _chain.then((_) => _onAuthChanged(user));
    }, fireImmediately: true);
  }

  void dispose() {
    _debounce?.cancel();
    _retry?.cancel();
    _lifecycle?.dispose();
    try {
      if (_controller.onCoreChange == _onCoreChange) {
        _controller.onCoreChange = null;
      }
    } catch (_) {
      // Container already tearing down; nothing to unregister.
    }
  }

  // ---- Owner switching / guest claim ------------------------------------

  Future<void> _onAuthChanged(AuthUserInfo? user) async {
    final prefs = _prefs;
    if (user == null) {
      if (_controller.ownerId != null) {
        final guest = prefs == null
            ? AppData.initial()
            : await LocalStore.load(prefs);
        _controller.switchOwner(null, guest);
        _meta = SyncMeta();
      }
      _setStatus(const SyncStatusInfo(state: SyncState.guest));
      return;
    }
    if (_controller.ownerId == user.id) return;
    if (prefs == null) return;

    _meta = _loadMeta(prefs, user.id);
    final existing = LocalStore.hasData(prefs, user.id)
        ? await LocalStore.load(prefs, ownerId: user.id)
        : null;
    // Guest document: current state when coming from guest mode,
    // otherwise whatever is stored under the guest key.
    final guest = _controller.ownerId == null
        ? _ref.read(appDataProvider)
        : await LocalStore.load(prefs);
    final merge = mergeGuestIntoUser(
      guest: guest,
      existing: existing,
      userId: user.id,
    );
    _meta.dirtyAccountIds.addAll(merge.dirtyAccountIds);
    _meta.dirtyTransactionIds.addAll(merge.dirtyTransactionIds);
    _meta.dirtyBudgetIds.addAll(merge.dirtyBudgetIds);
    _meta.dirtyGoalIds.addAll(merge.dirtyGoalIds);
    _meta.dirtyBillIds.addAll(merge.dirtyBillIds);
    _meta.dirtyKhataPersonIds.addAll(merge.dirtyKhataPersonIds);
    _meta.dirtyKhataEntryIds.addAll(merge.dirtyKhataEntryIds);
    // Phase 14 fix: guest-claimed Phase 13 records must queue too.
    _meta.dirtyRecordIds.addAll(merge.dirtyRecordIds);
    if (merge.preferencesDirty) {
      _meta.preferencesDirty = true;
      _meta.preferencesUpdatedAt ??= DateTime.now();
    }
    if (merge.guestHadData) _meta.guestClaimPending = true;
    _controller.switchOwner(user.id, merge.data);
    _saveMeta();
    await syncNow();
  }

  // ---- Local changes ------------------------------------------------------

  void _onCoreChange(CoreChange change) {
    final ownerId = _controller.ownerId;
    if (ownerId == null) return; // guest edits stay guest-local
    final now = DateTime.now();
    for (final id in change.accountIds) {
      _meta.accountTombstones.remove(id); // undo of a delete
      _meta.dirtyAccountIds.add(id);
    }
    for (final id in change.transactionIds) {
      _meta.transactionTombstones.remove(id);
      _meta.dirtyTransactionIds.add(id);
    }
    for (final account in change.deletedAccounts) {
      _meta.dirtyAccountIds.remove(account.id);
      _meta.accountTombstones[account.id] = AccountTombstone(
        account: account,
        deletedAt: now,
      );
    }
    for (final tx in change.deletedTransactions) {
      _meta.dirtyTransactionIds.remove(tx.id);
      _meta.transactionTombstones[tx.id] = TransactionTombstone(
        transaction: tx,
        deletedAt: now,
      );
    }
    for (final id in change.budgetIds) {
      _meta.budgetTombstones.remove(id);
      _meta.dirtyBudgetIds.add(id);
    }
    for (final id in change.goalIds) {
      _meta.goalTombstones.remove(id);
      _meta.dirtyGoalIds.add(id);
    }
    for (final id in change.billIds) {
      _meta.billTombstones.remove(id);
      _meta.dirtyBillIds.add(id);
    }
    for (final budget in change.deletedBudgets) {
      _meta.dirtyBudgetIds.remove(budget.id);
      _meta.budgetTombstones[budget.id] = BudgetTombstone(
        budget: budget,
        deletedAt: now,
      );
    }
    for (final goal in change.deletedGoals) {
      _meta.dirtyGoalIds.remove(goal.id);
      _meta.goalTombstones[goal.id] = GoalTombstone(goal: goal, deletedAt: now);
    }
    for (final bill in change.deletedBills) {
      _meta.dirtyBillIds.remove(bill.id);
      _meta.billTombstones[bill.id] = BillTombstone(bill: bill, deletedAt: now);
    }
    for (final id in change.khataPersonIds) {
      _meta.khataPersonTombstones.remove(id);
      _meta.dirtyKhataPersonIds.add(id);
    }
    for (final id in change.khataEntryIds) {
      _meta.khataEntryTombstones.remove(id);
      _meta.dirtyKhataEntryIds.add(id);
    }
    for (final person in change.deletedKhataPeople) {
      _meta.dirtyKhataPersonIds.remove(person.id);
      _meta.khataPersonTombstones[person.id] = KhataPersonTombstone(
        person: person,
        deletedAt: now,
      );
    }
    for (final entry in change.deletedKhataEntries) {
      _meta.dirtyKhataEntryIds.remove(entry.id);
      _meta.khataEntryTombstones[entry.id] = KhataEntryTombstone(
        entry: entry,
        deletedAt: now,
      );
    }
    // Phase 14 fix (Ahmed: Mark paid entry came back): Phase 13
    // record edits/deletes were emitted by the controller but
    // never queued here, so a paid commitment was not dirty, the
    // cloud's still-pending row won the next merge, and the
    // Upcoming entry resurrected. Queue them like every other
    // record kind.
    for (final key in change.recordIds) {
      _meta.recordTombstones.remove(key); // undo of a delete
      _meta.dirtyRecordIds.add(key);
    }
    for (final deleted in change.deletedRecords) {
      final key = '${deleted.kind}:${deleted.payload['id']}';
      _meta.dirtyRecordIds.remove(key);
      _meta.recordTombstones[key] = RecordTombstone(
        kind: deleted.kind,
        payload: deleted.payload,
        deletedAt: now,
      );
    }
    if (change.preferencesChanged) {
      _meta.preferencesDirty = true;
      _meta.preferencesUpdatedAt = now;
    }
    _saveMeta();
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 2), syncNow);
  }

  /// "Delete data on this device" while signed in (Phase 10 fix):
  /// clear the local cache AND the persisted sync queue, then pull
  /// the full cloud copy back. Nothing is tombstoned, so cloud
  /// rows are never soft-deleted by a local wipe. Guest mode falls
  /// back to the permanent guest wipe.
  Future<void> wipeLocalDataAndRedownload() async {
    if (_controller.ownerId == null) {
      _controller.deleteAllData();
      return;
    }
    _debounce?.cancel();
    _retry?.cancel();
    _meta = SyncMeta();
    _saveMeta();
    _controller.wipeLocalCacheOnly();
    await syncNow();
  }

  // ---- Sync ----------------------------------------------------------------

  Future<void> syncNow() async {
    final ownerId = _controller.ownerId;
    if (ownerId == null) return;
    final remote = _remote;
    if (remote == null) {
      _setStatus(const SyncStatusInfo(state: SyncState.notConnected));
      return;
    }
    if (_syncing) {
      _rerunRequested = true;
      return;
    }
    _syncing = true;
    _setStatus(
      SyncStatusInfo(
        state: SyncState.syncing,
        lastSyncedAt: _meta.lastSyncedAt,
        pendingCount: _pendingCount,
      ),
    );
    final localBefore = _ref.read(appDataProvider);
    // Work on a copy: if sync fails, the persisted queue is intact.
    final metaCopy = SyncMeta.fromJson(_meta.toJson());
    try {
      final outcome = await SyncEngine(remote).sync(
        local: localBefore,
        meta: metaCopy,
        userId: ownerId,
        now: DateTime.now(),
      );
      final editedDuringSync = !identical(
        _ref.read(appDataProvider),
        localBefore,
      );
      if (editedDuringSync) {
        // Keep the user's in-flight edits and their dirty marks;
        // pulled changes arrive on the rerun below.
        _meta.knownAccountIds
          ..clear()
          ..addAll(metaCopy.knownAccountIds);
        _meta.knownTransactionIds
          ..clear()
          ..addAll(metaCopy.knownTransactionIds);
        _meta.knownBudgetIds
          ..clear()
          ..addAll(metaCopy.knownBudgetIds);
        _meta.knownGoalIds
          ..clear()
          ..addAll(metaCopy.knownGoalIds);
        _meta.knownBillIds
          ..clear()
          ..addAll(metaCopy.knownBillIds);
        _meta.knownKhataPersonIds
          ..clear()
          ..addAll(metaCopy.knownKhataPersonIds);
        _meta.knownKhataEntryIds
          ..clear()
          ..addAll(metaCopy.knownKhataEntryIds);
        _meta.knownRecordIds
          ..clear()
          ..addAll(metaCopy.knownRecordIds);
        _meta.lastSyncedAt = metaCopy.lastSyncedAt;
        _rerunRequested = true;
      } else {
        _meta = metaCopy;
        _controller.replaceFromSync(outcome.data);
      }
      _saveMeta();
      await _clearClaimedGuestCopy(ownerId);
      final paused = outcome.pausedSections;
      _setStatus(
        SyncStatusInfo(
          state: paused.isEmpty ? SyncState.synced : SyncState.partial,
          message: paused.isEmpty
              ? null
              : trTemplate(
                  'Your transactions are synced. {sections} will sync after the pending migrations are applied in Supabase (see the phase setup guides). Until then they are saved safely on this device.',
                  {
                    'sections': [
                      if (paused.contains('planning'))
                        tr('Budgets, goals and bills'),
                      if (paused.contains('khata')) tr('Udhar Khata'),
                      if (paused.contains('phase13'))
                        tr('Committee, zakat and upcoming ledger entries'),
                    ].join(tr(' and ')),
                  },
                ),
          lastSyncedAt: _meta.lastSyncedAt,
          pendingCount: _pendingCount,
        ),
      );
    } on SyncException catch (e) {
      _setStatus(
        SyncStatusInfo(
          state: e.kind == SyncErrorKind.offline
              ? SyncState.offline
              : SyncState.error,
          message: e.message,
          lastSyncedAt: _meta.lastSyncedAt,
          pendingCount: _pendingCount,
        ),
      );
      if (e.kind == SyncErrorKind.offline) {
        _retry?.cancel();
        _retry = Timer(const Duration(seconds: 30), syncNow);
      }
    } finally {
      _syncing = false;
      if (_rerunRequested) {
        _rerunRequested = false;
        unawaited(syncNow());
      }
    }
  }

  int get _pendingCount =>
      _meta.dirtyAccountIds.length +
      _meta.dirtyTransactionIds.length +
      _meta.accountTombstones.length +
      _meta.transactionTombstones.length +
      _meta.dirtyBudgetIds.length +
      _meta.dirtyGoalIds.length +
      _meta.dirtyBillIds.length +
      _meta.budgetTombstones.length +
      _meta.goalTombstones.length +
      _meta.billTombstones.length +
      _meta.dirtyKhataPersonIds.length +
      _meta.dirtyKhataEntryIds.length +
      _meta.khataPersonTombstones.length +
      _meta.khataEntryTombstones.length +
      _meta.dirtyRecordIds.length +
      _meta.recordTombstones.length +
      (_meta.preferencesDirty ? 1 : 0);

  /// After guest data has been claimed AND uploaded, clear the guest
  /// copy so signing out shows a clean guest mode instead of a stale
  /// duplicate of the account's data. Appearance/currency carry over.
  Future<void> _clearClaimedGuestCopy(String ownerId) async {
    if (!_meta.guestClaimPending) return;
    final prefs = _prefs;
    if (prefs == null) return;
    final settings = _ref.read(appDataProvider).settings;
    final fresh = AppData.initial().copyWith(
      settings: AppSettings(
        currencyCode: settings.currencyCode,
        appearance: settings.appearance,
        onboarded: true,
      ),
    );
    await LocalStore.save(prefs, fresh);
    _meta.guestClaimPending = false;
    _saveMeta();
  }

  // ---- Meta persistence -----------------------------------------------------

  String _metaKey(String userId) => 'sync_meta_$userId';

  SyncMeta _loadMeta(SharedPreferences prefs, String userId) {
    final raw = prefs.getString(_metaKey(userId));
    if (raw == null) return SyncMeta();
    try {
      return SyncMeta.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return SyncMeta();
    }
  }

  void _saveMeta() {
    final prefs = _prefs;
    final ownerId = _controller.ownerId;
    if (prefs == null || ownerId == null) return;
    prefs.setString(_metaKey(ownerId), jsonEncode(_meta.toJson()));
  }

  void _setStatus(SyncStatusInfo info) =>
      _ref.read(syncStatusProvider.notifier).set(info);
}
