/// Phase 6A core data sync: accounts, transactions, categories and
/// preferences between the local cache and Supabase.
///
/// Design (documented for Ahmed in docs/PHASE_6A_SETUP.md):
/// * Local cache is what the UI reads. Writes land locally first and
///   are marked dirty in [SyncMeta]; a sync pushes dirty records and
///   pulls cloud changes. Offline writes simply stay dirty (the
///   persisted dirty sets + tombstones are the offline queue) and go
///   up on the next successful sync.
/// * Conflict rule is last-write-wins per record by updated_at
///   (local edit time vs the row's server updated_at). A record only
///   one side has is never silently deleted: local-only records
///   upload, cloud-only records download (union merge). The one
///   exception is a record this device previously synced that has
///   since vanished from the cloud (hard-deleted elsewhere) and has
///   no local edits — that deletion is applied locally.
/// * Deletes are soft, matching the schema: transactions get
///   deleted_at, accounts get archived_at. Undoing a delete locally
///   clears the tombstone and re-uploads the record alive.
/// * Guest data is claimed into the account on sign-in
///   ([mergeGuestIntoUser]): legacy non-UUID ids remap through
///   [deterministicSyncId], so re-login/retry upserts the same rows
///   instead of duplicating. An untouched default Cash account is
///   dropped when the account already has accounts, so it does not
///   duplicate across devices; a Cash account with transactions is
///   real data and is kept (union, never silent deletion).
/// * Categories map by (name, kind). Refunds have no category kind
///   in the schema, so a refund uses its category's expense kind and
///   keeps type='refund' on the transaction row — refund semantics
///   (reduces spending) are unchanged. A (name, kind) pair with no
///   system row (e.g. income in "Other") gets a user custom category
///   created server-side.
/// * Preferences sync: currency (profiles.base_currency), starting
///   balance, buffer, notification prefs, quiet hours, onboarded,
///   and appearance/theme (schema has user_preferences.theme; syncing
///   it keeps devices consistent). Budgets/goals/bills stay local
///   until Phase 6B.
library;

import '../../core/models.dart';

typedef Row = Map<String, dynamic>;

/// Boundary to the backend. The Supabase implementation lives in
/// supabase_remote_store.dart; tests use an in-memory fake, so all
/// merge logic below is unit-testable without network.
abstract interface class RemoteStore {
  Future<List<Row>> fetchCategories();
  Future<Row> createCategory({
    required String userId,
    required String name,
    required String kind,
  });
  Future<List<Row>> fetchAccounts(String userId);
  Future<void> upsertAccounts(List<Row> rows);
  Future<List<Row>> fetchTransactions(String userId);
  Future<void> upsertTransactions(List<Row> rows);
  Future<Row?> fetchPreferences(String userId);
  Future<void> upsertPreferences(Row row);
  Future<Row?> fetchProfile(String userId);
  Future<void> updateProfile({
    required String userId,
    required String currencyCode,
    required bool onboarded,
  });
}

enum SyncErrorKind { offline, permission, schema, unknown }

class SyncException implements Exception {
  const SyncException(this.kind, this.message, {this.code});
  final SyncErrorKind kind;
  final String message;
  final String? code;
  @override
  String toString() => 'SyncException($kind, $code): $message';
}

/// What changed locally, reported by AppDataController mutations so
/// the coordinator can mark records dirty / record tombstones.
class CoreChange {
  const CoreChange({
    this.accountIds = const {},
    this.transactionIds = const {},
    this.deletedAccounts = const [],
    this.deletedTransactions = const [],
    this.preferencesChanged = false,
  });

  final Set<String> accountIds;
  final Set<String> transactionIds;
  final List<Account> deletedAccounts;
  final List<Transaction> deletedTransactions;
  final bool preferencesChanged;
}

class AccountTombstone {
  const AccountTombstone({required this.account, required this.deletedAt});
  final Account account;
  final DateTime deletedAt;
  Map<String, dynamic> toJson() => {
    'account': account.toJson(),
    'deletedAt': deletedAt.toIso8601String(),
  };
  factory AccountTombstone.fromJson(Map<String, dynamic> json) =>
      AccountTombstone(
        account: Account.fromJson(json['account'] as Map<String, dynamic>),
        deletedAt: DateTime.parse(json['deletedAt'] as String),
      );
}

