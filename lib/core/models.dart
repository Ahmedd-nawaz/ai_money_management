/// Core domain models.
///
/// Money is always stored as integer minor units (e.g. paisa/cents) so
/// financial arithmetic is exact. Never store money as a double.
library;

import 'package:uuid/uuid.dart';

enum TxType { income, expense, transfer, refund }

enum TxStatus { posted, pending }

enum AccountType { checking, savings, creditCard, cash, wallet }

enum GoalStatus { active, paused, archived }

enum BillState { confirmed, detected, paid }

enum ReportPeriod { weekly, monthly, yearly }

/// Udhar Khata (Phase 9) entry direction, from the user's point of
/// view. Balance convention: positive net = "dene hain" (I owe the
/// person), negative net = "lene hain" (the person owes me).
enum KhataKind { borrowed, lent, repaidGiven, repaidReceived }

extension KhataKindLabel on KhataKind {
  String get label => switch (this) {
    KhataKind.borrowed => 'Borrowed (udhar liye)',
    KhataKind.lent => 'Lent (udhar diye)',
    KhataKind.repaidGiven => 'Repaid (wapas kiye)',
    KhataKind.repaidReceived => 'Repayment received (wapas milay)',
  };

  /// True when money moves INTO the user's account.
  bool get moneyIn =>
      this == KhataKind.borrowed || this == KhataKind.repaidReceived;

  /// Signed effect on the person balance (positive = I owe more).
  int signedBalance(int amountMinor) => switch (this) {
    KhataKind.borrowed => amountMinor,
    KhataKind.repaidGiven => -amountMinor,
    KhataKind.lent => -amountMinor,
    KhataKind.repaidReceived => amountMinor,
  };
}

/// Category used by khata-linked transactions. Deliberately NOT in
/// [kCategories] (it is not a spending category to pick manually):
/// borrowed/lent principal is neither income nor expense, so
/// calculations exclude this category from income/spending reports
/// while account balances still move.
const String kUdharCategory = 'Udhar';

extension TxTypeLabel on TxType {
  String get label => switch (this) {
    TxType.income => 'Income',
    TxType.expense => 'Expense',
    TxType.transfer => 'Transfer',
    TxType.refund => 'Refund',
  };
}

extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
    AccountType.checking => 'Checking',
    AccountType.savings => 'Savings',
    AccountType.creditCard => 'Credit card',
    AccountType.cash => 'Cash',
    AccountType.wallet => 'Mobile wallet',
  };
}

const Uuid _uuid = Uuid();

/// New records get random UUIDs (Phase 6A) so they can sync to the
/// Supabase tables, whose primary keys are uuid. Pre-6A records have
/// timestamp-based ids; those are remapped on first upload (below).
String newId() => _uuid.v4();

final RegExp _uuidPattern = RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
);

bool isUuid(String id) => _uuidPattern.hasMatch(id);

/// Deterministic UUID for a pre-6A local record, derived from the
/// owning user + record kind + old local id (UUIDv5). The same guest
/// record always remaps to the same cloud id for the same user, so
/// re-login, retry after a failed upload, or re-merging the same
/// guest data upserts the same row instead of duplicating it. The
/// user id is part of the input because the table primary key is the
/// id alone: two users whose devices generated the same legacy id
/// must not collide.
String deterministicSyncId({
  required String userId,
  required String kind,
  required String legacyId,
}) => isUuid(legacyId)
    ? legacyId
    : _uuid.v5(Namespace.url.value, 'ai-money:$userId:$kind:$legacyId');

class Account {
  const Account({
    required this.id,
    required this.name,
    required this.type,
    this.openingBalanceMinor = 0,
    this.includedInOverview = true,
    this.updatedAt,
    this.preset,
  });

  final String id;
  final String name;
  final AccountType type;

  /// Manual preset key (Phase 12): 'cash', 'easypaisa', 'jazzcash',
  /// 'hbl', 'meezan', ... from account_presets.dart. Presets are
  /// labels/colors only — balances are typed by the user; nothing
  /// is connected to any bank/wallet (no public consumer API).
  final String? preset;
  final int openingBalanceMinor;
  final bool includedInOverview;

