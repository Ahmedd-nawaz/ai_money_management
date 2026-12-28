/// Data sync (Phase 6A core + 6B planning): accounts, transactions,
/// categories, preferences, budgets, goals and bills between the
/// local cache and Supabase.
///
/// Design (documented for Ahmed in docs/PHASE_6A_SETUP.md):
/// * Local cache is what the UI reads. Writes land locally first and
///   are marked dirty in [SyncMeta]; a sync pushes dirty records and
///   pulls cloud changes. Offline writes simply stay dirty (the
///   persisted dirty sets + tombstones are the offline queue) and go
///   up on the next successful sync.
/// * Conflict rule is last-write-wins per record by updated_at
///   (local edit time vs the row's server updated_at), with a
///   2-minute clock-skew tolerance in the local record's favor:
///   a delete/edit made on this device seconds after a sync pushed
///   the row must not lose to that row's server timestamp just
///   because the device clock runs slightly behind the server.
///   A genuine edit elsewhere more than 2 minutes after the local
///   delete/edit still wins. A record only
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
///   it keeps devices consistent).
/// * Phase 6B planning sync uses the same rules for budgets, goals
///   and bills (migration 09 adds their deleted_at soft-delete
///   columns and the 'quarterly' bill cadence the app offers).
///   Budget identity is (category): the schema allows one budget
///   per category per period, so a local budget whose category
///   already has a cloud row adopts that row's id instead of
///   colliding with the unique index. Bills/goals have no account
///   reference in the schema or the app model, so none is synced.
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
  Future<List<Row>> fetchBudgets(String userId);
  Future<void> upsertBudgets(List<Row> rows);
  Future<List<Row>> fetchGoals(String userId);
  Future<void> upsertGoals(List<Row> rows);
  Future<List<Row>> fetchBills(String userId);
  Future<void> upsertBills(List<Row> rows);
  Future<List<Row>> fetchKhataPeople(String userId);
  Future<void> upsertKhataPeople(List<Row> rows);
  Future<List<Row>> fetchKhataEntries(String userId);
  Future<void> upsertKhataEntries(List<Row> rows);

  /// Phase 13 tables: khata_commitments, committees,
  /// committee_payments, zakat_records (migration 13).
  Future<List<Row>> fetchPhase13(String table, String userId);
  Future<void> upsertPhase13(String table, List<Row> rows);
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
    this.budgetIds = const {},
    this.goalIds = const {},
    this.billIds = const {},
    this.deletedBudgets = const [],
    this.deletedGoals = const [],
    this.deletedBills = const [],
    this.khataPersonIds = const {},
    this.khataEntryIds = const {},
    this.deletedKhataPeople = const [],
    this.deletedKhataEntries = const [],
    this.recordIds = const {},
    this.deletedRecords = const [],
    this.preferencesChanged = false,
  });

  final Set<String> accountIds;
  final Set<String> transactionIds;
  final List<Account> deletedAccounts;
  final List<Transaction> deletedTransactions;
  final Set<String> budgetIds;
  final Set<String> goalIds;
  final Set<String> billIds;
  final List<Budget> deletedBudgets;
  final List<SavingsGoal> deletedGoals;
  final List<Bill> deletedBills;
  final Set<String> khataPersonIds;
  final Set<String> khataEntryIds;
  final List<KhataPerson> deletedKhataPeople;
  final List<KhataEntry> deletedKhataEntries;

  /// Phase 13 records, encoded 'kind:id' (commitment|committee|
  /// committeePayment|zakat).
  final Set<String> recordIds;
  final List<Phase13Deleted> deletedRecords;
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

class BudgetTombstone {
  const BudgetTombstone({required this.budget, required this.deletedAt});
  final Budget budget;
  final DateTime deletedAt;
  Map<String, dynamic> toJson() => {
    'budget': budget.toJson(),
    'deletedAt': deletedAt.toIso8601String(),
  };
  factory BudgetTombstone.fromJson(Map<String, dynamic> json) =>
      BudgetTombstone(
        budget: Budget.fromJson(json['budget'] as Map<String, dynamic>),
        deletedAt: DateTime.parse(json['deletedAt'] as String),
      );
}

class GoalTombstone {
  const GoalTombstone({required this.goal, required this.deletedAt});
  final SavingsGoal goal;
  final DateTime deletedAt;
  Map<String, dynamic> toJson() => {
    'goal': goal.toJson(),
    'deletedAt': deletedAt.toIso8601String(),
  };
  factory GoalTombstone.fromJson(Map<String, dynamic> json) => GoalTombstone(
    goal: SavingsGoal.fromJson(json['goal'] as Map<String, dynamic>),
    deletedAt: DateTime.parse(json['deletedAt'] as String),
  );
}

class BillTombstone {
  const BillTombstone({required this.bill, required this.deletedAt});
  final Bill bill;
  final DateTime deletedAt;
  Map<String, dynamic> toJson() => {
    'bill': bill.toJson(),
    'deletedAt': deletedAt.toIso8601String(),
  };
  factory BillTombstone.fromJson(Map<String, dynamic> json) => BillTombstone(
    bill: Bill.fromJson(json['bill'] as Map<String, dynamic>),
    deletedAt: DateTime.parse(json['deletedAt'] as String),
  );
}

class KhataPersonTombstone {
  const KhataPersonTombstone({required this.person, required this.deletedAt});
  final KhataPerson person;
  final DateTime deletedAt;
  Map<String, dynamic> toJson() => {
    'person': person.toJson(),
    'deletedAt': deletedAt.toIso8601String(),
  };
  factory KhataPersonTombstone.fromJson(Map<String, dynamic> json) =>
      KhataPersonTombstone(
        person: KhataPerson.fromJson(json['person'] as Map<String, dynamic>),
        deletedAt: DateTime.parse(json['deletedAt'] as String),
      );
}

class KhataEntryTombstone {
  const KhataEntryTombstone({required this.entry, required this.deletedAt});
  final KhataEntry entry;
  final DateTime deletedAt;
  Map<String, dynamic> toJson() => {
    'entry': entry.toJson(),
    'deletedAt': deletedAt.toIso8601String(),
  };
  factory KhataEntryTombstone.fromJson(Map<String, dynamic> json) =>
      KhataEntryTombstone(
        entry: KhataEntry.fromJson(json['entry'] as Map<String, dynamic>),
        deletedAt: DateTime.parse(json['deletedAt'] as String),
      );
}

class Phase13Deleted {
  const Phase13Deleted(this.kind, this.payload);
  final String kind;
  final Map<String, dynamic> payload;
}