class TransactionTombstone {
  const TransactionTombstone({
    required this.transaction,
    required this.deletedAt,
  });
  final Transaction transaction;
  final DateTime deletedAt;
  Map<String, dynamic> toJson() => {
    'transaction': transaction.toJson(),
    'deletedAt': deletedAt.toIso8601String(),
  };
  factory TransactionTombstone.fromJson(Map<String, dynamic> json) =>
      TransactionTombstone(
        transaction: Transaction.fromJson(
          json['transaction'] as Map<String, dynamic>,
        ),
        deletedAt: DateTime.parse(json['deletedAt'] as String),
      );
}

/// Persisted per-user sync bookkeeping (the offline queue).
class SyncMeta {
  SyncMeta({
    Set<String>? dirtyAccountIds,
    Set<String>? dirtyTransactionIds,
    Map<String, AccountTombstone>? accountTombstones,
    Map<String, TransactionTombstone>? transactionTombstones,
    Set<String>? knownAccountIds,
    Set<String>? knownTransactionIds,
    this.preferencesDirty = false,
    this.preferencesUpdatedAt,
    this.lastSyncedAt,
    this.guestClaimPending = false,
  }) : dirtyAccountIds = dirtyAccountIds ?? {},
       dirtyTransactionIds = dirtyTransactionIds ?? {},
       accountTombstones = accountTombstones ?? {},
       transactionTombstones = transactionTombstones ?? {},
       knownAccountIds = knownAccountIds ?? {},
       knownTransactionIds = knownTransactionIds ?? {};

  final Set<String> dirtyAccountIds;
  final Set<String> dirtyTransactionIds;
  final Map<String, AccountTombstone> accountTombstones;
  final Map<String, TransactionTombstone> transactionTombstones;

  /// Ids this device has seen in the cloud, used to tell "new local
  /// record" apart from "deleted on another device".
  final Set<String> knownAccountIds;
  final Set<String> knownTransactionIds;
  bool preferencesDirty;
  DateTime? preferencesUpdatedAt;
  DateTime? lastSyncedAt;

  /// Guest data was merged into this account and the guest copy may
  /// be cleared once a sync succeeds (see coordinator).
  bool guestClaimPending;

  bool get hasPending =>
      dirtyAccountIds.isNotEmpty ||
      dirtyTransactionIds.isNotEmpty ||
      accountTombstones.isNotEmpty ||
      transactionTombstones.isNotEmpty ||
      preferencesDirty;

  Map<String, dynamic> toJson() => {
    'dirtyAccountIds': dirtyAccountIds.toList(),
    'dirtyTransactionIds': dirtyTransactionIds.toList(),
    'accountTombstones': {
      for (final e in accountTombstones.entries) e.key: e.value.toJson(),
    },
    'transactionTombstones': {
      for (final e in transactionTombstones.entries) e.key: e.value.toJson(),
    },
    'knownAccountIds': knownAccountIds.toList(),
    'knownTransactionIds': knownTransactionIds.toList(),
    'preferencesDirty': preferencesDirty,
    'preferencesUpdatedAt': preferencesUpdatedAt?.toIso8601String(),
    'lastSyncedAt': lastSyncedAt?.toIso8601String(),
    'guestClaimPending': guestClaimPending,
  };