  /// Last local edit (Phase 6A sync last-write-wins). Null for
  /// records created before sync existed.
  final DateTime? updatedAt;

  Account copyWith({
    String? id,
    String? name,
    AccountType? type,
    int? openingBalanceMinor,
    bool? includedInOverview,
    DateTime? updatedAt,
    String? preset,
  }) => Account(
    id: id ?? this.id,
    name: name ?? this.name,
    type: type ?? this.type,
    openingBalanceMinor: openingBalanceMinor ?? this.openingBalanceMinor,
    includedInOverview: includedInOverview ?? this.includedInOverview,
    updatedAt: updatedAt ?? this.updatedAt,
    preset: preset ?? this.preset,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'preset': preset,
    'openingBalanceMinor': openingBalanceMinor,
    'includedInOverview': includedInOverview,
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory Account.fromJson(Map<String, dynamic> json) => Account(
    id: json['id'] as String,
    name: json['name'] as String,
    type: AccountType.values.byName(json['type'] as String),
    preset: json['preset'] as String?,
    openingBalanceMinor: (json['openingBalanceMinor'] as num?)?.toInt() ?? 0,
    includedInOverview: json['includedInOverview'] as bool? ?? true,
    updatedAt: json['updatedAt'] == null
        ? null
        : DateTime.parse(json['updatedAt'] as String),
  );
}

class Transaction {
  const Transaction({
    required this.id,
    required this.name,
    required this.amountMinor,
    required this.type,
    required this.category,
    required this.accountId,
    required this.date,
    this.toAccountId,
    this.status = TxStatus.posted,
    this.note = '',
    this.tags = const [],
    this.source = 'manual',
    this.updatedAt,
  });

  final String id;

  /// Merchant / description.
  final String name;

  /// Always positive; direction comes from [type].
  final int amountMinor;
  final TxType type;
  final String category;
  final String accountId;

  /// Destination account for transfers.
  final String? toAccountId;
  final DateTime date;
  final TxStatus status;
  final String note;
  final List<String> tags;

  /// 'manual' in Phase 0. Later: 'bank_sync', 'ai_quick_add', etc.
  final String source;

  /// Last local edit (Phase 6A sync last-write-wins). Null for
  /// records created before sync existed.
  final DateTime? updatedAt;

  /// Signed effect on the owning account, in minor units.
  int get signedMinor => switch (type) {
    TxType.income => amountMinor,
    TxType.refund => amountMinor,
    TxType.expense => -amountMinor,
    TxType.transfer => -amountMinor,
  };

  Transaction copyWith({
    String? id,
    String? name,
    int? amountMinor,
    TxType? type,
    String? category,
    String? accountId,
    String? toAccountId,
    DateTime? date,
    TxStatus? status,
    String? note,
    List<String>? tags,
    DateTime? updatedAt,
  }) => Transaction(
    id: id ?? this.id,
    name: name ?? this.name,
    amountMinor: amountMinor ?? this.amountMinor,
    type: type ?? this.type,
    category: category ?? this.category,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId ?? this.toAccountId,
    date: date ?? this.date,
    status: status ?? this.status,
    note: note ?? this.note,
    tags: tags ?? this.tags,
    source: source,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amountMinor': amountMinor,
    'type': type.name,
    'category': category,
    'accountId': accountId,
    'toAccountId': toAccountId,
    'date': date.toIso8601String(),
    'status': status.name,
    'note': note,
    'tags': tags,
    'source': source,
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory Transaction.fromJson(Map<String, dynamic> json) => Transaction(
    id: json['id'] as String,
    name: json['name'] as String,
    amountMinor: (json['amountMinor'] as num).toInt(),
    type: TxType.values.byName(json['type'] as String),
    category: json['category'] as String,
    accountId: json['accountId'] as String,
    toAccountId: json['toAccountId'] as String?,
    date: DateTime.parse(json['date'] as String),
    status: TxStatus.values.byName(json['status'] as String? ?? 'posted'),
    note: json['note'] as String? ?? '',
    tags: ((json['tags'] as List?) ?? const []).cast<String>(),
    source: json['source'] as String? ?? 'manual',
    updatedAt: json['updatedAt'] == null
        ? null
        : DateTime.parse(json['updatedAt'] as String),
  );
}

class Budget {
  const Budget({
    required this.id,
    required this.amountMinor,
    this.category,
    this.rollover = false,
    this.updatedAt,
  });

