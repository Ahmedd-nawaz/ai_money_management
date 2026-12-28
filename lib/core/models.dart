/// Core domain models.
///
/// Money is always stored as integer minor units (e.g. paisa/cents) so
/// financial arithmetic is exact. Never store money as a double.
library;

import 'package:uuid/uuid.dart';

import '../app/strings.dart';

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
    KhataKind.borrowed => tr('Borrowed (udhar liye)'),
    KhataKind.lent => tr('Lent (udhar diye)'),
    KhataKind.repaidGiven => tr('Repaid (wapas kiye)'),
    KhataKind.repaidReceived => tr('Repayment received (wapas milay)'),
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

/// Committee instalments/pot (Phase 13): savings-like, excluded
/// from income/spending reports like udhar principal.
const String kCommitteeCategory = 'Committee';

extension TxTypeLabel on TxType {
  String get label => switch (this) {
    TxType.income => tr('Income'),
    TxType.expense => tr('Expense'),
    TxType.transfer => tr('Transfer'),
    TxType.refund => tr('Refund'),
  };
}

extension AccountTypeLabel on AccountType {
  String get label => switch (this) {
    AccountType.checking => tr('Checking'),
    AccountType.savings => tr('Savings'),
    AccountType.creditCard => tr('Credit card'),
    AccountType.cash => tr('Cash'),
    AccountType.wallet => tr('Mobile wallet'),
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

/// Phase 13 future khata obligation: money TO BE paid/received on
/// a future date. Not an entry yet — balance and account do not
/// move until Mark paid creates the real khata entry.
enum CommitmentDirection { pay, receive }

enum CommitmentStatus { pending, paid, cancelled }

class KhataCommitment {
  const KhataCommitment({
    required this.id,
    required this.personId,
    required this.direction,
    required this.amountMinor,
    required this.dueAt,
    this.status = CommitmentStatus.pending,
    this.note = '',
    this.paidEntryId,
    this.snoozedUntil,
    this.updatedAt,
  });
  final String id;
  final String personId;
  final CommitmentDirection direction;
  final int amountMinor;
  final DateTime dueAt;
  final CommitmentStatus status;
  final String note;
  final String? paidEntryId;

  /// Phase 14: user answered "abhi nahi" to the due-date confirm;
  /// do not ask again (or nag) until this date.
  final DateTime? snoozedUntil;
  final DateTime? updatedAt;
  bool get isPending => status == CommitmentStatus.pending;

  /// Due (today or overdue) and not snoozed: time to confirm
  /// "de diye ya nahi?" (Ahmed, Phase 14).
  bool needsDueConfirmation(DateTime now) {
    if (!isPending) return false;
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(dueAt.year, dueAt.month, dueAt.day);
    if (due.isAfter(today)) return false;
    final snooze = snoozedUntil;
    if (snooze != null &&
        DateTime(snooze.year, snooze.month, snooze.day).isAfter(today)) {
      return false;
    }
    return true;
  }

  KhataCommitment copyWith({
    String? id,
    String? personId,
    CommitmentDirection? direction,
    int? amountMinor,
    DateTime? dueAt,
    CommitmentStatus? status,
    String? note,
    String? paidEntryId,
    DateTime? snoozedUntil,
    bool clearSnooze = false,
    DateTime? updatedAt,
  }) => KhataCommitment(
    id: id ?? this.id,
    personId: personId ?? this.personId,
    direction: direction ?? this.direction,
    amountMinor: amountMinor ?? this.amountMinor,
    dueAt: dueAt ?? this.dueAt,
    status: status ?? this.status,
    note: note ?? this.note,
    paidEntryId: paidEntryId ?? this.paidEntryId,
    snoozedUntil: clearSnooze ? null : (snoozedUntil ?? this.snoozedUntil),
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'personId': personId,
    'direction': direction.name,
    'amountMinor': amountMinor,
    'dueAt': dueAt.toIso8601String(),
    'status': status.name,
    'note': note,
    'paidEntryId': paidEntryId,
    'snoozedUntil': snoozedUntil?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };
  factory KhataCommitment.fromJson(Map<String, dynamic> j) => KhataCommitment(
    id: j['id'] as String,
    personId: j['personId'] as String,
    direction: CommitmentDirection.values.byName(
      j['direction'] as String? ?? 'pay',
    ),
    amountMinor: (j['amountMinor'] as num).toInt(),
    dueAt: DateTime.parse(j['dueAt'] as String),
    status: CommitmentStatus.values.byName(j['status'] as String? ?? 'pending'),
    note: j['note'] as String? ?? '',
    paidEntryId: j['paidEntryId'] as String?,
    snoozedUntil: j['snoozedUntil'] == null
        ? null
        : DateTime.parse(j['snoozedUntil'] as String),
    updatedAt: j['updatedAt'] == null
        ? null
        : DateTime.parse(j['updatedAt'] as String),
  );
}

/// Committee / BC (Phase 13): rotating savings. Duration in
/// months equals members; pot = members x instalment.
class Committee {
  const Committee({
    required this.id,
    required this.name,
    required this.members,
    required this.installmentMinor,
    required this.startDate,
    this.paymentDay = 1,
    this.myTurn = 1,
    this.organizer = '',
    this.updatedAt,
  });
  final String id;
  final String name;
  final int members;
  final int installmentMinor;
  final DateTime startDate;
  final int paymentDay;
  final int myTurn;
  final String organizer;
  final DateTime? updatedAt;
  int get durationMonths => members;
  int get potMinor => members * installmentMinor;
  DateTime dueDateForMonth(int monthIndex) {
    // 1-based
    final base = DateTime(startDate.year, startDate.month + monthIndex - 1);
    final last = DateTime(base.year, base.month + 1, 0).day;
    return DateTime(base.year, base.month, paymentDay.clamp(1, last));
  }

  DateTime get turnDate => dueDateForMonth(myTurn.clamp(1, members));
  DateTime get endDate => dueDateForMonth(members);
  Committee copyWith({
    String? id,
    String? name,
    int? members,
    int? installmentMinor,
    DateTime? startDate,
    int? paymentDay,
    int? myTurn,
    String? organizer,
    DateTime? updatedAt,
  }) => Committee(
    id: id ?? this.id,
    name: name ?? this.name,
    members: members ?? this.members,
    installmentMinor: installmentMinor ?? this.installmentMinor,
    startDate: startDate ?? this.startDate,
    paymentDay: paymentDay ?? this.paymentDay,
    myTurn: myTurn ?? this.myTurn,
    organizer: organizer ?? this.organizer,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'members': members,
    'installmentMinor': installmentMinor,
    'startDate': startDate.toIso8601String(),
    'paymentDay': paymentDay,
    'myTurn': myTurn,
    'organizer': organizer,
    'updatedAt': updatedAt?.toIso8601String(),
  };
  factory Committee.fromJson(Map<String, dynamic> j) => Committee(
    id: j['id'] as String,
    name: j['name'] as String,
    members: (j['members'] as num).toInt(),
    installmentMinor: (j['installmentMinor'] as num).toInt(),
    startDate: DateTime.parse(j['startDate'] as String),
    paymentDay: (j['paymentDay'] as num?)?.toInt() ?? 1,
    myTurn: (j['myTurn'] as num?)?.toInt() ?? 1,
    organizer: j['organizer'] as String? ?? '',
    updatedAt: j['updatedAt'] == null
        ? null
        : DateTime.parse(j['updatedAt'] as String),
  );
}

enum CommitteePaymentKind { instalment, pot }

class CommitteePayment {
  const CommitteePayment({
    required this.id,
    required this.committeeId,
    required this.monthIndex,
    required this.kind,
    required this.amountMinor,
    required this.paidAt,
    this.accountId,
    this.transactionId,
    this.note = '',
    this.updatedAt,
  });
  final String id;
  final String committeeId;
  final int monthIndex;
  final CommitteePaymentKind kind;
  final int amountMinor;
  final DateTime paidAt;
  final String? accountId;
  final String? transactionId;
  final String note;
  final DateTime? updatedAt;
  CommitteePayment copyWith({
    String? id,
    String? committeeId,
    int? monthIndex,
    CommitteePaymentKind? kind,
    int? amountMinor,
    DateTime? paidAt,
    String? accountId,
    String? transactionId,
    String? note,
    DateTime? updatedAt,
  }) => CommitteePayment(
    id: id ?? this.id,
    committeeId: committeeId ?? this.committeeId,
    monthIndex: monthIndex ?? this.monthIndex,
    kind: kind ?? this.kind,
    amountMinor: amountMinor ?? this.amountMinor,
    paidAt: paidAt ?? this.paidAt,
    accountId: accountId ?? this.accountId,
    transactionId: transactionId ?? this.transactionId,
    note: note ?? this.note,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'committeeId': committeeId,
    'monthIndex': monthIndex,
    'kind': kind.name,
    'amountMinor': amountMinor,
    'paidAt': paidAt.toIso8601String(),
    'accountId': accountId,
    'transactionId': transactionId,
    'note': note,
    'updatedAt': updatedAt?.toIso8601String(),
  };
  factory CommitteePayment.fromJson(Map<String, dynamic> j) => CommitteePayment(
    id: j['id'] as String,
    committeeId: j['committeeId'] as String,
    monthIndex: (j['monthIndex'] as num).toInt(),
    kind: CommitteePaymentKind.values.byName(
      j['kind'] as String? ?? 'instalment',
    ),
    amountMinor: (j['amountMinor'] as num).toInt(),
    paidAt: DateTime.parse(j['paidAt'] as String),
    accountId: j['accountId'] as String?,
    transactionId: j['transactionId'] as String?,
    note: j['note'] as String? ?? '',
    updatedAt: j['updatedAt'] == null
        ? null
        : DateTime.parse(j['updatedAt'] as String),
  );
}

/// Saved zakat calculation (Phase 13). Amounts minor units;
/// weights grams, rates minor-per-gram. Manual rates only.
class ZakatRecord {
  const ZakatRecord({
    required this.id,
    required this.createdAt,
    this.cashMinor = 0,
    this.bankMinor = 0,
    this.goldGrams = 0,
    this.goldRateMinorPerGram = 0,
    this.silverGrams = 0,
    this.silverRateMinorPerGram = 0,
    this.inventoryMinor = 0,
    this.receivablesMinor = 0,
    this.investmentsMinor = 0,
    this.debtsMinor = 0,
    this.basis = 'silver',
    this.netMinor = 0,
    this.nisabMinor = 0,
    this.zakatMinor = 0,
    this.anniversary,
    this.updatedAt,
  });
  final String id;
  final DateTime createdAt;
  final int cashMinor;
  final int bankMinor;
  final double goldGrams;
  final int goldRateMinorPerGram;
  final double silverGrams;
  final int silverRateMinorPerGram;
  final int inventoryMinor;
  final int receivablesMinor;
  final int investmentsMinor;
  final int debtsMinor;
  final String basis;
  final int netMinor;
  final int nisabMinor;
  final int zakatMinor;
  final DateTime? anniversary;
  final DateTime? updatedAt;
  ZakatRecord copyWith({
    String? id,
    DateTime? createdAt,
    int? cashMinor,
    int? bankMinor,
    double? goldGrams,
    int? goldRateMinorPerGram,
    double? silverGrams,
    int? silverRateMinorPerGram,
    int? inventoryMinor,
    int? receivablesMinor,
    int? investmentsMinor,
    int? debtsMinor,
    String? basis,
    int? netMinor,
    int? nisabMinor,
    int? zakatMinor,
    DateTime? anniversary,
    DateTime? updatedAt,
  }) => ZakatRecord(
    id: id ?? this.id,
    createdAt: createdAt ?? this.createdAt,
    cashMinor: cashMinor ?? this.cashMinor,
    bankMinor: bankMinor ?? this.bankMinor,
    goldGrams: goldGrams ?? this.goldGrams,
    goldRateMinorPerGram: goldRateMinorPerGram ?? this.goldRateMinorPerGram,
    silverGrams: silverGrams ?? this.silverGrams,
    silverRateMinorPerGram:
        silverRateMinorPerGram ?? this.silverRateMinorPerGram,
    inventoryMinor: inventoryMinor ?? this.inventoryMinor,
    receivablesMinor: receivablesMinor ?? this.receivablesMinor,
    investmentsMinor: investmentsMinor ?? this.investmentsMinor,
    debtsMinor: debtsMinor ?? this.debtsMinor,
    basis: basis ?? this.basis,
    netMinor: netMinor ?? this.netMinor,
    nisabMinor: nisabMinor ?? this.nisabMinor,
    zakatMinor: zakatMinor ?? this.zakatMinor,
    anniversary: anniversary ?? this.anniversary,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'cashMinor': cashMinor,
    'bankMinor': bankMinor,
    'goldGrams': goldGrams,
    'goldRateMinorPerGram': goldRateMinorPerGram,
    'silverGrams': silverGrams,
    'silverRateMinorPerGram': silverRateMinorPerGram,
    'inventoryMinor': inventoryMinor,
    'receivablesMinor': receivablesMinor,
    'investmentsMinor': investmentsMinor,
    'debtsMinor': debtsMinor,
    'basis': basis,
    'netMinor': netMinor,
    'nisabMinor': nisabMinor,
    'zakatMinor': zakatMinor,
    'anniversary': anniversary?.toIso8601String(),
    'updatedAt': updatedAt?.toIso8601String(),
  };
  factory ZakatRecord.fromJson(Map<String, dynamic> j) => ZakatRecord(
    id: j['id'] as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    cashMinor: (j['cashMinor'] as num?)?.toInt() ?? 0,
    bankMinor: (j['bankMinor'] as num?)?.toInt() ?? 0,
    goldGrams: (j['goldGrams'] as num?)?.toDouble() ?? 0,
    goldRateMinorPerGram: (j['goldRateMinorPerGram'] as num?)?.toInt() ?? 0,
    silverGrams: (j['silverGrams'] as num?)?.toDouble() ?? 0,
    silverRateMinorPerGram: (j['silverRateMinorPerGram'] as num?)?.toInt() ?? 0,
    inventoryMinor: (j['inventoryMinor'] as num?)?.toInt() ?? 0,
    receivablesMinor: (j['receivablesMinor'] as num?)?.toInt() ?? 0,
    investmentsMinor: (j['investmentsMinor'] as num?)?.toInt() ?? 0,
    debtsMinor: (j['debtsMinor'] as num?)?.toInt() ?? 0,
    basis: j['basis'] as String? ?? 'silver',
    netMinor: (j['netMinor'] as num?)?.toInt() ?? 0,
    nisabMinor: (j['nisabMinor'] as num?)?.toInt() ?? 0,
    zakatMinor: (j['zakatMinor'] as num?)?.toInt() ?? 0,
    anniversary: j['anniversary'] == null
        ? null
        : DateTime.parse(j['anniversary'] as String),
    updatedAt: j['updatedAt'] == null
        ? null
        : DateTime.parse(j['updatedAt'] as String),
  );
}

/// 30-day trash item (Phase 13, local): payload is the deleted
/// record JSON (plus linked records where needed).
class TrashItem {
  const TrashItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.payload,
    required this.deletedAt,
  });
  final String id;
  final String kind;
  final String title;
  final Map<String, dynamic> payload;
  final DateTime deletedAt;
  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind,
    'title': title,
    'payload': payload,
    'deletedAt': deletedAt.toIso8601String(),
  };
  factory TrashItem.fromJson(Map<String, dynamic> j) => TrashItem(
    id: j['id'] as String,
    kind: j['kind'] as String,
    title: j['title'] as String? ?? '',
    payload: (j['payload'] as Map).cast<String, dynamic>(),
    deletedAt: DateTime.parse(j['deletedAt'] as String),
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
    this.notifyCommittee = true,
    this.quietHours = false,
    this.language = 'en',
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
  final bool notifyCommittee;
  final bool quietHours;

  /// Phase 14 UI language: 'en' | 'roman' (Roman Urdu, LTR) |
  /// 'ur' (Urdu script, RTL). AI chat language is independent.
  final String language;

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
    bool? notifyCommittee,
    bool? quietHours,
    String? language,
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
    notifyCommittee: notifyCommittee ?? this.notifyCommittee,
    quietHours: quietHours ?? this.quietHours,
    language: language ?? this.language,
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
    'notifyCommittee': notifyCommittee,
    'quietHours': quietHours,
    'language': language,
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
    notifyCommittee: json['notifyCommittee'] as bool? ?? true,
    quietHours: json['quietHours'] as bool? ?? false,
    language: switch (json['language'] as String?) {
      'roman' => 'roman',
      'ur' => 'ur',
      _ => 'en',
    },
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
    this.khataCommitments = const [],
    this.committees = const [],
    this.committeePayments = const [],
    this.zakatRecords = const [],
    this.trash = const [],
    this.settings = const AppSettings(),
  });

  final List<Account> accounts;
  final List<Transaction> transactions;
  final List<Budget> budgets;
  final List<SavingsGoal> goals;
  final List<Bill> bills;
  final List<KhataPerson> khataPeople;
  final List<KhataEntry> khataEntries;
  final List<KhataCommitment> khataCommitments;
  final List<Committee> committees;
  final List<CommitteePayment> committeePayments;
  final List<ZakatRecord> zakatRecords;
  final List<TrashItem> trash;
  final AppSettings settings;

  /// First-run state: one empty manual Cash account, no financial data.
  factory AppData.initial() => AppData(
    accounts: [
      Account(
        id: newId(),
        name: 'Cash',
        type: AccountType.cash,
        preset: 'cash',
      ),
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
    List<KhataCommitment>? khataCommitments,
    List<Committee>? committees,
    List<CommitteePayment>? committeePayments,
    List<ZakatRecord>? zakatRecords,
    List<TrashItem>? trash,
    AppSettings? settings,
  }) => AppData(
    accounts: accounts ?? this.accounts,
    transactions: transactions ?? this.transactions,
    budgets: budgets ?? this.budgets,
    goals: goals ?? this.goals,
    bills: bills ?? this.bills,
    khataPeople: khataPeople ?? this.khataPeople,
    khataEntries: khataEntries ?? this.khataEntries,
    khataCommitments: khataCommitments ?? this.khataCommitments,
    committees: committees ?? this.committees,
    committeePayments: committeePayments ?? this.committeePayments,
    zakatRecords: zakatRecords ?? this.zakatRecords,
    trash: trash ?? this.trash,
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
    'khataCommitments': khataCommitments.map((e) => e.toJson()).toList(),
    'committees': committees.map((e) => e.toJson()).toList(),
    'committeePayments': committeePayments.map((e) => e.toJson()).toList(),
    'zakatRecords': zakatRecords.map((e) => e.toJson()).toList(),
    'trash': trash.map((e) => e.toJson()).toList(),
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
    khataCommitments: ((json['khataCommitments'] as List?) ?? const [])
        .map((e) => KhataCommitment.fromJson(e as Map<String, dynamic>))
        .toList(),
    committees: ((json['committees'] as List?) ?? const [])
        .map((e) => Committee.fromJson(e as Map<String, dynamic>))
        .toList(),
    committeePayments: ((json['committeePayments'] as List?) ?? const [])
        .map((e) => CommitteePayment.fromJson(e as Map<String, dynamic>))
        .toList(),
    zakatRecords: ((json['zakatRecords'] as List?) ?? const [])
        .map((e) => ZakatRecord.fromJson(e as Map<String, dynamic>))
        .toList(),
    trash: ((json['trash'] as List?) ?? const [])
        .map((e) => TrashItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    settings: AppSettings.fromJson(
      (json['settings'] as Map<String, dynamic>?) ?? const {},
    ),
  );
}