  factory SyncMeta.fromJson(Map<String, dynamic> json) => SyncMeta(
    dirtyAccountIds: ((json['dirtyAccountIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    dirtyTransactionIds: ((json['dirtyTransactionIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    accountTombstones: {
      for (final e
          in ((json['accountTombstones'] as Map<String, dynamic>?) ?? const {})
              .entries)
        e.key: AccountTombstone.fromJson(e.value as Map<String, dynamic>),
    },
    transactionTombstones: {
      for (final e
          in ((json['transactionTombstones'] as Map<String, dynamic>?) ??
                  const {})
              .entries)
        e.key: TransactionTombstone.fromJson(e.value as Map<String, dynamic>),
    },
    knownAccountIds: ((json['knownAccountIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    knownTransactionIds: ((json['knownTransactionIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    preferencesDirty: json['preferencesDirty'] as bool? ?? false,
    preferencesUpdatedAt: json['preferencesUpdatedAt'] == null
        ? null
        : DateTime.parse(json['preferencesUpdatedAt'] as String),
    lastSyncedAt: json['lastSyncedAt'] == null
        ? null
        : DateTime.parse(json['lastSyncedAt'] as String),
    guestClaimPending: json['guestClaimPending'] as bool? ?? false,
  );
}

// ---- Category mapping ---------------------------------------------------

/// Schema kinds are income/expense/transfer only. A refund belongs
/// to the expense category it refunds; its type stays 'refund'.
String categoryKindFor(TxType type) => switch (type) {
  TxType.income => 'income',
  TxType.expense => 'expense',
  TxType.refund => 'expense',
  TxType.transfer => 'transfer',
};

class CategoryMap {
  CategoryMap(List<Row> rows) {
    for (final row in rows) {
      final id = row['id'] as String;
      final name = row['name'] as String;
      final kind = row['kind'] as String;
      _nameById[id] = name;
      // Prefer the system row (user_id null) for a (name, kind) pair.
      final key = '$name|$kind';
      if (row['user_id'] == null || !_idByNameKind.containsKey(key)) {
        _idByNameKind[key] = id;
      }
    }
  }

  final Map<String, String> _nameById = {};
  final Map<String, String> _idByNameKind = {};

  String? idFor(String name, String kind) => _idByNameKind['$name|$kind'];
  String? nameFor(String? id) => id == null ? null : _nameById[id];

  void add(Row row) {
    _nameById[row['id'] as String] = row['name'] as String;
    _idByNameKind['${row['name']}|${row['kind']}'] = row['id'] as String;
  }
}

// ---- Row conversion -----------------------------------------------------

String _accountTypeToDb(AccountType type) => switch (type) {
  AccountType.checking => 'checking',
  AccountType.savings => 'savings',
  AccountType.creditCard => 'credit_card',
  AccountType.cash => 'cash',
};

AccountType _accountTypeFromDb(String? value) => switch (value) {
  'checking' => AccountType.checking,
  'savings' => AccountType.savings,
  'credit_card' => AccountType.creditCard,
  _ => AccountType.cash, // cash, wallet, other
};

/// DB source check: manual/bank_sync/ai_quick_add/recurring/import.
/// The app's local 'bill_payment' maps to 'recurring'.
String _sourceToDb(String source) => switch (source) {
  'manual' ||
  'bank_sync' ||
  'ai_quick_add' ||
  'recurring' ||
  'import' => source,
  'bill_payment' => 'recurring',
  _ => 'manual',
};

Row accountToRow(
  Account account, {
  required String userId,
  required String currencyCode,
  DateTime? archivedAt,
}) => {
  'id': account.id,
  'user_id': userId,
  'name': account.name,
  'type': _accountTypeToDb(account.type),
  'currency': currencyCode,
  'opening_balance_minor': account.openingBalanceMinor,
  'included_in_overview': account.includedInOverview,
  'archived_at': archivedAt?.toUtc().toIso8601String(),
};

Account accountFromRow(Row row) => Account(
  id: row['id'] as String,
  name: row['name'] as String,
  type: _accountTypeFromDb(row['type'] as String?),
  openingBalanceMinor: (row['opening_balance_minor'] as num?)?.toInt() ?? 0,
  includedInOverview: row['included_in_overview'] as bool? ?? true,
  updatedAt: _parseTime(row['updated_at']),
);

Row transactionToRow(
  Transaction tx, {
  required String userId,
  required String currencyCode,
  required String? categoryId,
  DateTime? deletedAt,
}) => {
  'id': tx.id,
  'user_id': userId,
  'account_id': tx.accountId,
  'to_account_id': tx.type == TxType.transfer ? tx.toAccountId : null,
  'category_id': categoryId,
  'type': tx.type.name,
  'status': tx.status.name,
  'name': tx.name,
  'amount_minor': tx.amountMinor,
  'currency': currencyCode,
  'occurred_at': tx.date.toUtc().toIso8601String(),
  'note': tx.note,
  'tags': tx.tags,
  'source': _sourceToDb(tx.source),
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};

Transaction transactionFromRow(Row row, {required String? categoryName}) {
  final type = TxType.values.byName(row['type'] as String);
  return Transaction(
    id: row['id'] as String,
    name: row['name'] as String,
    amountMinor: (row['amount_minor'] as num).toInt(),
    type: type,
    category: categoryName ?? (type == TxType.transfer ? 'Transfer' : 'Other'),
    accountId: row['account_id'] as String,
    toAccountId: row['to_account_id'] as String?,
    date: DateTime.parse(row['occurred_at'] as String).toLocal(),
    status: TxStatus.values.byName(row['status'] as String? ?? 'posted'),
    note: row['note'] as String? ?? '',
    tags: ((row['tags'] as List?) ?? const []).cast<String>(),
    source: row['source'] as String? ?? 'manual',
    updatedAt: _parseTime(row['updated_at']),
  );
}

DateTime? _parseTime(Object? value) =>
    value == null ? null : DateTime.parse(value as String).toLocal();

final DateTime _epoch = DateTime.fromMillisecondsSinceEpoch(0);

// ---- Guest merge --------------------------------------------------------

bool _isUntouchedDefaultCash(Account account, List<Transaction> txs) =>
    account.name == 'Cash' &&
    account.type == AccountType.cash &&
    account.openingBalanceMinor == 0 &&
    !txs.any((t) => t.accountId == account.id || t.toAccountId == account.id);

class GuestMergeResult {
  const GuestMergeResult({
    required this.data,
    required this.dirtyAccountIds,
    required this.dirtyTransactionIds,
    required this.preferencesDirty,
    required this.guestHadData,
  });
  final AppData data;
  final Set<String> dirtyAccountIds;
  final Set<String> dirtyTransactionIds;
  final bool preferencesDirty;
  final bool guestHadData;
}

/// Claims guest data into [userId]'s cache. [existing] is the user's
/// previously cached data on this device, if any. Union merge:
/// records only the guest has are added (ids remapped
/// deterministically), records both have keep the user's version,
/// nothing is deleted from either side. Planning records
/// (budgets/goals/bills, local until 6B) union by id the same way.
GuestMergeResult mergeGuestIntoUser({
  required AppData guest,
  required AppData? existing,
  required String userId,
}) {
  String remapAccount(String id) =>
      deterministicSyncId(userId: userId, kind: 'account', legacyId: id);
  String remapTx(String id) =>
      deterministicSyncId(userId: userId, kind: 'transaction', legacyId: id);

  final guestAccounts = [
    for (final a in guest.accounts) a.copyWith(id: remapAccount(a.id)),
  ];
  final guestTxs = [
    for (final t in guest.transactions)
      t.copyWith(
        id: remapTx(t.id),
        accountId: remapAccount(t.accountId),
        toAccountId: t.toAccountId == null
            ? null
            : remapAccount(t.toAccountId!),
      ),
  ];

  final guestHadData =
      guestTxs.isNotEmpty ||
      guestAccounts.any((a) => !_isUntouchedDefaultCash(a, guestTxs)) ||
      guest.budgets.isNotEmpty ||
      guest.goals.isNotEmpty ||
      guest.bills.isNotEmpty ||
      guest.settings.currencyCode != 'PKR' ||
      guest.settings.startingBalanceMinor != 0 ||
      guest.settings.bufferMinor != 0;

  if (existing == null) {
    return GuestMergeResult(
      data: guest.copyWith(accounts: guestAccounts, transactions: guestTxs),
      dirtyAccountIds: guestAccounts.map((a) => a.id).toSet(),
      dirtyTransactionIds: guestTxs.map((t) => t.id).toSet(),
      // Only claim preferences when the guest actually changed them,
      // so a fresh guest doc does not overwrite cloud preferences.
      preferencesDirty: guestHadData,
      guestHadData: guestHadData,
    );
  }

  final dirtyAccounts = <String>{};
  final accounts = [...existing.accounts];
  final accountIds = accounts.map((a) => a.id).toSet();
  for (final a in guestAccounts) {
    if (accountIds.add(a.id)) {
      accounts.add(a);
      dirtyAccounts.add(a.id);
    }
  }
  final dirtyTxs = <String>{};
  final txs = [...existing.transactions];
  final txIds = txs.map((t) => t.id).toSet();
  for (final t in guestTxs) {
    if (txIds.add(t.id)) {
      txs.add(t);
      dirtyTxs.add(t.id);
    }
  }
  List<T> unionPlanning<T>(
    List<T> user,
    List<T> guestList,
    String Function(T) idOf,
  ) {
    final ids = user.map(idOf).toSet();
    return [
      ...user,
      for (final item in guestList)
        if (ids.add(idOf(item))) item,
    ];
  }

  return GuestMergeResult(
    data: existing.copyWith(
      accounts: accounts,
      transactions: txs,
      budgets: unionPlanning(existing.budgets, guest.budgets, (b) => b.id),
      goals: unionPlanning(existing.goals, guest.goals, (g) => g.id),
      bills: unionPlanning(existing.bills, guest.bills, (b) => b.id),
    ),
    dirtyAccountIds: dirtyAccounts,
    dirtyTransactionIds: dirtyTxs,
    preferencesDirty: false,
    guestHadData: guestHadData,
  );
}

// ---- Sync ---------------------------------------------------------------

class SyncOutcome {
  const SyncOutcome({
    required this.data,
    required this.pushed,
    required this.pulled,
  });
  final AppData data;
  final int pushed;
  final int pulled;
}

class SyncEngine {
  SyncEngine(this._remote);
  final RemoteStore _remote;

  /// One full sync: pull-merge (last-write-wins), then push dirty
  /// records and tombstones in dependency order (categories,
  /// accounts, transactions, preferences). [meta] is mutated to the
  /// post-sync state; on [SyncException] the caller keeps the old
  /// persisted meta so the offline queue survives.
  Future<SyncOutcome> sync({
    required AppData local,
    required SyncMeta meta,
    required String userId,
    required DateTime now,
  }) async {
    final categories = CategoryMap(await _remote.fetchCategories());
    final remoteAccountRows = await _remote.fetchAccounts(userId);
    final remoteTxRows = await _remote.fetchTransactions(userId);
    final remotePrefs = await _remote.fetchPreferences(userId);
    final remoteProfile = await _remote.fetchProfile(userId);

    var pushed = 0;
    var pulled = 0;
    final currency = local.settings.currencyCode;

    // ---- Accounts merge ----
    final localAccounts = {for (final a in local.accounts) a.id: a};
    final remoteAccounts = {
      for (final r in remoteAccountRows) r['id'] as String: r,
    };
    // Accounts that will still be active after this sync's
    // tombstones apply (a delete-all wipe archives everything, so
    // its fresh Cash must survive the dedupe below).
    final remoteHasActiveAccounts = remoteAccountRows.any(
      (r) =>
          r['archived_at'] == null &&
          !meta.accountTombstones.containsKey(r['id']),
    );
    final resultAccounts = <String, Account>{};
    final accountRowsToPush = <Row>[];

    for (final row in remoteAccountRows) {
      final id = row['id'] as String;
      final remoteUpdated = _parseTime(row['updated_at']) ?? _epoch;
      final archived = row['archived_at'] != null;
      final tombstone = meta.accountTombstones[id];
      if (tombstone != null) {
        if (archived) {
          meta.accountTombstones.remove(id);
        } else if (!tombstone.deletedAt.isBefore(remoteUpdated)) {
          accountRowsToPush.add(
            accountToRow(
              tombstone.account,
              userId: userId,
              currencyCode: currency,
              archivedAt: tombstone.deletedAt,
            ),
          );
          meta.accountTombstones.remove(id);
          pushed++;
        } else {
          // Edited elsewhere after our delete: delete loses (LWW).
          meta.accountTombstones.remove(id);
          resultAccounts[id] = accountFromRow(row);
          pulled++;
        }
        continue;
      }
      final localAccount = localAccounts[id];
      if (localAccount == null) {
        if (!archived) {
          resultAccounts[id] = accountFromRow(row);
          pulled++;
        }
        continue;
      }
      final localWins =
          meta.dirtyAccountIds.contains(id) &&
          !(localAccount.updatedAt ?? _epoch).isBefore(remoteUpdated);
      if (localWins) {
        resultAccounts[id] = localAccount;
        accountRowsToPush.add(
          accountToRow(localAccount, userId: userId, currencyCode: currency),
        );
        pushed++;
      } else if (archived) {
        pulled++; // deleted elsewhere, applied locally
      } else {
        resultAccounts[id] = accountFromRow(row);
        pulled++;
      }
      meta.dirtyAccountIds.remove(id);
    }

    for (final account in local.accounts) {
      if (remoteAccounts.containsKey(account.id)) continue;
      final isDirty = meta.dirtyAccountIds.contains(account.id);
      if (!isDirty && meta.knownAccountIds.contains(account.id)) {
        pulled++; // hard-deleted elsewhere, no local edits: apply
        continue;
      }
      if (_isUntouchedDefaultCash(account, local.transactions) &&
          (remoteHasActiveAccounts || local.accounts.length > 1)) {
        // Default Cash dedupe: never duplicate the empty starter
        // account across devices/logins.
        meta.dirtyAccountIds.remove(account.id);
        continue;
      }
      resultAccounts[account.id] = account;
      accountRowsToPush.add(
        accountToRow(account, userId: userId, currencyCode: currency),
      );
      meta.dirtyAccountIds.remove(account.id);
      pushed++;
    }
    // Tombstones for accounts the cloud never had: nothing to push.
    meta.accountTombstones.removeWhere(
      (id, _) => !remoteAccounts.containsKey(id),
    );

    // ---- Transactions merge ----
    final localTxs = {for (final t in local.transactions) t.id: t};
    final remoteTxs = {for (final r in remoteTxRows) r['id'] as String: r};
    final resultTxs = <String, Transaction>{};
    final txsToPush = <Transaction>[];
    final txTombstonesToPush = <TransactionTombstone>[];

    Transaction fromRow(Row row) => transactionFromRow(
      row,
      categoryName: categories.nameFor(row['category_id'] as String?),
    );

    for (final row in remoteTxRows) {
      final id = row['id'] as String;
      final remoteUpdated = _parseTime(row['updated_at']) ?? _epoch;
      final deleted = row['deleted_at'] != null;
      final tombstone = meta.transactionTombstones[id];
      if (tombstone != null) {
        if (deleted) {
          meta.transactionTombstones.remove(id);
        } else if (!tombstone.deletedAt.isBefore(remoteUpdated)) {
          txTombstonesToPush.add(tombstone);
          meta.transactionTombstones.remove(id);
          pushed++;
        } else {
          meta.transactionTombstones.remove(id);
          resultTxs[id] = fromRow(row);
          pulled++;
        }
        continue;
      }
      final localTx = localTxs[id];
      if (localTx == null) {
        if (!deleted) {
          resultTxs[id] = fromRow(row);
          pulled++;
        }
        continue;
      }
      final localWins =
          meta.dirtyTransactionIds.contains(id) &&
          !(localTx.updatedAt ?? _epoch).isBefore(remoteUpdated);
      if (localWins) {
        resultTxs[id] = localTx;
        txsToPush.add(localTx);
        pushed++;
      } else if (deleted) {
        pulled++;
      } else {
        resultTxs[id] = fromRow(row);
        pulled++;
      }
      meta.dirtyTransactionIds.remove(id);
    }

    // Accounts a pushed transaction may reference: result accounts
    // plus any account row the cloud already has (incl. archived).
    final pushableAccountIds = {...resultAccounts.keys, ...remoteAccounts.keys};
    for (final tx in local.transactions) {
      if (remoteTxs.containsKey(tx.id)) continue;
      final isDirty = meta.dirtyTransactionIds.contains(tx.id);
      if (!isDirty && meta.knownTransactionIds.contains(tx.id)) {
        pulled++;
        continue;
      }
      if (!pushableAccountIds.contains(tx.accountId) ||
          (tx.toAccountId != null &&
              !pushableAccountIds.contains(tx.toAccountId))) {
        // Referenced account is not in the cloud (e.g. deleted
        // before ever syncing). Keep the record local and dirty
        // rather than failing the whole sync on the FK.
        resultTxs[tx.id] = tx;
        continue;
      }
      resultTxs[tx.id] = tx;
      txsToPush.add(tx);
      meta.dirtyTransactionIds.remove(tx.id);
      pushed++;
    }
    meta.transactionTombstones.removeWhere(
      (id, _) => !remoteTxs.containsKey(id),
    );

    // ---- Push (categories -> accounts -> transactions) ----
    Future<String?> categoryIdFor(Transaction tx) async {
      final kind = categoryKindFor(tx.type);
      final existing = categories.idFor(tx.category, kind);
      if (existing != null) return existing;
      final created = await _remote.createCategory(
        userId: userId,
        name: tx.category,
        kind: kind,
      );
      categories.add(created);
      return created['id'] as String;
    }

    if (accountRowsToPush.isNotEmpty) {
      await _remote.upsertAccounts(accountRowsToPush);
    }
    final txRowsToPush = <Row>[];
    for (final tx in txsToPush) {
      if (tx.amountMinor <= 0 || tx.name.trim().isEmpty) continue;
      txRowsToPush.add(
        transactionToRow(
          tx,
          userId: userId,
          currencyCode: currency,
          categoryId: await categoryIdFor(tx),
        ),
      );
    }
    for (final tombstone in txTombstonesToPush) {
      final tx = tombstone.transaction;
      txRowsToPush.add(
        transactionToRow(
          tx,
          userId: userId,
          currencyCode: currency,
          categoryId: await categoryIdFor(tx),
          deletedAt: tombstone.deletedAt,
        ),
      );
    }
    if (txRowsToPush.isNotEmpty) {
      await _remote.upsertTransactions(txRowsToPush);
    }

    // ---- Preferences ----
    var settings = local.settings;
    final remotePrefsUpdated = _parseTime(remotePrefs?['updated_at']) ?? _epoch;
    final prefsLocalWins =
        meta.preferencesDirty &&
        !(meta.preferencesUpdatedAt ?? _epoch).isBefore(remotePrefsUpdated);
    if (remotePrefs == null || prefsLocalWins) {
      await _remote.upsertPreferences({
        'user_id': userId,
        'theme': settings.appearance,
        'notify_bills': settings.notifyBills,
        'notify_budgets': settings.notifyBudgets,
        'notify_goals': settings.notifyGoals,
        'quiet_hours': settings.quietHours,
        'starting_balance_minor': settings.startingBalanceMinor,
        'buffer_minor': settings.bufferMinor,
      });
      await _remote.updateProfile(
        userId: userId,
        currencyCode: settings.currencyCode,
        onboarded: settings.onboarded,
      );
      meta.preferencesDirty = false;
      pushed++;
    } else {
      settings = settings.copyWith(
        currencyCode:
            remoteProfile?['base_currency'] as String? ?? settings.currencyCode,
        startingBalanceMinor:
            (remotePrefs['starting_balance_minor'] as num?)?.toInt() ??
            settings.startingBalanceMinor,
        bufferMinor:
            (remotePrefs['buffer_minor'] as num?)?.toInt() ??
            settings.bufferMinor,
        appearance: remotePrefs['theme'] as String? ?? settings.appearance,
        notifyBills:
            remotePrefs['notify_bills'] as bool? ?? settings.notifyBills,
        notifyBudgets:
            remotePrefs['notify_budgets'] as bool? ?? settings.notifyBudgets,
        notifyGoals:
            remotePrefs['notify_goals'] as bool? ?? settings.notifyGoals,
        quietHours: remotePrefs['quiet_hours'] as bool? ?? settings.quietHours,
        onboarded:
            settings.onboarded ||
            (remoteProfile?['onboarding_completed'] as bool? ?? false),
      );
      meta.preferencesDirty = false;
      pulled++;
    }

    // Preserve local account order, append cloud-only accounts.
    final orderedAccounts = [
      for (final a in local.accounts)
        if (resultAccounts.containsKey(a.id)) resultAccounts[a.id]!,
      for (final a in resultAccounts.values)
        if (!localAccounts.containsKey(a.id)) a,
    ];
    final orderedTxs = resultTxs.values.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    meta.knownAccountIds
      ..clear()
      ..addAll(resultAccounts.keys);
    meta.knownTransactionIds
      ..clear()
      ..addAll(resultTxs.keys);
    meta.lastSyncedAt = now;

    return SyncOutcome(
      data: local.copyWith(
        accounts: orderedAccounts,
        transactions: orderedTxs,
        settings: settings,
      ),
      pushed: pushed,
      pulled: pulled,
    );
  }
}