  final String id;

  /// Null means the overall monthly budget.
  final String? category;
  final int amountMinor;
  final bool rollover;

  /// Last local edit (Phase 6B sync last-write-wins).
  final DateTime? updatedAt;

  String get title => category ?? 'Overall';

  Budget copyWith({
    String? id,
    int? amountMinor,
    String? category,
    bool? rollover,
    DateTime? updatedAt,
  }) => Budget(
    id: id ?? this.id,
    category: category ?? this.category,
    amountMinor: amountMinor ?? this.amountMinor,
    rollover: rollover ?? this.rollover,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category,
    'amountMinor': amountMinor,
    'rollover': rollover,
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory Budget.fromJson(Map<String, dynamic> json) => Budget(
    id: json['id'] as String,
    category: json['category'] as String?,
    amountMinor: (json['amountMinor'] as num).toInt(),
    rollover: json['rollover'] as bool? ?? false,
    updatedAt: json['updatedAt'] == null
        ? null
        : DateTime.parse(json['updatedAt'] as String),
  );
}

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetMinor,
    this.currentMinor = 0,
    this.targetDate,
    this.status = GoalStatus.active,
    this.updatedAt,
  });

  final String id;
  final String name;
  final int targetMinor;
  final int currentMinor;
  final DateTime? targetDate;
  final GoalStatus status;

  /// Last local edit (Phase 6B sync last-write-wins).
  final DateTime? updatedAt;

  int get remainingMinor => (targetMinor - currentMinor).clamp(0, targetMinor);

  double get progress =>
      targetMinor <= 0 ? 0 : (currentMinor / targetMinor).clamp(0, 1);

  SavingsGoal copyWith({
    String? id,
    String? name,
    int? targetMinor,
    int? currentMinor,
    DateTime? targetDate,
    GoalStatus? status,
    DateTime? updatedAt,
  }) => SavingsGoal(
    id: id ?? this.id,
    name: name ?? this.name,
    targetMinor: targetMinor ?? this.targetMinor,
    currentMinor: currentMinor ?? this.currentMinor,
    targetDate: targetDate ?? this.targetDate,
    status: status ?? this.status,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'targetMinor': targetMinor,
    'currentMinor': currentMinor,
    'targetDate': targetDate?.toIso8601String(),
    'status': status.name,
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory SavingsGoal.fromJson(Map<String, dynamic> json) => SavingsGoal(
    id: json['id'] as String,
    name: json['name'] as String,
    targetMinor: (json['targetMinor'] as num).toInt(),
    currentMinor: (json['currentMinor'] as num?)?.toInt() ?? 0,
    targetDate: json['targetDate'] == null
        ? null
        : DateTime.parse(json['targetDate'] as String),
    status: GoalStatus.values.byName(json['status'] as String? ?? 'active'),
    updatedAt: json['updatedAt'] == null
        ? null
        : DateTime.parse(json['updatedAt'] as String),
  );
}

class Bill {
  const Bill({
    required this.id,
    required this.name,
    required this.amountMinor,
    required this.dueDate,
    this.cadence = 'Monthly',
    this.state = BillState.confirmed,
    this.isIncome = false,
    this.updatedAt,
  });

  final String id;
  final String name;
  final int amountMinor;
  final DateTime dueDate;
  final String cadence;
  final BillState state;

  /// True for expected recurring income (used by the cash-flow estimate).
  final bool isIncome;

  /// Last local edit (Phase 6B sync last-write-wins).
  final DateTime? updatedAt;