class RecordTombstone {
  const RecordTombstone({
    required this.kind,
    required this.payload,
    required this.deletedAt,
  });
  final String kind;
  final Map<String, dynamic> payload;
  final DateTime deletedAt;
  Map<String, dynamic> toJson() => {
    'kind': kind,
    'payload': payload,
    'deletedAt': deletedAt.toIso8601String(),
  };
  factory RecordTombstone.fromJson(Map<String, dynamic> json) =>
      RecordTombstone(
        kind: json['kind'] as String,
        payload: (json['payload'] as Map).cast<String, dynamic>(),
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
    Set<String>? dirtyBudgetIds,
    Set<String>? dirtyGoalIds,
    Set<String>? dirtyBillIds,
    Map<String, BudgetTombstone>? budgetTombstones,
    Map<String, GoalTombstone>? goalTombstones,
    Map<String, BillTombstone>? billTombstones,
    Set<String>? knownAccountIds,
    Set<String>? knownTransactionIds,
    Set<String>? knownBudgetIds,
    Set<String>? knownGoalIds,
    Set<String>? knownBillIds,
    Set<String>? dirtyKhataPersonIds,
    Set<String>? dirtyKhataEntryIds,
    Map<String, KhataPersonTombstone>? khataPersonTombstones,
    Map<String, KhataEntryTombstone>? khataEntryTombstones,
    Set<String>? knownKhataPersonIds,
    Set<String>? knownKhataEntryIds,
    Set<String>? dirtyRecordIds,
    Map<String, RecordTombstone>? recordTombstones,
    Set<String>? knownRecordIds,
    this.preferencesDirty = false,
    this.preferencesUpdatedAt,
    this.lastSyncedAt,
    this.guestClaimPending = false,
  }) : dirtyAccountIds = dirtyAccountIds ?? {},
       dirtyTransactionIds = dirtyTransactionIds ?? {},
       accountTombstones = accountTombstones ?? {},
       transactionTombstones = transactionTombstones ?? {},
       dirtyBudgetIds = dirtyBudgetIds ?? {},
       dirtyGoalIds = dirtyGoalIds ?? {},
       dirtyBillIds = dirtyBillIds ?? {},
       budgetTombstones = budgetTombstones ?? {},
       goalTombstones = goalTombstones ?? {},
       billTombstones = billTombstones ?? {},
       knownAccountIds = knownAccountIds ?? {},
       knownTransactionIds = knownTransactionIds ?? {},
       knownBudgetIds = knownBudgetIds ?? {},
       knownGoalIds = knownGoalIds ?? {},
       knownBillIds = knownBillIds ?? {},
       dirtyKhataPersonIds = dirtyKhataPersonIds ?? {},
       dirtyKhataEntryIds = dirtyKhataEntryIds ?? {},
       khataPersonTombstones = khataPersonTombstones ?? {},
       khataEntryTombstones = khataEntryTombstones ?? {},
       knownKhataPersonIds = knownKhataPersonIds ?? {},
       knownKhataEntryIds = knownKhataEntryIds ?? {},
       dirtyRecordIds = dirtyRecordIds ?? {},
       recordTombstones = recordTombstones ?? {},
       knownRecordIds = knownRecordIds ?? {};

  final Set<String> dirtyAccountIds;
  final Set<String> dirtyTransactionIds;
  final Map<String, AccountTombstone> accountTombstones;
  final Map<String, TransactionTombstone> transactionTombstones;
  final Set<String> dirtyBudgetIds;
  final Set<String> dirtyGoalIds;
  final Set<String> dirtyBillIds;
  final Map<String, BudgetTombstone> budgetTombstones;
  final Map<String, GoalTombstone> goalTombstones;
  final Map<String, BillTombstone> billTombstones;

  /// Ids this device has seen in the cloud, used to tell "new local
  /// record" apart from "deleted on another device".
  final Set<String> knownAccountIds;
  final Set<String> knownTransactionIds;
  final Set<String> knownBudgetIds;
  final Set<String> knownGoalIds;
  final Set<String> knownBillIds;
  final Set<String> dirtyKhataPersonIds;
  final Set<String> dirtyKhataEntryIds;
  final Map<String, KhataPersonTombstone> khataPersonTombstones;
  final Map<String, KhataEntryTombstone> khataEntryTombstones;
  final Set<String> knownKhataPersonIds;
  final Set<String> knownKhataEntryIds;
  final Set<String> dirtyRecordIds;
  final Map<String, RecordTombstone> recordTombstones;
  final Set<String> knownRecordIds;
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
      dirtyBudgetIds.isNotEmpty ||
      dirtyGoalIds.isNotEmpty ||
      dirtyBillIds.isNotEmpty ||
      budgetTombstones.isNotEmpty ||
      goalTombstones.isNotEmpty ||
      billTombstones.isNotEmpty ||
      dirtyKhataPersonIds.isNotEmpty ||
      dirtyKhataEntryIds.isNotEmpty ||
      khataPersonTombstones.isNotEmpty ||
      khataEntryTombstones.isNotEmpty ||
      dirtyRecordIds.isNotEmpty ||
      recordTombstones.isNotEmpty ||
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
    'dirtyBudgetIds': dirtyBudgetIds.toList(),
    'dirtyGoalIds': dirtyGoalIds.toList(),
    'dirtyBillIds': dirtyBillIds.toList(),
    'budgetTombstones': {
      for (final e in budgetTombstones.entries) e.key: e.value.toJson(),
    },
    'goalTombstones': {
      for (final e in goalTombstones.entries) e.key: e.value.toJson(),
    },
    'billTombstones': {
      for (final e in billTombstones.entries) e.key: e.value.toJson(),
    },
    'knownAccountIds': knownAccountIds.toList(),
    'knownTransactionIds': knownTransactionIds.toList(),
    'knownBudgetIds': knownBudgetIds.toList(),
    'knownGoalIds': knownGoalIds.toList(),
    'knownBillIds': knownBillIds.toList(),
    'dirtyKhataPersonIds': dirtyKhataPersonIds.toList(),
    'dirtyKhataEntryIds': dirtyKhataEntryIds.toList(),
    'khataPersonTombstones': {
      for (final e in khataPersonTombstones.entries) e.key: e.value.toJson(),
    },
    'khataEntryTombstones': {
      for (final e in khataEntryTombstones.entries) e.key: e.value.toJson(),
    },
    'knownKhataPersonIds': knownKhataPersonIds.toList(),
    'knownKhataEntryIds': knownKhataEntryIds.toList(),
    'dirtyRecordIds': dirtyRecordIds.toList(),
    'recordTombstones': {
      for (final e in recordTombstones.entries) e.key: e.value.toJson(),
    },
    'knownRecordIds': knownRecordIds.toList(),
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
    dirtyBudgetIds: ((json['dirtyBudgetIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    dirtyGoalIds: ((json['dirtyGoalIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    dirtyBillIds: ((json['dirtyBillIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    budgetTombstones: {
      for (final e
          in ((json['budgetTombstones'] as Map<String, dynamic>?) ?? const {})
              .entries)
        e.key: BudgetTombstone.fromJson(e.value as Map<String, dynamic>),
    },
    goalTombstones: {
      for (final e
          in ((json['goalTombstones'] as Map<String, dynamic>?) ?? const {})
              .entries)
        e.key: GoalTombstone.fromJson(e.value as Map<String, dynamic>),
    },
    billTombstones: {
      for (final e
          in ((json['billTombstones'] as Map<String, dynamic>?) ?? const {})
              .entries)
        e.key: BillTombstone.fromJson(e.value as Map<String, dynamic>),
    },
    knownAccountIds: ((json['knownAccountIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    knownTransactionIds: ((json['knownTransactionIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    knownBudgetIds: ((json['knownBudgetIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    knownGoalIds: ((json['knownGoalIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    knownBillIds: ((json['knownBillIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    dirtyKhataPersonIds: ((json['dirtyKhataPersonIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    dirtyKhataEntryIds: ((json['dirtyKhataEntryIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    khataPersonTombstones: {
      for (final e
          in ((json['khataPersonTombstones'] as Map<String, dynamic>?) ??
                  const {})
              .entries)
        e.key: KhataPersonTombstone.fromJson(e.value as Map<String, dynamic>),
    },
    khataEntryTombstones: {
      for (final e
          in ((json['khataEntryTombstones'] as Map<String, dynamic>?) ??
                  const {})
              .entries)
        e.key: KhataEntryTombstone.fromJson(e.value as Map<String, dynamic>),
    },
    knownKhataPersonIds: ((json['knownKhataPersonIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    knownKhataEntryIds: ((json['knownKhataEntryIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    dirtyRecordIds: ((json['dirtyRecordIds'] as List?) ?? const [])
        .cast<String>()
        .toSet(),
    recordTombstones: {
      for (final e
          in ((json['recordTombstones'] as Map<String, dynamic>?) ?? const {})
              .entries)
        e.key: RecordTombstone.fromJson(e.value as Map<String, dynamic>),
    },
    knownRecordIds: ((json['knownRecordIds'] as List?) ?? const [])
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
  // Phase 12: wallet accounts (Easypaisa/JazzCash presets). The
  // schema check constraint has allowed 'wallet' since migration 02.
  AccountType.wallet => 'wallet',
};

AccountType _accountTypeFromDb(String? value) => switch (value) {
  'checking' => AccountType.checking,
  'savings' => AccountType.savings,
  'credit_card' => AccountType.creditCard,
  'wallet' => AccountType.wallet,
  _ => AccountType.cash, // cash, other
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
  // Phase 12 (migration 12). If the column is missing the remote
  // store retries without it, so core sync never breaks.
  'preset': account.preset,
  'currency': currencyCode,
  'opening_balance_minor': account.openingBalanceMinor,
  'included_in_overview': account.includedInOverview,
  'archived_at': archivedAt?.toUtc().toIso8601String(),
};

Account accountFromRow(Row row) => Account(
  id: row['id'] as String,
  name: row['name'] as String,
  type: _accountTypeFromDb(row['type'] as String?),
  // Null when migration 12 is not applied yet (select * simply
  // does not return the column) or no preset was chosen.
  preset: row['preset'] as String?,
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

/// Category kind for a budget's category name (budgets can be set on
/// income categories too, e.g. a Salary target).
String budgetCategoryKind(String category) => switch (category) {
  'Salary' || 'Business' => 'income',
  'Transfer' => 'transfer',
  _ => 'expense',
};

Row budgetToRow(
  Budget budget, {
  required String userId,
  required String currencyCode,
  required String? categoryId,
  DateTime? deletedAt,
}) => {
  'id': budget.id,
  'user_id': userId,
  'category_id': categoryId,
  'period': 'monthly',
  'amount_minor': budget.amountMinor,
  'currency': currencyCode,
  'rollover': budget.rollover,
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};

Budget budgetFromRow(Row row, {required String? categoryName}) => Budget(
  id: row['id'] as String,
  category: categoryName,
  amountMinor: (row['amount_minor'] as num).toInt(),
  rollover: row['rollover'] as bool? ?? false,
  updatedAt: _parseTime(row['updated_at']),
);

Row goalToRow(
  SavingsGoal goal, {
  required String userId,
  required String currencyCode,
  DateTime? deletedAt,
}) => {
  'id': goal.id,
  'user_id': userId,
  'name': goal.name,
  'target_minor': goal.targetMinor,
  'current_minor': goal.currentMinor,
  'currency': currencyCode,
  'target_date': goal.targetDate == null ? null : _dateOnly(goal.targetDate!),
  'status': goal.status.name,
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};

SavingsGoal goalFromRow(Row row) => SavingsGoal(
  id: row['id'] as String,
  name: row['name'] as String,
  targetMinor: (row['target_minor'] as num).toInt(),
  currentMinor: (row['current_minor'] as num?)?.toInt() ?? 0,
  targetDate: row['target_date'] == null
      ? null
      : DateTime.parse(row['target_date'] as String),
  status: GoalStatus.values.byName(row['status'] as String? ?? 'active'),
  updatedAt: _parseTime(row['updated_at']),
);

String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// App cadences are display strings ('Monthly'); the schema stores
/// lowercase and (after migration 09) allows 'quarterly'.
String billCadenceToDb(String cadence) => switch (cadence.toLowerCase()) {
  'weekly' ||
  'monthly' ||
  'quarterly' ||
  'yearly' ||
  'once' => cadence.toLowerCase(),
  _ => 'custom',
};

String billCadenceFromDb(String? cadence) => switch (cadence) {
  'weekly' => 'Weekly',
  'quarterly' => 'Quarterly',
  'yearly' => 'Yearly',
  'once' => 'Once',
  'custom' => 'Custom',
  _ => 'Monthly',
};

/// Schema also allows upcoming/overdue/skipped (backend lifecycle);
/// the app model has confirmed/detected/paid only.
BillState billStateFromDb(String? status) => switch (status) {
  'paid' => BillState.paid,
  'detected' || 'skipped' => BillState.detected,
  _ => BillState.confirmed,
};

Row billToRow(
  Bill bill, {
  required String userId,
  required String currencyCode,
  DateTime? deletedAt,
}) => {
  'id': bill.id,
  'user_id': userId,
  'name': bill.name,
  'amount_minor': bill.amountMinor,
  'currency': currencyCode,
  'due_date': _dateOnly(bill.dueDate),
  'cadence': billCadenceToDb(bill.cadence),
  'status': bill.state.name,
  'is_income': bill.isIncome,
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};

Bill billFromRow(Row row) => Bill(
  id: row['id'] as String,
  name: row['name'] as String,
  amountMinor: (row['amount_minor'] as num).toInt(),
  dueDate: DateTime.parse(row['due_date'] as String),
  cadence: billCadenceFromDb(row['cadence'] as String?),
  state: billStateFromDb(row['status'] as String?),
  isIncome: row['is_income'] as bool? ?? false,
  updatedAt: _parseTime(row['updated_at']),
);

Row khataPersonToRow(
  KhataPerson person, {
  required String userId,
  DateTime? deletedAt,
}) => {
  'id': person.id,
  'user_id': userId,
  'name': person.name,
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};

KhataPerson khataPersonFromRow(Row row) => KhataPerson(
  id: row['id'] as String,
  name: row['name'] as String,
  updatedAt: _parseTime(row['updated_at']),
);

/// DB kind values are snake_case; app enum is camelCase.
String khataKindToDb(KhataKind kind) => switch (kind) {
  KhataKind.borrowed => 'borrowed',
  KhataKind.lent => 'lent',
  KhataKind.repaidGiven => 'repaid_given',
  KhataKind.repaidReceived => 'repaid_received',
};

KhataKind khataKindFromDb(String? value) => switch (value) {
  'lent' => KhataKind.lent,
  'repaid_given' => KhataKind.repaidGiven,
  'repaid_received' => KhataKind.repaidReceived,
  _ => KhataKind.borrowed,
};

Row khataEntryToRow(
  KhataEntry entry, {
  required String userId,
  required String currencyCode,
  required bool transactionInCloud,
  required bool accountInCloud,
  DateTime? deletedAt,
}) => {
  'id': entry.id,
  'user_id': userId,
  'person_id': entry.personId,
  'kind': khataKindToDb(entry.kind),
  'amount_minor': entry.amountMinor,
  'currency': currencyCode,
  'occurred_at': entry.dateTime.toUtc().toIso8601String(),
  // Phase 12 repayment due date (migration 12). Missing column ->
  // remote store retries without it; khata sync still succeeds.
  'due_at': entry.dueAt?.toUtc().toIso8601String(),
  'note': entry.note,
  'account_id': accountInCloud ? entry.accountId : null,
  // Only link when the transaction row exists in the cloud, else
  // the composite FK would fail the whole khata push.
  'transaction_id': transactionInCloud ? entry.transactionId : null,
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};

KhataEntry khataEntryFromRow(Row row) => KhataEntry(
  id: row['id'] as String,
  personId: row['person_id'] as String,
  kind: khataKindFromDb(row['kind'] as String?),
  amountMinor: (row['amount_minor'] as num).toInt(),
  dateTime: DateTime.parse(row['occurred_at'] as String).toLocal(),
  dueAt: _parseTime(row['due_at']),
  note: row['note'] as String? ?? '',
  accountId: row['account_id'] as String?,
  transactionId: row['transaction_id'] as String?,
  updatedAt: _parseTime(row['updated_at']),
);

Row commitmentToRow(
  KhataCommitment c, {
  required String userId,
  required String currencyCode,
  required bool personInCloud,
  DateTime? deletedAt,
}) => {
  'id': c.id,
  'user_id': userId,
  'person_id': personInCloud ? c.personId : null,
  'direction': c.direction.name,
  'amount_minor': c.amountMinor,
  'currency': currencyCode,
  'due_at': c.dueAt.toUtc().toIso8601String(),
  'status': c.status.name,
  'note': c.note,
  'paid_entry_id': c.paidEntryId,
  // Phase 14 (migration 14); stripped on retry if missing.
  'snoozed_until': c.snoozedUntil?.toUtc().toIso8601String(),
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};
KhataCommitment commitmentFromRow(Row r) => KhataCommitment(
  id: r['id'] as String,
  personId: r['person_id'] as String? ?? '',
  direction: CommitmentDirection.values.byName(
    r['direction'] as String? ?? 'pay',
  ),
  amountMinor: (r['amount_minor'] as num).toInt(),
  dueAt: DateTime.parse(r['due_at'] as String).toLocal(),
  status: CommitmentStatus.values.byName(r['status'] as String? ?? 'pending'),
  note: r['note'] as String? ?? '',
  paidEntryId: r['paid_entry_id'] as String?,
  snoozedUntil: _parseTime(r['snoozed_until'])?.toLocal(),
  updatedAt: _parseTime(r['updated_at']),
);

Row committeeToRow(
  Committee c, {
  required String userId,
  required String currencyCode,
  DateTime? deletedAt,
}) => {
  'id': c.id,
  'user_id': userId,
  'name': c.name,
  'members': c.members,
  'installment_minor': c.installmentMinor,
  'currency': currencyCode,
  'start_date': _dateOnly(c.startDate),
  'payment_day': c.paymentDay,
  'my_turn': c.myTurn,
  'organizer': c.organizer,
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};
Committee committeeFromRow(Row r) => Committee(
  id: r['id'] as String,
  name: r['name'] as String,
  members: (r['members'] as num).toInt(),
  installmentMinor: (r['installment_minor'] as num).toInt(),
  startDate: DateTime.parse(r['start_date'] as String),
  paymentDay: (r['payment_day'] as num?)?.toInt() ?? 1,
  myTurn: (r['my_turn'] as num?)?.toInt() ?? 1,
  organizer: r['organizer'] as String? ?? '',
  updatedAt: _parseTime(r['updated_at']),
);

Row committeePaymentToRow(
  CommitteePayment p, {
  required String userId,
  required String currencyCode,
  required bool committeeInCloud,
  required bool transactionInCloud,
  required bool accountInCloud,
  DateTime? deletedAt,
}) => {
  'id': p.id,
  'user_id': userId,
  'committee_id': committeeInCloud ? p.committeeId : null,
  'month_index': p.monthIndex,
  'kind': p.kind.name,
  'amount_minor': p.amountMinor,
  'currency': currencyCode,
  'paid_at': p.paidAt.toUtc().toIso8601String(),
  'account_id': accountInCloud ? p.accountId : null,
  'transaction_id': transactionInCloud ? p.transactionId : null,
  'note': p.note,
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};
CommitteePayment committeePaymentFromRow(Row r) => CommitteePayment(
  id: r['id'] as String,
  committeeId: r['committee_id'] as String? ?? '',
  monthIndex: (r['month_index'] as num).toInt(),
  kind: CommitteePaymentKind.values.byName(
    r['kind'] as String? ?? 'instalment',
  ),
  amountMinor: (r['amount_minor'] as num).toInt(),
  paidAt: DateTime.parse(r['paid_at'] as String).toLocal(),
  accountId: r['account_id'] as String?,
  transactionId: r['transaction_id'] as String?,
  note: r['note'] as String? ?? '',
  updatedAt: _parseTime(r['updated_at']),
);

Row zakatToRow(
  ZakatRecord z, {
  required String userId,
  required String currencyCode,
  DateTime? deletedAt,
}) => {
  'id': z.id,
  'user_id': userId,
  'currency': currencyCode,
  'cash_minor': z.cashMinor,
  'bank_minor': z.bankMinor,
  'gold_grams': z.goldGrams,
  'gold_rate_minor_per_gram': z.goldRateMinorPerGram,
  'silver_grams': z.silverGrams,
  'silver_rate_minor_per_gram': z.silverRateMinorPerGram,
  'inventory_minor': z.inventoryMinor,
  'receivables_minor': z.receivablesMinor,
  'investments_minor': z.investmentsMinor,
  'debts_minor': z.debtsMinor,
  'basis': z.basis,
  'net_minor': z.netMinor,
  'nisab_minor': z.nisabMinor,
  'zakat_minor': z.zakatMinor,
  'anniversary': z.anniversary == null ? null : _dateOnly(z.anniversary!),
  'calculated_at': z.createdAt.toUtc().toIso8601String(),
  'deleted_at': deletedAt?.toUtc().toIso8601String(),
};
ZakatRecord zakatFromRow(Row r) => ZakatRecord(
  id: r['id'] as String,
  createdAt: DateTime.parse(r['calculated_at'] as String).toLocal(),
  cashMinor: (r['cash_minor'] as num?)?.toInt() ?? 0,
  bankMinor: (r['bank_minor'] as num?)?.toInt() ?? 0,
  goldGrams: (r['gold_grams'] as num?)?.toDouble() ?? 0,
  goldRateMinorPerGram: (r['gold_rate_minor_per_gram'] as num?)?.toInt() ?? 0,
  silverGrams: (r['silver_grams'] as num?)?.toDouble() ?? 0,
  silverRateMinorPerGram:
      (r['silver_rate_minor_per_gram'] as num?)?.toInt() ?? 0,
  inventoryMinor: (r['inventory_minor'] as num?)?.toInt() ?? 0,
  receivablesMinor: (r['receivables_minor'] as num?)?.toInt() ?? 0,
  investmentsMinor: (r['investments_minor'] as num?)?.toInt() ?? 0,
  debtsMinor: (r['debts_minor'] as num?)?.toInt() ?? 0,
  basis: r['basis'] as String? ?? 'silver',
  netMinor: (r['net_minor'] as num?)?.toInt() ?? 0,
  nisabMinor: (r['nisab_minor'] as num?)?.toInt() ?? 0,
  zakatMinor: (r['zakat_minor'] as num?)?.toInt() ?? 0,
  anniversary: r['anniversary'] == null
      ? null
      : DateTime.parse(r['anniversary'] as String),
  updatedAt: _parseTime(r['updated_at']),
);

final DateTime _epoch = DateTime.fromMillisecondsSinceEpoch(0);

/// See the clock-skew note at the top of this file.
const Duration _clockSkew = Duration(minutes: 2);

bool _localTimeWins(DateTime localTime, DateTime remoteUpdated) =>
    !localTime.add(_clockSkew).isBefore(remoteUpdated);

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
    this.dirtyBudgetIds = const {},
    this.dirtyGoalIds = const {},
    this.dirtyBillIds = const {},
    this.dirtyKhataPersonIds = const {},
    this.dirtyKhataEntryIds = const {},
    this.dirtyRecordIds = const {},
    required this.preferencesDirty,
    required this.guestHadData,
  });
  final AppData data;
  final Set<String> dirtyAccountIds;
  final Set<String> dirtyTransactionIds;
  final Set<String> dirtyBudgetIds;
  final Set<String> dirtyGoalIds;
  final Set<String> dirtyBillIds;
  final Set<String> dirtyKhataPersonIds;
  final Set<String> dirtyKhataEntryIds;
  final Set<String> dirtyRecordIds;
  final bool preferencesDirty;
  final bool guestHadData;
}

/// Claims guest data into [userId]'s cache. [existing] is the user's
/// previously cached data on this device, if any. Union merge:
/// records only the guest has are added (ids remapped
/// deterministically), records both have keep the user's version,
/// nothing is deleted from either side. Planning records
/// (budgets/goals/bills, Phase 6B) remap and union the same way;
/// budgets additionally dedupe by category, because the schema
/// allows only one budget per category.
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
  String remapPlanning(String kind, String id) =>
      deterministicSyncId(userId: userId, kind: kind, legacyId: id);
  final guestBudgets = [
    for (final b in guest.budgets)
      b.copyWith(id: remapPlanning('budget', b.id)),
  ];
  final guestGoals = [
    for (final g in guest.goals) g.copyWith(id: remapPlanning('goal', g.id)),
  ];
  final guestBills = [
    for (final b in guest.bills) b.copyWith(id: remapPlanning('bill', b.id)),
  ];
  String remapKhataPerson(String id) =>
      deterministicSyncId(userId: userId, kind: 'khata_person', legacyId: id);
  String remapKhataEntry(String id) =>
      deterministicSyncId(userId: userId, kind: 'khata_entry', legacyId: id);
  // A guest person whose name already exists in the account merges
  // into that person (one Ahmed, not two), entries re-pointed.
  final existingPersonByName = <String, String>{
    for (final p in existing?.khataPeople ?? const <KhataPerson>[])
      p.name.trim().toLowerCase(): p.id,
  };
  String guestPersonId(KhataPerson p) =>
      existingPersonByName[p.name.trim().toLowerCase()] ??
      remapKhataPerson(p.id);
  final guestPeople = [
    for (final p in guest.khataPeople) p.copyWith(id: guestPersonId(p)),
  ];
  final guestPersonIdByOld = {
    for (final p in guest.khataPeople) p.id: guestPersonId(p),
  };
  final guestEntries = [
    for (final e in guest.khataEntries)
      e.copyWith(
        id: remapKhataEntry(e.id),
        personId:
            guestPersonIdByOld[e.personId] ?? remapKhataPerson(e.personId),
        accountId: e.accountId == null ? null : remapAccount(e.accountId!),
        transactionId: e.transactionId == null
            ? null
            : remapTx(e.transactionId!),
      ),
  ];

  String remap13(String kind, String id) =>
      deterministicSyncId(userId: userId, kind: kind, legacyId: id);
  final guestCommitments = [
    for (final c in guest.khataCommitments)
      c.copyWith(
        id: remap13('khata_commitment', c.id),
        personId:
            guestPersonIdByOld[c.personId] ?? remapKhataPerson(c.personId),
        paidEntryId: c.paidEntryId == null
            ? null
            : remapKhataEntry(c.paidEntryId!),
      ),
  ];
  final guestCommittees = [
    for (final c in guest.committees)
      c.copyWith(id: remap13('committee', c.id)),
  ];
  final guestCommitteeIdByOld = {
    for (final c in guest.committees) c.id: remap13('committee', c.id),
  };
  final guestCommitteePayments = [
    for (final pay in guest.committeePayments)
      pay.copyWith(
        id: remap13('committee_payment', pay.id),
        committeeId:
            guestCommitteeIdByOld[pay.committeeId] ??
            remap13('committee', pay.committeeId),
        accountId: pay.accountId == null ? null : remapAccount(pay.accountId!),
        transactionId: pay.transactionId == null
            ? null
            : remapTx(pay.transactionId!),
      ),
  ];
  final guestZakat = [
    for (final z in guest.zakatRecords) z.copyWith(id: remap13('zakat', z.id)),
  ];
  Set<String> recordKeys(String kind, Iterable<String> ids) =>
      ids.map((id) => '$kind:$id').toSet();

  final guestHadData =
      guestTxs.isNotEmpty ||
      guestAccounts.any((a) => !_isUntouchedDefaultCash(a, guestTxs)) ||
      guest.budgets.isNotEmpty ||
      guest.goals.isNotEmpty ||
      guest.bills.isNotEmpty ||
      guest.khataEntries.isNotEmpty ||
      guest.khataCommitments.isNotEmpty ||
      guest.committees.isNotEmpty ||
      guest.zakatRecords.isNotEmpty ||
      guest.settings.currencyCode != 'PKR' ||
      guest.settings.startingBalanceMinor != 0 ||
      guest.settings.bufferMinor != 0;

  if (existing == null) {
    return GuestMergeResult(
      data: guest.copyWith(
        accounts: guestAccounts,
        transactions: guestTxs,
        budgets: guestBudgets,
        goals: guestGoals,
        bills: guestBills,
        khataPeople: guestPeople,
        khataEntries: guestEntries,
        khataCommitments: guestCommitments,
        committees: guestCommittees,
        committeePayments: guestCommitteePayments,
        zakatRecords: guestZakat,
        trash: guest.trash,
      ),
      dirtyAccountIds: guestAccounts.map((a) => a.id).toSet(),
      dirtyTransactionIds: guestTxs.map((t) => t.id).toSet(),
      dirtyBudgetIds: guestBudgets.map((b) => b.id).toSet(),
      dirtyGoalIds: guestGoals.map((g) => g.id).toSet(),
      dirtyBillIds: guestBills.map((b) => b.id).toSet(),
      dirtyKhataPersonIds: guestPeople.map((p) => p.id).toSet(),
      dirtyKhataEntryIds: guestEntries.map((e) => e.id).toSet(),
      dirtyRecordIds: {
        ...recordKeys('commitment', guestCommitments.map((e) => e.id)),
        ...recordKeys('committee', guestCommittees.map((e) => e.id)),
        ...recordKeys(
          'committeePayment',
          guestCommitteePayments.map((e) => e.id),
        ),
        ...recordKeys('zakat', guestZakat.map((e) => e.id)),
      },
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
  (List<T>, Set<String>) unionPlanning<T>(
    List<T> user,
    List<T> guestList,
    String Function(T) idOf,
  ) {
    final ids = user.map(idOf).toSet();
    final added = <String>{};
    final result = [
      ...user,
      for (final item in guestList)
        if (ids.add(idOf(item))) item,
    ];
    for (final item in result.skip(user.length)) {
      added.add(idOf(item));
    }
    return (result, added);
  }

  // Budgets dedupe by category as well as id (one per category).
  final budgetCategories = existing.budgets.map((b) => b.category).toSet();
  final budgetIds = existing.budgets.map((b) => b.id).toSet();
  final dirtyBudgets = <String>{};
  final budgets = [...existing.budgets];
  for (final b in guestBudgets) {
    if (budgetIds.add(b.id) && budgetCategories.add(b.category)) {
      budgets.add(b);
      dirtyBudgets.add(b.id);
    }
  }
  final (goals, dirtyGoals) = unionPlanning(
    existing.goals,
    guestGoals,
    (g) => g.id,
  );
  final (bills, dirtyBills) = unionPlanning(
    existing.bills,
    guestBills,
    (b) => b.id,
  );
  final (people, dirtyPeople) = unionPlanning(
    existing.khataPeople,
    guestPeople,
    (p) => p.id,
  );
  final (entries, dirtyEntries) = unionPlanning(
    existing.khataEntries,
    guestEntries,
    (e) => e.id,
  );
  final (commitments, dirtyCommitments) = unionPlanning(
    existing.khataCommitments,
    guestCommitments,
    (e) => e.id,
  );
  final (committees, dirtyCommittees) = unionPlanning(
    existing.committees,
    guestCommittees,
    (e) => e.id,
  );
  final (committeePayments, dirtyCommitteePayments) = unionPlanning(
    existing.committeePayments,
    guestCommitteePayments,
    (e) => e.id,
  );
  final (zakatRecords, dirtyZakat) = unionPlanning(
    existing.zakatRecords,
    guestZakat,
    (e) => e.id,
  );

  return GuestMergeResult(
    data: existing.copyWith(
      accounts: accounts,
      transactions: txs,
      budgets: budgets,
      goals: goals,
      bills: bills,
      khataPeople: people,
      khataEntries: entries,
      khataCommitments: commitments,
      committees: committees,
      committeePayments: committeePayments,
      zakatRecords: zakatRecords,
      trash: existing.trash,
    ),
    dirtyAccountIds: dirtyAccounts,
    dirtyTransactionIds: dirtyTxs,
    dirtyBudgetIds: dirtyBudgets,
    dirtyGoalIds: dirtyGoals,
    dirtyBillIds: dirtyBills,
    dirtyKhataPersonIds: dirtyPeople,
    dirtyKhataEntryIds: dirtyEntries,
    dirtyRecordIds: {
      ...recordKeys('commitment', dirtyCommitments),
      ...recordKeys('committee', dirtyCommittees),
      ...recordKeys('committeePayment', dirtyCommitteePayments),
      ...recordKeys('zakat', dirtyZakat),
    },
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
    this.pausedSections = const {},
  });
  final AppData data;
  final int pushed;
  final int pulled;

  /// Sections ('planning', 'khata') whose database tables/columns
  /// are missing (migration not applied yet). Core sync still
  /// completed; those records stay queued locally and sync
  /// automatically once the migration is applied (Phase 9).
  final Set<String> pausedSections;
}

class _PlanningMerge<T> {
  _PlanningMerge(this.result, this.toPush, this.tombstonesToPush);
  final Map<String, T> result;
  final List<T> toPush;
  final List<(T, DateTime)> tombstonesToPush;
  int pushed = 0;
  int pulled = 0;
}

class SyncEngine {
  SyncEngine(this._remote);
  final RemoteStore _remote;

  /// The accounts/transactions merge rules, generalized for the
  /// Phase 6B planning tables: last-write-wins by updated_at, union
  /// for records only one side has, soft-delete tombstones, and a
  /// previously-known record that vanished from the cloud with no
  /// local edits is deleted locally. Mutates [dirtyIds] and calls
  /// [clearTombstone] for resolved tombstones.
  _PlanningMerge<T> _mergePlanning<T>({
    required List<T> localItems,
    required List<Row> remoteRows,
    required Set<String> dirtyIds,
    required Set<String> knownIds,
    required String Function(T) idOf,
    required DateTime? Function(T) updatedAtOf,
    required T Function(Row) fromRow,
    required (T, DateTime)? Function(String id) tombstoneOf,
    required void Function(String id) clearTombstone,
    required Iterable<String> tombstoneIds,
  }) {
    final localById = {for (final item in localItems) idOf(item): item};
    final remoteById = {for (final r in remoteRows) r['id'] as String: r};
    final merge = _PlanningMerge<T>({}, [], []);

    for (final row in remoteRows) {
      final id = row['id'] as String;
      final remoteUpdated = _parseTime(row['updated_at']) ?? _epoch;
      final deleted = row['deleted_at'] != null;
      final tombstone = tombstoneOf(id);
      if (tombstone != null) {
        if (deleted) {
          clearTombstone(id);
        } else if (_localTimeWins(tombstone.$2, remoteUpdated)) {
          merge.tombstonesToPush.add(tombstone);
          clearTombstone(id);
          merge.pushed++;
        } else {
          // Edited elsewhere after our delete: delete loses (LWW).
          clearTombstone(id);
          merge.result[id] = fromRow(row);
          merge.pulled++;
        }
        continue;
      }
      final localItem = localById[id];
      if (localItem == null) {
        if (!deleted) {
          merge.result[id] = fromRow(row);
          merge.pulled++;
        }
        continue;
      }
      final localWins =
          dirtyIds.contains(id) &&
          _localTimeWins(updatedAtOf(localItem) ?? _epoch, remoteUpdated);
      if (localWins) {
        merge.result[id] = localItem;
        merge.toPush.add(localItem);
        merge.pushed++;
      } else if (deleted) {
        merge.pulled++;
      } else {
        merge.result[id] = fromRow(row);
        merge.pulled++;
      }
      dirtyIds.remove(id);
    }

    for (final item in localItems) {
      final id = idOf(item);
      if (remoteById.containsKey(id)) continue;
      if (!dirtyIds.contains(id) && knownIds.contains(id)) {
        merge.pulled++; // hard-deleted elsewhere, no local edits
        continue;
      }
      merge.result[id] = item;
      merge.toPush.add(item);
      dirtyIds.remove(id);
      merge.pushed++;
    }
    // Tombstones for records the cloud never had: nothing to push.
    for (final id in tombstoneIds.toList()) {
      if (!remoteById.containsKey(id)) clearTombstone(id);
    }
    return merge;
  }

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

    // Phase 9 graceful degradation: if migrations 09/10 are not
    // applied yet, planning/khata fetches fail with a schema error.
    // That must NOT block core sync (Ahmed hit exactly this: one
    // missing deleted_at column stopped everything). The section
    // pauses, its records stay queued locally, and every sync
    // re-probes, so it recovers by itself once the SQL is applied.
    final pausedSections = <String>{};
    Future<List<Row>?> fetchSection(
      String section,
      Future<List<Row>> Function() fetch,
    ) async {
      try {
        return await fetch();
      } on SyncException catch (e) {
        if (e.kind == SyncErrorKind.schema) {
          pausedSections.add(section);
          return null;
        }
        rethrow;
      }
    }

    final remoteBudgetRows = await fetchSection(
      'planning',
      () => _remote.fetchBudgets(userId),
    );
    final remoteGoalRows = pausedSections.contains('planning')
        ? null
        : await fetchSection('planning', () => _remote.fetchGoals(userId));
    final remoteBillRows = pausedSections.contains('planning')
        ? null
        : await fetchSection('planning', () => _remote.fetchBills(userId));
    final remotePeopleRows = await fetchSection(
      'khata',
      () => _remote.fetchKhataPeople(userId),
    );
    final remoteEntryRows = pausedSections.contains('khata')
        ? null
        : await fetchSection('khata', () => _remote.fetchKhataEntries(userId));

    final phase13Rows = <String, List<Row>?>{};
    for (final table in const [
      'khata_commitments',
      'committees',
      'committee_payments',
      'zakat_records',
    ]) {
      phase13Rows[table] = pausedSections.contains('phase13')
          ? null
          : await fetchSection(
              'phase13',
              () => _remote.fetchPhase13(table, userId),
            );
    }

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
        } else if (_localTimeWins(tombstone.deletedAt, remoteUpdated)) {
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
          _localTimeWins(localAccount.updatedAt ?? _epoch, remoteUpdated);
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
        } else if (_localTimeWins(tombstone.deletedAt, remoteUpdated)) {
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
          _localTimeWins(localTx.updatedAt ?? _epoch, remoteUpdated);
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

    // ---- Planning + Khata merge (Phase 6B / 9) ----
    // Result maps default to local data: a paused section (missing
    // migration) keeps local records and its queue untouched.
    var resultBudgets = {for (final b in local.budgets) b.id: b};
    var resultGoals = {for (final g in local.goals) g.id: g};
    var resultBills = {for (final b in local.bills) b.id: b};
    var resultPeople = {for (final p in local.khataPeople) p.id: p};
    var resultEntries = {for (final e in local.khataEntries) e.id: e};
    var resultCommitments = {for (final e in local.khataCommitments) e.id: e};
    var resultCommittees = {for (final e in local.committees) e.id: e};
    var resultCommitteePayments = {
      for (final e in local.committeePayments) e.id: e,
    };
    var resultZakat = {for (final e in local.zakatRecords) e.id: e};

    // Snapshot section queues: if a push hits a schema error after
    // the merge consumed dirty marks, restore them so nothing is
    // lost and the next sync (post-migration) retries.
    final planningSnapshot = (
      dirtyBudgets: {...meta.dirtyBudgetIds},
      dirtyGoals: {...meta.dirtyGoalIds},
      dirtyBills: {...meta.dirtyBillIds},
      budgetTombstones: {...meta.budgetTombstones},
      goalTombstones: {...meta.goalTombstones},
      billTombstones: {...meta.billTombstones},
    );
    final khataSnapshot = (
      dirtyPeople: {...meta.dirtyKhataPersonIds},
      dirtyEntries: {...meta.dirtyKhataEntryIds},
      personTombstones: {...meta.khataPersonTombstones},
      entryTombstones: {...meta.khataEntryTombstones},
    );

    if (remoteBudgetRows != null &&
        remoteGoalRows != null &&
        remoteBillRows != null) {
      final budgetRows = remoteBudgetRows;
      final goalRows = remoteGoalRows;
      final billRows = remoteBillRows;
      try {
        // ---- Planning merge (Phase 6B: budgets, goals, bills) ----
        // Budgets: one per category. If the cloud already has a budget
        // for a category under a different id (created on another
        // device), the local budget adopts the cloud id so the push
        // updates that row instead of violating the unique index.
        final remoteBudgetByCategory = <String?, Row>{};
        for (final row in budgetRows) {
          if (row['deleted_at'] != null) continue;
          final category = categories.nameFor(row['category_id'] as String?);
          final existingRow = remoteBudgetByCategory[category];
          if (existingRow == null ||
              (_parseTime(row['updated_at']) ?? _epoch).isAfter(
                _parseTime(existingRow['updated_at']) ?? _epoch,
              )) {
            remoteBudgetByCategory[category] = row;
          }
        }
        final localBudgetIds = local.budgets.map((b) => b.id).toSet();
        final adoptedBudgets = <Budget>[];
        for (final budget in local.budgets) {
          final cloudRow = remoteBudgetByCategory[budget.category];
          final cloudId = cloudRow?['id'] as String?;
          if (cloudId != null &&
              cloudId != budget.id &&
              !localBudgetIds.contains(cloudId)) {
            if (meta.dirtyBudgetIds.remove(budget.id)) {
              meta.dirtyBudgetIds.add(cloudId);
            }
            adoptedBudgets.add(budget.copyWith(id: cloudId));
          } else {
            adoptedBudgets.add(budget);
          }
        }
        // A deleted local budget whose category lives in the cloud
        // under another id tombstones that row.
        for (final entry in meta.budgetTombstones.entries.toList()) {
          final cloudRow = remoteBudgetByCategory[entry.value.budget.category];
          final cloudId = cloudRow?['id'] as String?;
          if (cloudId != null && cloudId != entry.key) {
            meta.budgetTombstones.remove(entry.key);
            meta.budgetTombstones[cloudId] = BudgetTombstone(
              budget: entry.value.budget.copyWith(id: cloudId),
              deletedAt: entry.value.deletedAt,
            );
          }
        }

        // Older duplicate rows for a category (different starts_on)
        // are ignored rather than pulled as a second budget.
        final chosenBudgetRowIds = remoteBudgetByCategory.values
            .map((r) => r['id'] as String)
            .toSet();
        final budgetMerge = _mergePlanning<Budget>(
          localItems: adoptedBudgets,
          remoteRows: [
            for (final row in budgetRows)
              if (row['deleted_at'] != null ||
                  chosenBudgetRowIds.contains(row['id']))
                row,
          ],
          dirtyIds: meta.dirtyBudgetIds,
          knownIds: meta.knownBudgetIds,
          idOf: (b) => b.id,
          updatedAtOf: (b) => b.updatedAt,
          fromRow: (row) => budgetFromRow(
            row,
            categoryName: categories.nameFor(row['category_id'] as String?),
          ),
          tombstoneOf: (id) {
            final t = meta.budgetTombstones[id];
            return t == null ? null : (t.budget, t.deletedAt);
          },
          clearTombstone: meta.budgetTombstones.remove,
          tombstoneIds: meta.budgetTombstones.keys,
        );
        final goalMerge = _mergePlanning<SavingsGoal>(
          localItems: local.goals,
          remoteRows: goalRows,
          dirtyIds: meta.dirtyGoalIds,
          knownIds: meta.knownGoalIds,
          idOf: (g) => g.id,
          updatedAtOf: (g) => g.updatedAt,
          fromRow: goalFromRow,
          tombstoneOf: (id) {
            final t = meta.goalTombstones[id];
            return t == null ? null : (t.goal, t.deletedAt);
          },
          clearTombstone: meta.goalTombstones.remove,
          tombstoneIds: meta.goalTombstones.keys,
        );
        final billMerge = _mergePlanning<Bill>(
          localItems: local.bills,
          remoteRows: billRows,
          dirtyIds: meta.dirtyBillIds,
          knownIds: meta.knownBillIds,
          idOf: (b) => b.id,
          updatedAtOf: (b) => b.updatedAt,
          fromRow: billFromRow,
          tombstoneOf: (id) {
            final t = meta.billTombstones[id];
            return t == null ? null : (t.bill, t.deletedAt);
          },
          clearTombstone: meta.billTombstones.remove,
          tombstoneIds: meta.billTombstones.keys,
        );
        pushed += budgetMerge.pushed + goalMerge.pushed + billMerge.pushed;
        pulled += budgetMerge.pulled + goalMerge.pulled + billMerge.pulled;

        // Push planning after accounts/transactions (budgets reference
        // categories only; goals/bills reference nothing).
        Future<String?> budgetCategoryId(Budget budget) async {
          final category = budget.category;
          if (category == null) return null;
          final kind = budgetCategoryKind(category);
          final existing = categories.idFor(category, kind);
          if (existing != null) return existing;
          final created = await _remote.createCategory(
            userId: userId,
            name: category,
            kind: kind,
          );
          categories.add(created);
          return created['id'] as String;
        }

        final budgetRowsToPush = <Row>[];
        for (final budget in budgetMerge.toPush) {
          if (budget.amountMinor < 0) continue;
          budgetRowsToPush.add(
            budgetToRow(
              budget,
              userId: userId,
              currencyCode: currency,
              categoryId: await budgetCategoryId(budget),
            ),
          );
        }
        for (final (budget, deletedAt) in budgetMerge.tombstonesToPush) {
          budgetRowsToPush.add(
            budgetToRow(
              budget,
              userId: userId,
              currencyCode: currency,
              categoryId: await budgetCategoryId(budget),
              deletedAt: deletedAt,
            ),
          );
        }
        if (budgetRowsToPush.isNotEmpty) {
          await _remote.upsertBudgets(budgetRowsToPush);
        }
        final goalRowsToPush = <Row>[
          for (final goal in goalMerge.toPush)
            if (goal.targetMinor > 0 && goal.name.trim().isNotEmpty)
              goalToRow(goal, userId: userId, currencyCode: currency),
          for (final (goal, deletedAt) in goalMerge.tombstonesToPush)
            goalToRow(
              goal,
              userId: userId,
              currencyCode: currency,
              deletedAt: deletedAt,
            ),
        ];
        if (goalRowsToPush.isNotEmpty) {
          await _remote.upsertGoals(goalRowsToPush);
        }
        final billRowsToPush = <Row>[
          for (final bill in billMerge.toPush)
            if (bill.amountMinor > 0 && bill.name.trim().isNotEmpty)
              billToRow(bill, userId: userId, currencyCode: currency),
          for (final (bill, deletedAt) in billMerge.tombstonesToPush)
            billToRow(
              bill,
              userId: userId,
              currencyCode: currency,
              deletedAt: deletedAt,
            ),
        ];
        if (billRowsToPush.isNotEmpty) {
          await _remote.upsertBills(billRowsToPush);
        }
        resultBudgets = budgetMerge.result;
        resultGoals = goalMerge.result;
        resultBills = billMerge.result;
      } on SyncException catch (e) {
        if (e.kind != SyncErrorKind.schema) rethrow;
        pausedSections.add('planning');
        meta.dirtyBudgetIds
          ..clear()
          ..addAll(planningSnapshot.dirtyBudgets);
        meta.dirtyGoalIds
          ..clear()
          ..addAll(planningSnapshot.dirtyGoals);
        meta.dirtyBillIds
          ..clear()
          ..addAll(planningSnapshot.dirtyBills);
        meta.budgetTombstones
          ..clear()
          ..addAll(planningSnapshot.budgetTombstones);
        meta.goalTombstones
          ..clear()
          ..addAll(planningSnapshot.goalTombstones);
        meta.billTombstones
          ..clear()
          ..addAll(planningSnapshot.billTombstones);
      }
    }

    // ---- Udhar Khata merge (Phase 9) ----
    if (remotePeopleRows != null && remoteEntryRows != null) {
      try {
        final peopleMerge = _mergePlanning<KhataPerson>(
          localItems: local.khataPeople,
          remoteRows: remotePeopleRows,
          dirtyIds: meta.dirtyKhataPersonIds,
          knownIds: meta.knownKhataPersonIds,
          idOf: (p) => p.id,
          updatedAtOf: (p) => p.updatedAt,
          fromRow: khataPersonFromRow,
          tombstoneOf: (id) {
            final t = meta.khataPersonTombstones[id];
            return t == null ? null : (t.person, t.deletedAt);
          },
          clearTombstone: meta.khataPersonTombstones.remove,
          tombstoneIds: meta.khataPersonTombstones.keys,
        );
        // Entries whose person was deleted locally (tombstone) or
        // is unknown are kept local, never pushed into an FK error.
        final entryMerge = _mergePlanning<KhataEntry>(
          localItems: local.khataEntries,
          remoteRows: remoteEntryRows,
          dirtyIds: meta.dirtyKhataEntryIds,
          knownIds: meta.knownKhataEntryIds,
          idOf: (e) => e.id,
          updatedAtOf: (e) => e.updatedAt,
          fromRow: khataEntryFromRow,
          tombstoneOf: (id) {
            final t = meta.khataEntryTombstones[id];
            return t == null ? null : (t.entry, t.deletedAt);
          },
          clearTombstone: meta.khataEntryTombstones.remove,
          tombstoneIds: meta.khataEntryTombstones.keys,
        );
        pushed += peopleMerge.pushed + entryMerge.pushed;
        pulled += peopleMerge.pulled + entryMerge.pulled;
        resultPeople = peopleMerge.result;
        resultEntries = entryMerge.result;

        final cloudTxIds = {...resultTxs.keys, ...remoteTxs.keys};
        final cloudAccountIds = pushableAccountIds;
        final peopleRowsToPush = <Row>[
          for (final person in peopleMerge.toPush)
            if (person.name.trim().isNotEmpty)
              khataPersonToRow(person, userId: userId),
          for (final (person, deletedAt) in peopleMerge.tombstonesToPush)
            khataPersonToRow(person, userId: userId, deletedAt: deletedAt),
        ];
        if (peopleRowsToPush.isNotEmpty) {
          await _remote.upsertKhataPeople(peopleRowsToPush);
        }
        final knownPersonIds = {
          ...resultPeople.keys,
          for (final r in remotePeopleRows) r['id'] as String,
        };
        Row entryRow(KhataEntry e, {DateTime? deletedAt}) => khataEntryToRow(
          e,
          userId: userId,
          currencyCode: currency,
          transactionInCloud:
              e.transactionId != null && cloudTxIds.contains(e.transactionId),
          accountInCloud:
              e.accountId != null && cloudAccountIds.contains(e.accountId),
          deletedAt: deletedAt,
        );
        final entryRowsToPush = <Row>[
          for (final entry in entryMerge.toPush)
            if (entry.amountMinor > 0 &&
                knownPersonIds.contains(entry.personId))
              entryRow(entry),
          for (final (entry, deletedAt) in entryMerge.tombstonesToPush)
            if (knownPersonIds.contains(entry.personId))
              entryRow(entry, deletedAt: deletedAt),
        ];
        if (entryRowsToPush.isNotEmpty) {
          await _remote.upsertKhataEntries(entryRowsToPush);
        }
      } on SyncException catch (e) {
        if (e.kind != SyncErrorKind.schema) rethrow;
        pausedSections.add('khata');
        meta.dirtyKhataPersonIds
          ..clear()
          ..addAll(khataSnapshot.dirtyPeople);
        meta.dirtyKhataEntryIds
          ..clear()
          ..addAll(khataSnapshot.dirtyEntries);
        meta.khataPersonTombstones
          ..clear()
          ..addAll(khataSnapshot.personTombstones);
        meta.khataEntryTombstones
          ..clear()
          ..addAll(khataSnapshot.entryTombstones);
      }
    }

    // ---- Phase 13 records (commitments/committee/zakat) ----
    if (phase13Rows.values.every((r) => r != null)) {
      final recordSnapshot = (
        dirty: {...meta.dirtyRecordIds},
        tombstones: {...meta.recordTombstones},
      );
      Set<String> dirtyFor(String kind) => meta.dirtyRecordIds
          .where((k) => k.startsWith('$kind:'))
          .map((k) => k.substring(kind.length + 1))
          .toSet();
      Set<String> knownFor(String kind) => meta.knownRecordIds
          .where((k) => k.startsWith('$kind:'))
          .map((k) => k.substring(kind.length + 1))
          .toSet();
      void writeDirty(String kind, Set<String> ids) {
        meta.dirtyRecordIds.removeWhere((k) => k.startsWith('$kind:'));
        meta.dirtyRecordIds.addAll(ids.map((id) => '$kind:$id'));
      }

      try {
        _PlanningMerge<T> merge13<T>(
          String kind,
          List<T> localItems,
          List<Row> rows,
          T Function(Row) fromRow,
          T Function(Map<String, dynamic>) fromPayload,
          String Function(T) idOf,
          DateTime? Function(T) updatedAtOf,
        ) {
          final dirty = dirtyFor(kind);
          final merge = _mergePlanning<T>(
            localItems: localItems,
            remoteRows: rows,
            dirtyIds: dirty,
            knownIds: knownFor(kind),
            idOf: idOf,
            updatedAtOf: updatedAtOf,
            fromRow: fromRow,
            tombstoneOf: (id) {
              final tomb = meta.recordTombstones['$kind:$id'];
              return tomb == null
                  ? null
                  : (fromPayload(tomb.payload), tomb.deletedAt);
            },
            clearTombstone: (id) => meta.recordTombstones.remove('$kind:$id'),
            tombstoneIds: meta.recordTombstones.keys
                .where((k) => k.startsWith('$kind:'))
                .map((k) => k.substring(kind.length + 1)),
          );
          writeDirty(kind, dirty);
          pushed += merge.pushed;
          pulled += merge.pulled;
          return merge;
        }

        final commitmentMerge = merge13<KhataCommitment>(
          'commitment',
          local.khataCommitments,
          phase13Rows['khata_commitments']!,
          commitmentFromRow,
          KhataCommitment.fromJson,
          (e) => e.id,
          (e) => e.updatedAt,
        );
        final committeeMerge = merge13<Committee>(
          'committee',
          local.committees,
          phase13Rows['committees']!,
          committeeFromRow,
          Committee.fromJson,
          (e) => e.id,
          (e) => e.updatedAt,
        );
        final paymentMerge = merge13<CommitteePayment>(
          'committeePayment',
          local.committeePayments,
          phase13Rows['committee_payments']!,
          committeePaymentFromRow,
          CommitteePayment.fromJson,
          (e) => e.id,
          (e) => e.updatedAt,
        );
        final zakatMerge = merge13<ZakatRecord>(
          'zakat',
          local.zakatRecords,
          phase13Rows['zakat_records']!,
          zakatFromRow,
          ZakatRecord.fromJson,
          (e) => e.id,
          (e) => e.updatedAt,
        );
        resultCommitments = commitmentMerge.result;
        resultCommittees = committeeMerge.result;
        resultCommitteePayments = paymentMerge.result;
        resultZakat = zakatMerge.result;

        final cloudPersonIds = {
          ...resultPeople.keys,
          for (final r in remotePeopleRows ?? const <Row>[]) r['id'] as String,
        };
        final cloudCommitteeIds = {
          ...resultCommittees.keys,
          for (final r in phase13Rows['committees']!) r['id'] as String,
        };
        final cloudTxIds13 = {...resultTxs.keys, ...remoteTxs.keys};

        Future<void> push13(String table, List<Row> rows) async {
          if (rows.isNotEmpty) await _remote.upsertPhase13(table, rows);
        }

        await push13('khata_commitments', [
          for (final c in commitmentMerge.toPush)
            if (c.amountMinor > 0 && cloudPersonIds.contains(c.personId))
              commitmentToRow(
                c,
                userId: userId,
                currencyCode: currency,
                personInCloud: true,
              ),
          for (final (c, deletedAt) in commitmentMerge.tombstonesToPush)
            if (cloudPersonIds.contains(c.personId))
              commitmentToRow(
                c,
                userId: userId,
                currencyCode: currency,
                personInCloud: true,
                deletedAt: deletedAt,
              ),
        ]);
        await push13('committees', [
          for (final c in committeeMerge.toPush)
            if (c.members > 0 && c.installmentMinor > 0)
              committeeToRow(c, userId: userId, currencyCode: currency),
          for (final (c, deletedAt) in committeeMerge.tombstonesToPush)
            committeeToRow(
              c,
              userId: userId,
              currencyCode: currency,
              deletedAt: deletedAt,
            ),
        ]);
        await push13('committee_payments', [
          for (final pay in paymentMerge.toPush)
            if (pay.amountMinor > 0 &&
                cloudCommitteeIds.contains(pay.committeeId))
              committeePaymentToRow(
                pay,
                userId: userId,
                currencyCode: currency,
                committeeInCloud: true,
                transactionInCloud:
                    pay.transactionId != null &&
                    cloudTxIds13.contains(pay.transactionId),
                accountInCloud:
                    pay.accountId != null &&
                    pushableAccountIds.contains(pay.accountId),
              ),
          for (final (pay, deletedAt) in paymentMerge.tombstonesToPush)
            if (cloudCommitteeIds.contains(pay.committeeId))
              committeePaymentToRow(
                pay,
                userId: userId,
                currencyCode: currency,
                committeeInCloud: true,
                transactionInCloud:
                    pay.transactionId != null &&
                    cloudTxIds13.contains(pay.transactionId),
                accountInCloud:
                    pay.accountId != null &&
                    pushableAccountIds.contains(pay.accountId),
                deletedAt: deletedAt,
              ),
        ]);
        await push13('zakat_records', [
          for (final z in zakatMerge.toPush)
            zakatToRow(z, userId: userId, currencyCode: currency),
          for (final (z, deletedAt) in zakatMerge.tombstonesToPush)
            zakatToRow(
              z,
              userId: userId,
              currencyCode: currency,
              deletedAt: deletedAt,
            ),
        ]);
      } on SyncException catch (e) {
        if (e.kind != SyncErrorKind.schema) rethrow;
        pausedSections.add('phase13');
        meta.dirtyRecordIds
          ..clear()
          ..addAll(recordSnapshot.dirty);
        meta.recordTombstones
          ..clear()
          ..addAll(recordSnapshot.tombstones);
        resultCommitments = {for (final e in local.khataCommitments) e.id: e};
        resultCommittees = {for (final e in local.committees) e.id: e};
        resultCommitteePayments = {
          for (final e in local.committeePayments) e.id: e,
        };
        resultZakat = {for (final e in local.zakatRecords) e.id: e};
      }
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
        // Phase 12 (migration 12); stripped on retry if missing.
        'notify_khata': settings.notifyKhata,
        'notify_committee': settings.notifyCommittee,
        // Phase 14 (migration 14); stripped on retry if missing.
        'language': settings.language,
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
        notifyKhata:
            remotePrefs['notify_khata'] as bool? ?? settings.notifyKhata,
        notifyCommittee:
            remotePrefs['notify_committee'] as bool? ??
            settings.notifyCommittee,
        quietHours: remotePrefs['quiet_hours'] as bool? ?? settings.quietHours,
        language: switch (remotePrefs['language'] as String?) {
          'roman' => 'roman',
          'ur' => 'ur',
          'en' => 'en',
          _ => settings.language,
        },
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
    if (!pausedSections.contains('planning')) {
      meta.knownBudgetIds
        ..clear()
        ..addAll(resultBudgets.keys);
      meta.knownGoalIds
        ..clear()
        ..addAll(resultGoals.keys);
      meta.knownBillIds
        ..clear()
        ..addAll(resultBills.keys);
    }
    if (!pausedSections.contains('khata')) {
      meta.knownKhataPersonIds
        ..clear()
        ..addAll(resultPeople.keys);
      meta.knownKhataEntryIds
        ..clear()
        ..addAll(resultEntries.keys);
    }
    if (!pausedSections.contains('phase13')) {
      meta.knownRecordIds
        ..clear()
        ..addAll(resultCommitments.keys.map((id) => 'commitment:$id'))
        ..addAll(resultCommittees.keys.map((id) => 'committee:$id'))
        ..addAll(
          resultCommitteePayments.keys.map((id) => 'committeePayment:$id'),
        )
        ..addAll(resultZakat.keys.map((id) => 'zakat:$id'));
    }
    meta.lastSyncedAt = now;

    List<T> orderedPlanning<T>(
      List<T> localItems,
      Map<String, T> result,
      String Function(T) idOf,
    ) {
      final localIds = localItems.map(idOf).toSet();
      return [
        for (final item in localItems)
          if (result.containsKey(idOf(item))) result[idOf(item)]!,
        // Adopted budget ids are not in the local list; they and
        // cloud-only records append here.
        for (final entry in result.entries)
          if (!localIds.contains(entry.key)) entry.value,
      ];
    }

    return SyncOutcome(
      data: local.copyWith(
        accounts: orderedAccounts,
        transactions: orderedTxs,
        budgets: orderedPlanning(local.budgets, resultBudgets, (b) => b.id),
        goals: orderedPlanning(local.goals, resultGoals, (g) => g.id),
        bills: orderedPlanning(local.bills, resultBills, (b) => b.id),
        khataPeople: orderedPlanning(
          local.khataPeople,
          resultPeople,
          (p) => p.id,
        ),
        khataEntries: orderedPlanning(
          local.khataEntries,
          resultEntries,
          (e) => e.id,
        ),
        khataCommitments: orderedPlanning(
          local.khataCommitments,
          resultCommitments,
          (e) => e.id,
        ),
        committees: orderedPlanning(
          local.committees,
          resultCommittees,
          (e) => e.id,
        ),
        committeePayments: orderedPlanning(
          local.committeePayments,
          resultCommitteePayments,
          (e) => e.id,
        ),
        zakatRecords: orderedPlanning(
          local.zakatRecords,
          resultZakat,
          (e) => e.id,
        ),
        settings: settings,
      ),
      pushed: pushed,
      pulled: pulled,
      pausedSections: pausedSections,
    );
  }
}
