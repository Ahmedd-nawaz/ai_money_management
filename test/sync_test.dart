// Phase 6A core sync tests: id remap idempotency, category mapping
// (incl. refund), guest merge dedupe, offline queue, last-write-wins,
// delete propagation/undo, and sign-out cache isolation through the
// coordinator with an in-memory fake backend.
import 'dart:async';
import 'dart:convert';

import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/auth/auth_providers.dart';
import 'package:ai_money_management/features/auth/auth_service.dart';
import 'package:ai_money_management/features/sync/sync_coordinator.dart';
import 'package:ai_money_management/features/sync/sync_engine.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeRemoteStore implements RemoteStore {
  FakeRemoteStore() {
    var i = 0;
    for (final name in kCategories) {
      final kind = switch (name) {
        'Salary' || 'Business' => 'income',
        'Transfer' => 'transfer',
        _ => 'expense',
      };
      categories['cat-${i++}'] = {
        'id': 'cat-${i - 1}',
        'user_id': null,
        'name': name,
        'kind': kind,
      };
    }
  }

  final Map<String, Row> categories = {};
  final Map<String, Row> accounts = {};
  final Map<String, Row> transactions = {};
  final Map<String, Row> budgets = {};
  final Map<String, Row> goals = {};
  final Map<String, Row> bills = {};
  final Map<String, Row> khataPeople = {};
  final Map<String, Row> khataEntries = {};
  Row? preferences;
  Row? profile;
  final List<String> ops = [];
  bool offline = false;
  DateTime serverNow = DateTime.utc(2026, 12, 27, 12);

  void _check() {
    if (offline) {
      throw const SyncException(SyncErrorKind.offline, 'offline');
    }
  }

  String _stamp() {
    serverNow = serverNow.add(const Duration(seconds: 1));
    return serverNow.toIso8601String();
  }

  @override
  Future<List<Row>> fetchCategories() async {
    _check();
    ops.add('fetchCategories');
    return categories.values.map((r) => {...r}).toList();
  }

  @override
  Future<Row> createCategory({
    required String userId,
    required String name,
    required String kind,
  }) async {
    _check();
    ops.add('createCategory');
    final row = {
      'id': 'custom-${categories.length}',
      'user_id': userId,
      'name': name,
      'kind': kind,
    };
    categories[row['id'] as String] = row;
    return {...row};
  }

  @override
  Future<List<Row>> fetchAccounts(String userId) async {
    _check();
    ops.add('fetchAccounts');
    return accounts.values
        .where((r) => r['user_id'] == userId)
        .map((r) => {...r})
        .toList();
  }

  @override
  Future<void> upsertAccounts(List<Row> rows) async {
    _check();
    ops.add('upsertAccounts');
    for (final row in rows) {
      accounts[row['id'] as String] = {...row, 'updated_at': _stamp()};
    }
  }

  @override
  Future<List<Row>> fetchTransactions(String userId) async {
    _check();
    ops.add('fetchTransactions');
    return transactions.values
        .where((r) => r['user_id'] == userId)
        .map((r) => {...r})
        .toList();
  }

  @override
  Future<void> upsertTransactions(List<Row> rows) async {
    _check();
    ops.add('upsertTransactions');
    for (final row in rows) {
      transactions[row['id'] as String] = {...row, 'updated_at': _stamp()};
    }
  }

  Future<List<Row>> _fetchPlanning(
    Map<String, Row> table,
    String userId,
  ) async {
    _check();
    return table.values
        .where((r) => r['user_id'] == userId)
        .map((r) => {...r})
        .toList();
  }

  void _upsertPlanning(String op, Map<String, Row> table, List<Row> rows) {
    _check();
    ops.add(op);
    for (final row in rows) {
      table[row['id'] as String] = {...row, 'updated_at': _stamp()};
    }
  }

  @override
  Future<List<Row>> fetchBudgets(String userId) =>
      _fetchPlanning(budgets, userId);

  @override
  Future<void> upsertBudgets(List<Row> rows) async =>
      _upsertPlanning('upsertBudgets', budgets, rows);

  @override
  Future<List<Row>> fetchGoals(String userId) => _fetchPlanning(goals, userId);

  @override
  Future<void> upsertGoals(List<Row> rows) async =>
      _upsertPlanning('upsertGoals', goals, rows);

  @override
  Future<List<Row>> fetchBills(String userId) => _fetchPlanning(bills, userId);

  @override
  Future<void> upsertBills(List<Row> rows) async =>
      _upsertPlanning('upsertBills', bills, rows);

  @override
  Future<List<Row>> fetchKhataPeople(String userId) =>
      _fetchPlanning(khataPeople, userId);

  @override
  Future<void> upsertKhataPeople(List<Row> rows) async =>
      _upsertPlanning('upsertKhataPeople', khataPeople, rows);

  @override
  Future<List<Row>> fetchKhataEntries(String userId) =>
      _fetchPlanning(khataEntries, userId);

  @override
  Future<void> upsertKhataEntries(List<Row> rows) async =>
      _upsertPlanning('upsertKhataEntries', khataEntries, rows);

  final Map<String, Map<String, Row>> phase13 = {};
  @override
  Future<List<Row>> fetchPhase13(String table, String userId) async =>
      (phase13[table] ?? {}).values
          .where((r) => r['user_id'] == userId)
          .map((r) => {...r})
          .toList();
  @override
  Future<void> upsertPhase13(String table, List<Row> rows) async {
    final store = phase13.putIfAbsent(table, () => {});
    for (final row in rows) {
      store[row['id'] as String] = {
        ...row,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
    }
  }

  @override
  Future<Row?> fetchPreferences(String userId) async {
    _check();
    return preferences == null ? null : {...preferences!};
  }

  @override
  Future<void> upsertPreferences(Row row) async {
    _check();
    ops.add('upsertPreferences');
    preferences = {...row, 'updated_at': _stamp()};
  }

  @override
  Future<Row?> fetchProfile(String userId) async {
    _check();
    return profile == null ? null : {...profile!};
  }

  @override
  Future<void> updateProfile({
    required String userId,
    required String currencyCode,
    required bool onboarded,
  }) async {
    _check();
    profile = {
      'id': userId,
      'base_currency': currencyCode,
      'onboarding_completed': onboarded,
      'updated_at': _stamp(),
    };
  }
}