  Bill copyWith({
    String? id,
    String? name,
    BillState? state,
    DateTime? dueDate,
    int? amountMinor,
    String? cadence,
    bool? isIncome,
    DateTime? updatedAt,
  }) => Bill(
    id: id ?? this.id,
    name: name ?? this.name,
    amountMinor: amountMinor ?? this.amountMinor,
    dueDate: dueDate ?? this.dueDate,
    cadence: cadence ?? this.cadence,
    state: state ?? this.state,
    isIncome: isIncome ?? this.isIncome,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amountMinor': amountMinor,
    'dueDate': dueDate.toIso8601String(),
    'cadence': cadence,
    'state': state.name,
    'isIncome': isIncome,
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory Bill.fromJson(Map<String, dynamic> json) => Bill(
    id: json['id'] as String,
    name: json['name'] as String,
    amountMinor: (json['amountMinor'] as num).toInt(),
    dueDate: DateTime.parse(json['dueDate'] as String),
    cadence: json['cadence'] as String? ?? 'Monthly',
    state: BillState.values.byName(json['state'] as String? ?? 'confirmed'),
    isIncome: json['isIncome'] as bool? ?? false,
    updatedAt: json['updatedAt'] == null
        ? null
        : DateTime.parse(json['updatedAt'] as String),
  );
}

class KhataPerson {
  const KhataPerson({required this.id, required this.name, this.updatedAt});

  final String id;
  final String name;
  final DateTime? updatedAt;

  KhataPerson copyWith({String? id, String? name, DateTime? updatedAt}) =>
      KhataPerson(
        id: id ?? this.id,
        name: name ?? this.name,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'updatedAt': updatedAt?.toIso8601String(),
  };

  factory KhataPerson.fromJson(Map<String, dynamic> json) => KhataPerson(
    id: json['id'] as String,
    name: json['name'] as String,
    updatedAt: json['updatedAt'] == null
        ? null
        : DateTime.parse(json['updatedAt'] as String),
  );
}

class KhataEntry {
  const KhataEntry({
    required this.id,
    required this.personId,
    required this.kind,
    required this.amountMinor,
    required this.dateTime,
    this.note = '',
    this.accountId,
    this.transactionId,
    this.updatedAt,
    this.dueAt,
  });

  final String id;
  final String personId;
  final KhataKind kind;

  /// Always positive; direction comes from [kind].
  final int amountMinor;

  /// Date AND time of the entry (Ahmed asked for both in history).
  final DateTime dateTime;
  final String note;

  /// Account the money moved through, if recorded.
  final String? accountId;

  /// Linked account transaction (category [kUdharCategory]) that
  /// moves the account balance. Null only if no account existed.
  final String? transactionId;
  final DateTime? updatedAt;

  /// Repayment due date (Phase 12): "30 Dec ko Ahmed k 1000 dene
  /// hain" — drives khata list highlight + reminder notification.
  final DateTime? dueAt;

  int get signedBalanceMinor => kind.signedBalance(amountMinor);

  KhataEntry copyWith({
    String? id,
    String? personId,
    KhataKind? kind,
    int? amountMinor,
    DateTime? dateTime,
    String? note,
    String? accountId,
    String? transactionId,
    DateTime? updatedAt,
    DateTime? dueAt,
    bool clearDueAt = false,
  }) => KhataEntry(
    id: id ?? this.id,
    personId: personId ?? this.personId,
    kind: kind ?? this.kind,
    amountMinor: amountMinor ?? this.amountMinor,
    dateTime: dateTime ?? this.dateTime,
    note: note ?? this.note,
    accountId: accountId ?? this.accountId,
    transactionId: transactionId ?? this.transactionId,
    updatedAt: updatedAt ?? this.updatedAt,
    dueAt: clearDueAt ? null : (dueAt ?? this.dueAt),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'personId': personId,
    'kind': kind.name,
    'amountMinor': amountMinor,
    'dateTime': dateTime.toIso8601String(),
    'note': note,
    'accountId': accountId,
    'transactionId': transactionId,
    'updatedAt': updatedAt?.toIso8601String(),
    'dueAt': dueAt?.toIso8601String(),
  };

  factory KhataEntry.fromJson(Map<String, dynamic> json) => KhataEntry(
    id: json['id'] as String,
    personId: json['personId'] as String,
    kind: KhataKind.values.byName(json['kind'] as String),
    amountMinor: (json['amountMinor'] as num).toInt(),
    dateTime: DateTime.parse(json['dateTime'] as String),
    note: json['note'] as String? ?? '',
    accountId: json['accountId'] as String?,
    transactionId: json['transactionId'] as String?,
    updatedAt: json['updatedAt'] == null
        ? null
        : DateTime.parse(json['updatedAt'] as String),
    dueAt: json['dueAt'] == null
        ? null
        : DateTime.parse(json['dueAt'] as String),
  );
}

class AppSettings {
  const AppSettings({
    this.currencyCode = 'PKR',
    this.startingBalanceMinor = 0,
    this.bufferMinor = 0,
    this.appearance = 'system',
    this.onboarded = false,
    this.notifyBills = true,
    this.notifyBudgets = true,
    this.notifyGoals = false,
    this.notifyKhata = true,
    this.quietHours = false,
  });