/// Phase 15 cash-only merge result: normalized data plus what
/// changed, so the controller can queue sync tombstones/dirty ids.
class CashMergeResult {
  const CashMergeResult({
    required this.data,
    this.mergedAccounts = const [],
    this.changedTransactionIds = const {},
    this.changedKhataEntryIds = const {},
    this.changedRecordKeys = const {},
    this.cashChanged = false,
  });

  final AppData data;

  /// Non-cash accounts folded into Cash (tombstone these in sync).
  final List<Account> mergedAccounts;
  final Set<String> changedTransactionIds;
  final Set<String> changedKhataEntryIds;

  /// 'committeePayment:ID' keys for the Phase 13 record sync.
  final Set<String> changedRecordKeys;
  final bool cashChanged;

  bool get changed =>
      mergedAccounts.isNotEmpty ||
      changedTransactionIds.isNotEmpty ||
      changedKhataEntryIds.isNotEmpty ||
      changedRecordKeys.isNotEmpty ||
      cashChanged;
}

bool isCashAccountRecord(Account a) =>
    a.preset == 'cash' || (a.type == AccountType.cash && a.name == 'Cash');

/// Phase 15 (Ahmed): sirf cash hisaab — banks/Easypaisa/JazzCash
/// accounts removed, only what the user enters counts. Existing
/// non-cash accounts are MERGED into the single Cash account, never
/// dropped: total balance is preserved exactly (including accounts
/// previously excluded from the overview, via an opening-balance
/// adjustment), every transaction keeps its history with the
/// original account name noted, and khata/committee references are
/// remapped. Idempotent: already-cash-only data returns unchanged.
CashMergeResult mergeAccountsIntoCash(AppData data, {DateTime? now}) {
  final stamp = now ?? DateTime.now();
  if (data.accounts.isEmpty) {
    final cash = Account(
      id: newId(),
      name: 'Cash',
      type: AccountType.cash,
      preset: 'cash',
      openingBalanceMinor: data.settings.startingBalanceMinor,
      updatedAt: stamp,
    );
    return CashMergeResult(
      data: data.copyWith(
        accounts: [cash],
        settings: data.settings.copyWith(startingBalanceMinor: 0),
      ),
      cashChanged: true,
    );
  }
  final cashIndex = data.accounts.indexWhere(isCashAccountRecord);
  final base = cashIndex >= 0 ? data.accounts[cashIndex] : data.accounts.first;
  final merged = [
    for (final a in data.accounts)
      if (a.id != base.id) a,
  ];
  final alreadyCashOnly =
      merged.isEmpty &&
      base.name == 'Cash' &&
      base.type == AccountType.cash &&
      base.preset == 'cash' &&
      base.includedInOverview &&
      data.settings.startingBalanceMinor == 0 &&
      data.transactions.every(
        (t) =>
            t.accountId == base.id && t.toAccountId != base.id ||
            t.type == TxType.transfer && t.accountId == base.id,
      );
  if (alreadyCashOnly) return CashMergeResult(data: data);

  // Preserve the exact pre-merge total balance (included accounts
  // + starting balance). After reassignment every posted
  // transaction moves Cash, so opening is set to make the new
  // Cash balance equal the old total minus starting balance.
  var oldTotal = data.settings.startingBalanceMinor;
  for (final account in data.accounts.where((a) => a.includedInOverview)) {
    var balance = account.openingBalanceMinor;
    for (final t in data.transactions) {
      if (t.status != TxStatus.posted) continue;
      if (t.accountId == account.id) balance += t.signedMinor;
      if (t.type == TxType.transfer && t.toAccountId == account.id) {
        balance += t.amountMinor;
      }
    }
    oldTotal += balance;
  }
  var txEffect = 0;
  for (final t in data.transactions) {
    if (t.status != TxStatus.posted) continue;
    txEffect += t.signedMinor;
    if (t.type == TxType.transfer) txEffect += t.amountMinor; // to Cash
  }
  // Phase 16: starting balance setting removed; fold it into
  // Cash opening so total is unchanged, then zero the setting.
  final opening = oldTotal - txEffect;

  final nameById = {for (final a in data.accounts) a.id: a.name};
  final changedTx = <String>{};
  final transactions = [
    for (final t in data.transactions)
      if (t.accountId == base.id &&
          (t.toAccountId == null || t.toAccountId == base.id))
        t
      else
        () {
          changedTx.add(t.id);
          final origin = nameById[t.accountId];
          final note = origin == null || origin == 'Cash'
              ? t.note
              : (t.note.isEmpty ? 'via $origin' : '${t.note} · via $origin');
          return t.copyWith(
            accountId: base.id,
            toAccountId: t.type == TxType.transfer ? base.id : t.toAccountId,
            note: note,
            tags: [
              ...t.tags,
              if (origin != null && origin != 'Cash')
                'merged-account:${origin.toLowerCase()}',
            ],
            updatedAt: stamp,
          );
        }(),
  ];
  final changedKhata = <String>{};
  final khataEntries = [
    for (final e in data.khataEntries)
      if (e.accountId == null || e.accountId == base.id)
        e
      else
        () {
          changedKhata.add(e.id);
          return e.copyWith(accountId: base.id, updatedAt: stamp);
        }(),
  ];
  final changedRecords = <String>{};
  final committeePayments = [
    for (final pay in data.committeePayments)
      if (pay.accountId == null || pay.accountId == base.id)
        pay
      else
        () {
          changedRecords.add('committeePayment:${pay.id}');
          return pay.copyWith(accountId: base.id, updatedAt: stamp);
        }(),
  ];

  final cash = Account(
    id: base.id,
    name: 'Cash',
    type: AccountType.cash,
    preset: 'cash',
    openingBalanceMinor: opening,
    includedInOverview: true,
    updatedAt: stamp,
  );
  return CashMergeResult(
    data: data.copyWith(
      settings: data.settings.copyWith(startingBalanceMinor: 0),
      accounts: [cash],
      transactions: transactions,
      khataEntries: khataEntries,
      committeePayments: committeePayments,
    ),
    mergedAccounts: merged,
    changedTransactionIds: changedTx,
    changedKhataEntryIds: changedKhata,
    changedRecordKeys: changedRecords,
    cashChanged: true,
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