const userId = '11111111-2222-3333-4444-555555555555';
final t0 = DateTime(2026, 12, 27, 10);

Account cashAccount({String id = 'legacy-cash', int opening = 0}) => Account(
  id: id,
  name: 'Cash',
  type: AccountType.cash,
  openingBalanceMinor: opening,
);

Transaction expense({
  String id = 'legacy-tx',
  String accountId = 'legacy-cash',
  String category = 'Groceries',
  TxType type = TxType.expense,
  int amount = 50000,
  DateTime? updatedAt,
}) => Transaction(
  id: id,
  name: 'Store',
  amountMinor: amount,
  type: type,
  category: category,
  accountId: accountId,
  date: t0,
  updatedAt: updatedAt,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('ids', () {
    test('new ids are UUIDs', () {
      expect(isUuid(newId()), isTrue);
      expect(newId(), isNot(newId()));
    });

    test('legacy remap is deterministic, user-scoped, idempotent', () {
      final a = deterministicSyncId(
        userId: userId,
        kind: 'account',
        legacyId: 'legacy-cash',
      );
      final b = deterministicSyncId(
        userId: userId,
        kind: 'account',
        legacyId: 'legacy-cash',
      );
      final otherUser = deterministicSyncId(
        userId: 'other-user',
        kind: 'account',
        legacyId: 'legacy-cash',
      );
      final otherKind = deterministicSyncId(
        userId: userId,
        kind: 'transaction',
        legacyId: 'legacy-cash',
      );
      expect(a, b);
      expect(isUuid(a), isTrue);
      expect(a, isNot(otherUser));
      expect(a, isNot(otherKind));
      // Already-UUID ids pass through unchanged.
      expect(
        deterministicSyncId(userId: userId, kind: 'account', legacyId: a),
        a,
      );
    });
  });

  group('category mapping', () {
    test('refund uses expense kind, type stays refund', () async {
      expect(categoryKindFor(TxType.refund), 'expense');
      final remote = FakeRemoteStore();
      final account = cashAccount(id: newId());
      final refund = expense(
        id: newId(),
        accountId: account.id,
        type: TxType.refund,
      );
      final meta = SyncMeta(
        dirtyAccountIds: {account.id},
        dirtyTransactionIds: {refund.id},
      );
      await SyncEngine(remote).sync(
        local: AppData(accounts: [account], transactions: [refund]),
        meta: meta,
        userId: userId,
        now: t0,
      );
      final row = remote.transactions[refund.id]!;
      expect(row['type'], 'refund');
      final category = remote.categories[row['category_id']]!;
      expect(category['name'], 'Groceries');
      expect(category['kind'], 'expense');
    });

    test('income in Other creates a user custom category', () async {
      final remote = FakeRemoteStore();
      final account = cashAccount(id: newId());
      final income = expense(
        id: newId(),
        accountId: account.id,
        category: 'Other',
        type: TxType.income,
      );
      await SyncEngine(remote).sync(
        local: AppData(accounts: [account], transactions: [income]),
        meta: SyncMeta(
          dirtyAccountIds: {account.id},
          dirtyTransactionIds: {income.id},
        ),
        userId: userId,
        now: t0,
      );
      final category =
          remote.categories[remote.transactions[income.id]!['category_id']]!;
      expect(category['name'], 'Other');
      expect(category['kind'], 'income');
      expect(category['user_id'], userId);
    });
  });

  group('guest merge', () {
    test('legacy guest data remaps with consistent references', () {
      final guest = AppData(
        accounts: [cashAccount()],
        transactions: [expense()],
      );
      final merge = mergeGuestIntoUser(
        guest: guest,
        existing: null,
        userId: userId,
      );
      final account = merge.data.accounts.single;
      final tx = merge.data.transactions.single;
      expect(isUuid(account.id), isTrue);
      expect(isUuid(tx.id), isTrue);
      expect(tx.accountId, account.id);
      expect(merge.dirtyAccountIds, {account.id});
      expect(merge.dirtyTransactionIds, {tx.id});
      expect(merge.guestHadData, isTrue);
    });

    test('re-merging the same guest data does not duplicate', () {
      final guest = AppData(
        accounts: [cashAccount()],
        transactions: [expense()],
      );
      final first = mergeGuestIntoUser(
        guest: guest,
        existing: null,
        userId: userId,
      );
      final second = mergeGuestIntoUser(
        guest: guest,
        existing: first.data,
        userId: userId,
      );
      expect(second.data.accounts, hasLength(1));
      expect(second.data.transactions, hasLength(1));
      expect(second.dirtyAccountIds, isEmpty);
      expect(second.dirtyTransactionIds, isEmpty);
    });

    test('untouched default Cash is dropped when cloud has accounts', () async {
      final remote = FakeRemoteStore();
      final cloudAccount = Account(
        id: newId(),
        name: 'Meezan',
        type: AccountType.checking,
      );
      remote.accounts[cloudAccount.id] = {
        ...accountToRow(cloudAccount, userId: userId, currencyCode: 'PKR'),
        'updated_at': t0.toUtc().toIso8601String(),
      };
      final localCash = cashAccount(id: newId());
      final outcome = await SyncEngine(remote).sync(
        local: AppData(accounts: [localCash]),
        meta: SyncMeta(dirtyAccountIds: {localCash.id}),
        userId: userId,
        now: t0,
      );
      expect(outcome.data.accounts.map((a) => a.name), ['Meezan']);
      expect(remote.accounts.containsKey(localCash.id), isFalse);
    });

    test('Cash with transactions is real data and uploads', () async {
      final remote = FakeRemoteStore();
      final cloudAccount = Account(
        id: newId(),
        name: 'Meezan',
        type: AccountType.checking,
      );
      remote.accounts[cloudAccount.id] = {
        ...accountToRow(cloudAccount, userId: userId, currencyCode: 'PKR'),
        'updated_at': t0.toUtc().toIso8601String(),
      };
      final localCash = cashAccount(id: newId());
      final tx = expense(id: newId(), accountId: localCash.id);
      final outcome = await SyncEngine(remote).sync(
        local: AppData(accounts: [localCash], transactions: [tx]),
        meta: SyncMeta(
          dirtyAccountIds: {localCash.id},
          dirtyTransactionIds: {tx.id},
        ),
        userId: userId,
        now: t0,
      );
      expect(outcome.data.accounts, hasLength(2));
      expect(remote.transactions.containsKey(tx.id), isTrue);
    });

    test('delete-all wipe keeps its fresh Cash account', () async {
      final remote = FakeRemoteStore();
      final old = Account(
        id: newId(),
        name: 'Meezan',
        type: AccountType.checking,
      );
      remote.accounts[old.id] = {
        ...accountToRow(old, userId: userId, currencyCode: 'PKR'),
        'updated_at': t0.toUtc().toIso8601String(),
      };
      final freshCash = cashAccount(id: newId());
      final outcome = await SyncEngine(remote).sync(
        local: AppData(accounts: [freshCash]),
        meta: SyncMeta(
          dirtyAccountIds: {freshCash.id},
          knownAccountIds: {old.id},
          accountTombstones: {
            old.id: AccountTombstone(
              account: old,
              deletedAt: DateTime(2027, 1, 1),
            ),
          },
        ),
        userId: userId,
        now: t0,
      );
      expect(outcome.data.accounts.single.id, freshCash.id);
      expect(remote.accounts[old.id]!['archived_at'], isNotNull);
      expect(remote.accounts.containsKey(freshCash.id), isTrue);
    });
  });

  group('offline queue and push order', () {
    test('offline failure keeps queue; retry pushes accounts first', () async {
      final remote = FakeRemoteStore()..offline = true;
      final account = cashAccount(id: newId(), opening: 1000);
      final tx = expense(id: newId(), accountId: account.id);
      final meta = SyncMeta(
        dirtyAccountIds: {account.id},
        dirtyTransactionIds: {tx.id},
      );
      final local = AppData(accounts: [account], transactions: [tx]);
      // Coordinator syncs on a copy, so the persisted queue survives.
      await expectLater(
        SyncEngine(remote).sync(
          local: local,
          meta: SyncMeta.fromJson(meta.toJson()),
          userId: userId,
          now: t0,
        ),
        throwsA(isA<SyncException>()),
      );
      expect(meta.hasPending, isTrue);

      remote.offline = false;
      await SyncEngine(remote)
          .sync(local: local, meta: meta, userId: userId, now: t0);
      expect(meta.hasPending, isFalse);
      expect(
        remote.ops.indexOf('upsertAccounts'),
        lessThan(remote.ops.indexOf('upsertTransactions')),
      );
      expect(remote.transactions[tx.id]!['account_id'], account.id);
    });
  });

  group('last-write-wins', () {
    test('newer cloud edit wins over stale local', () async {
      final remote = FakeRemoteStore();
      final account = cashAccount(id: newId(), opening: 1000);
      final tx = expense(id: newId(), accountId: account.id, amount: 100);
      await SyncEngine(remote).sync(
        local: AppData(accounts: [account], transactions: [tx]),
        meta: SyncMeta(
          dirtyAccountIds: {account.id},
          dirtyTransactionIds: {tx.id},
        ),
        userId: userId,
        now: t0,
      );
      // Another device edits the amount later.
      remote.transactions[tx.id] = {
        ...remote.transactions[tx.id]!,
        'amount_minor': 999,
        'updated_at': DateTime.utc(2026, 12, 28).toIso8601String(),
      };
      final outcome = await SyncEngine(remote).sync(
        local: AppData(accounts: [account], transactions: [tx]),
        meta: SyncMeta(
          knownAccountIds: {account.id},
          knownTransactionIds: {tx.id},
        ),
        userId: userId,
        now: t0,
      );
      expect(outcome.data.transactions.single.amountMinor, 999);
    });

    test('newer dirty local edit wins and pushes', () async {
      final remote = FakeRemoteStore();
      final account = cashAccount(id: newId(), opening: 1000);
      final tx = expense(id: newId(), accountId: account.id, amount: 100);
      await SyncEngine(remote).sync(
        local: AppData(accounts: [account], transactions: [tx]),
        meta: SyncMeta(
          dirtyAccountIds: {account.id},
          dirtyTransactionIds: {tx.id},
        ),
        userId: userId,
        now: t0,
      );
      final edited = tx.copyWith(
        amountMinor: 555,
        updatedAt: DateTime(2027, 1, 5),
      );
      final outcome = await SyncEngine(remote).sync(
        local: AppData(accounts: [account], transactions: [edited]),
        meta: SyncMeta(
          dirtyTransactionIds: {tx.id},
          knownAccountIds: {account.id},
          knownTransactionIds: {tx.id},
        ),
        userId: userId,
        now: t0,
      );
      expect(outcome.data.transactions.single.amountMinor, 555);
      expect(remote.transactions[tx.id]!['amount_minor'], 555);
    });
  });

  group('deletes', () {
    test('tombstone pushes deleted_at; pull applies remote delete', () async {
      final remote = FakeRemoteStore();
      final account = cashAccount(id: newId(), opening: 1000);
      final tx = expense(id: newId(), accountId: account.id);
      await SyncEngine(remote).sync(
        local: AppData(accounts: [account], transactions: [tx]),
        meta: SyncMeta(
          dirtyAccountIds: {account.id},
          dirtyTransactionIds: {tx.id},
        ),
        userId: userId,
        now: t0,
      );
      // Delete locally -> tombstone -> soft delete in cloud.
      final meta = SyncMeta(
        knownAccountIds: {account.id},
        knownTransactionIds: {tx.id},
        transactionTombstones: {
          tx.id: TransactionTombstone(
            transaction: tx,
            deletedAt: DateTime(2027, 1, 1),
          ),
        },
      );
      final outcome = await SyncEngine(remote).sync(
        local: AppData(accounts: [account]),
        meta: meta,
        userId: userId,
        now: t0,
      );
      expect(remote.transactions[tx.id]!['deleted_at'], isNotNull);
      expect(outcome.data.transactions, isEmpty);
      expect(meta.transactionTombstones, isEmpty);

      // A device that still has it locally applies the cloud delete.
      final outcome2 = await SyncEngine(remote).sync(
        local: AppData(accounts: [account], transactions: [tx]),
        meta: SyncMeta(
          knownAccountIds: {account.id},
          knownTransactionIds: {tx.id},
        ),
        userId: userId,
        now: t0,
      );
      expect(outcome2.data.transactions, isEmpty);
    });

    test('edit after delete resurrects (LWW)', () async {
      final remote = FakeRemoteStore();
      final account = cashAccount(id: newId(), opening: 1000);
      final tx = expense(id: newId(), accountId: account.id);
      await SyncEngine(remote).sync(
        local: AppData(accounts: [account], transactions: [tx]),
        meta: SyncMeta(
          dirtyAccountIds: {account.id},
          dirtyTransactionIds: {tx.id},
        ),
        userId: userId,
        now: t0,
      );
      remote.transactions[tx.id] = {
        ...remote.transactions[tx.id]!,
        'amount_minor': 777,
        'updated_at': DateTime.utc(2027, 2, 1).toIso8601String(),
      };
      final outcome = await SyncEngine(remote).sync(
        local: AppData(accounts: [account]),
        meta: SyncMeta(
          knownAccountIds: {account.id},
          knownTransactionIds: {tx.id},
          transactionTombstones: {
            tx.id: TransactionTombstone(
              transaction: tx,
              deletedAt: DateTime(2027, 1, 1),
            ),
          },
        ),
        userId: userId,
        now: t0,
      );
      expect(outcome.data.transactions.single.amountMinor, 777);
      expect(remote.transactions[tx.id]!['deleted_at'], isNull);
    });
  });

  group('coordinator: sign-in claim, sign-out isolation, re-login', () {
    test(
      'guest data uploads once, sign-out hides it, re-login no dup',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final guest = AppData(
          accounts: [cashAccount()],
          transactions: [expense()],
          settings: const AppSettings(onboarded: true),
        );
        await LocalStore.save(prefs, guest);
        final remote = FakeRemoteStore();
        final auth = _FakeAuthService();
        final container = ProviderContainer(
          overrides: [
            initialDataProvider.overrideWithValue(guest),
            sharedPreferencesProvider.overrideWithValue(prefs),
            authServiceProvider.overrideWithValue(auth),
            remoteStoreProvider.overrideWithValue(remote),
          ],
        );
        addTearDown(container.dispose);
        // Keep alive like the app root's watch does.
        container.listen(syncCoordinatorProvider, (_, _) {});
        await Future<void>.delayed(const Duration(milliseconds: 100));

        // Guest mode: nothing synced, data untouched.
        expect(remote.transactions, isEmpty);
        expect(container.read(appDataProvider).transactions, hasLength(1));

        // Sign in: guest data claimed + uploaded with remapped ids.
        auth.signInAs(userId);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await container.read(syncCoordinatorProvider).syncNow();
        expect(remote.transactions, hasLength(1));
        expect(remote.accounts, hasLength(1));
        final visibleTx = container.read(appDataProvider).transactions.single;
        expect(isUuid(visibleTx.id), isTrue);
        expect(container.read(syncStatusProvider).state, SyncState.synced);

        // Sign out: user data not visible to guest.
        auth.signOutUser();
        await Future<void>.delayed(const Duration(milliseconds: 100));
        expect(container.read(appDataProvider).transactions, isEmpty);
        expect(container.read(appDataProvider).accounts.single.name, 'Cash');

        // Sign in again: data returns, still exactly one row each.
        auth.signInAs(userId);
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await container.read(syncCoordinatorProvider).syncNow();
        expect(container.read(appDataProvider).transactions, hasLength(1));
        expect(remote.transactions, hasLength(1));
        expect(remote.accounts, hasLength(1));

        // Add while signed in, then delete + undo: tombstone cleared.
        final controller = container.read(appDataProvider.notifier);
        final accountId = container.read(appDataProvider).accounts.single.id;
        final added = expense(id: newId(), accountId: accountId, amount: 123);
        controller.addTransaction(added);
        await container.read(syncCoordinatorProvider).syncNow();
        expect(remote.transactions, hasLength(2));
        controller.deleteTransaction(added.id);
        controller.addTransaction(added); // Undo
        await container.read(syncCoordinatorProvider).syncNow();
        expect(remote.transactions[added.id]!['deleted_at'], isNull);
        expect(container.read(appDataProvider).transactions, hasLength(2));

        // Meta persisted per user.
        final metaRaw = prefs.getString('sync_meta_$userId');
        expect(metaRaw, isNotNull);
        expect(
          (jsonDecode(metaRaw!) as Map<String, dynamic>)['lastSyncedAt'],
          isNotNull,
        );
      },
    );
  });
}

class _FakeAuthService implements AuthService {
  final _controller = StreamController<AuthUserInfo?>.broadcast();
  AuthUserInfo? _user;

  void signInAs(String id) {
    _user = AuthUserInfo(
      id: id,
      email: 'ahmed@example.com',
      emailConfirmed: true,
      providers: const ['email'],
    );
    _controller.add(_user);
  }

  void signOutUser() {
    _user = null;
    _controller.add(null);
  }

  @override
  bool get isConnected => true;
  @override
  AuthUserInfo? get currentUser => _user;
  @override
  // Replays the current user on listen, like Supabase's
  // onAuthStateChange initial-session event.
  Stream<AuthUserInfo?> get authStateChanges => Stream.multi((controller) {
    controller.add(_user);
    final sub = _controller.stream.listen(controller.add);
    controller.onCancel = sub.cancel;
  });
  @override
  Stream<void> get passwordRecoveryEvents => const Stream.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