  final String currencyCode;

  /// Money held outside tracked accounts, included in the total balance.
  final int startingBalanceMinor;

  /// Safety buffer subtracted in the available-to-spend calculation.
  final int bufferMinor;

  /// 'system' | 'light' | 'dark'
  final String appearance;
  final bool onboarded;

  // Notification preferences. Delivery is not connected in Phase 0;
  // these are stored preferences only (see Profile screen note).
  final bool notifyBills;
  final bool notifyBudgets;
  final bool notifyGoals;
  final bool notifyKhata;
  final bool quietHours;

  AppSettings copyWith({
    String? currencyCode,
    int? startingBalanceMinor,
    int? bufferMinor,
    String? appearance,
    bool? onboarded,
    bool? notifyBills,
    bool? notifyBudgets,
    bool? notifyGoals,
    bool? notifyKhata,
    bool? quietHours,
  }) => AppSettings(
    currencyCode: currencyCode ?? this.currencyCode,
    startingBalanceMinor: startingBalanceMinor ?? this.startingBalanceMinor,
    bufferMinor: bufferMinor ?? this.bufferMinor,
    appearance: appearance ?? this.appearance,
    onboarded: onboarded ?? this.onboarded,
    notifyBills: notifyBills ?? this.notifyBills,
    notifyBudgets: notifyBudgets ?? this.notifyBudgets,
    notifyGoals: notifyGoals ?? this.notifyGoals,
    notifyKhata: notifyKhata ?? this.notifyKhata,
    quietHours: quietHours ?? this.quietHours,
  );

  Map<String, dynamic> toJson() => {
    'currencyCode': currencyCode,
    'startingBalanceMinor': startingBalanceMinor,
    'bufferMinor': bufferMinor,
    'appearance': appearance,
    'onboarded': onboarded,
    'notifyBills': notifyBills,
    'notifyBudgets': notifyBudgets,
    'notifyGoals': notifyGoals,
    'notifyKhata': notifyKhata,
    'quietHours': quietHours,
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
    currencyCode: json['currencyCode'] as String? ?? 'PKR',
    startingBalanceMinor: (json['startingBalanceMinor'] as num?)?.toInt() ?? 0,
    bufferMinor: (json['bufferMinor'] as num?)?.toInt() ?? 0,
    appearance: json['appearance'] as String? ?? 'system',
    onboarded: json['onboarded'] as bool? ?? false,
    notifyBills: json['notifyBills'] as bool? ?? true,
    notifyBudgets: json['notifyBudgets'] as bool? ?? true,
    notifyGoals: json['notifyGoals'] as bool? ?? false,
    notifyKhata: json['notifyKhata'] as bool? ?? true,
    quietHours: json['quietHours'] as bool? ?? false,
  );
}

/// The whole local-first app state. Persisted as one JSON document in
/// Phase 0; replaced by Supabase repositories in a later phase.
class AppData {
  const AppData({
    this.accounts = const [],
    this.transactions = const [],
    this.budgets = const [],
    this.goals = const [],
    this.bills = const [],
    this.khataPeople = const [],
    this.khataEntries = const [],
    this.settings = const AppSettings(),
  });

  final List<Account> accounts;
  final List<Transaction> transactions;
  final List<Budget> budgets;
  final List<SavingsGoal> goals;
  final List<Bill> bills;
  final List<KhataPerson> khataPeople;
  final List<KhataEntry> khataEntries;
  final AppSettings settings;

  /// First-run state: one empty manual Cash account, no financial data.
  factory AppData.initial() => AppData(
    accounts: [
      Account(id: newId(), name: 'Cash', type: AccountType.cash, preset: 'cash'),
    ],
  );

  AppData copyWith({
    List<Account>? accounts,
    List<Transaction>? transactions,
    List<Budget>? budgets,
    List<SavingsGoal>? goals,
    List<Bill>? bills,
    List<KhataPerson>? khataPeople,
    List<KhataEntry>? khataEntries,
    AppSettings? settings,
  }) => AppData(
    accounts: accounts ?? this.accounts,
    transactions: transactions ?? this.transactions,
    budgets: budgets ?? this.budgets,
    goals: goals ?? this.goals,
    bills: bills ?? this.bills,
    khataPeople: khataPeople ?? this.khataPeople,
    khataEntries: khataEntries ?? this.khataEntries,
    settings: settings ?? this.settings,
  );

  Map<String, dynamic> toJson() => {
    'accounts': accounts.map((e) => e.toJson()).toList(),
    'transactions': transactions.map((e) => e.toJson()).toList(),
    'budgets': budgets.map((e) => e.toJson()).toList(),
    'goals': goals.map((e) => e.toJson()).toList(),
    'bills': bills.map((e) => e.toJson()).toList(),
    'khataPeople': khataPeople.map((e) => e.toJson()).toList(),
    'khataEntries': khataEntries.map((e) => e.toJson()).toList(),
    'settings': settings.toJson(),
  };

  factory AppData.fromJson(Map<String, dynamic> json) => AppData(
    accounts: ((json['accounts'] as List?) ?? const [])
        .map((e) => Account.fromJson(e as Map<String, dynamic>))
        .toList(),
    transactions: ((json['transactions'] as List?) ?? const [])
        .map((e) => Transaction.fromJson(e as Map<String, dynamic>))
        .toList(),
    budgets: ((json['budgets'] as List?) ?? const [])
        .map((e) => Budget.fromJson(e as Map<String, dynamic>))
        .toList(),
    goals: ((json['goals'] as List?) ?? const [])
        .map((e) => SavingsGoal.fromJson(e as Map<String, dynamic>))
        .toList(),
    bills: ((json['bills'] as List?) ?? const [])
        .map((e) => Bill.fromJson(e as Map<String, dynamic>))
        .toList(),
    khataPeople: ((json['khataPeople'] as List?) ?? const [])
        .map((e) => KhataPerson.fromJson(e as Map<String, dynamic>))
        .toList(),
    khataEntries: ((json['khataEntries'] as List?) ?? const [])
        .map((e) => KhataEntry.fromJson(e as Map<String, dynamic>))
        .toList(),
    settings: AppSettings.fromJson(
      (json['settings'] as Map<String, dynamic>?) ?? const {},
    ),
  );
}

/// AI Plan intent (Phase 12): a savings goal, budget, or
/// bill/recurring entry parsed from chat. Never an expense —
/// "MacBook leni hai 10000 ki, savings 1000, target 31 Dec 2027"
/// is a goal, not money spent.
enum PlanIntentKind { goal, budget, bill }

class PlanIntent {
  const PlanIntent({
    required this.kind,
    required this.name,
    required this.amountMinor,
    this.currentMinor = 0,
    this.targetDate,
    this.category,
    this.cadence = 'Monthly',
    this.dueDate,
    this.confidence = 0.8,
    this.note = '',
  });

  final PlanIntentKind kind;
  final String name;

  /// Goal target / budget limit / bill amount (minor units).
  final int amountMinor;

  /// Goal: already saved.
  final int currentMinor;
  final DateTime? targetDate;

  /// Budget category (null = overall).
  final String? category;

  /// Bill cadence label: Weekly/Monthly/Quarterly/Yearly/Once.
  final String cadence;
  final DateTime? dueDate;
  final double confidence;
  final String note;
}

/// Default categories. Users correct a transaction's category from this
/// list; custom categories arrive with the backend phase.
const List<String> kCategories = [
  'Food & Dining',
  'Groceries',
  'Transport',
  'Rent & Home',
  'Bills & Utilities',
  'Shopping',
  'Health',
  'Education',
  'Entertainment',
  'Travel',
  'Salary',
  'Business',
  'Transfer',
  'Other',
];

const List<String> kCurrencies = [
  'PKR',
  'USD',
  'EUR',
  'GBP',
  'AED',
  'SAR',
  'INR',
];
