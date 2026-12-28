import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/sync/sync_engine.dart';
import 'models.dart';

/// Local persistence. The whole [AppData] document is stored as JSON
/// in shared_preferences, one document per owner (Phase 6A): the
/// guest document keeps the original Phase 0 key, and each signed-in
/// user gets their own cache key, so sign-out/account switching can
/// never show another user's data. The signed-in cache is what sync
/// pushes/pulls; the UI always reads the current owner's cache.
abstract final class LocalStore {
  static const String guestKey = 'app_data_v1';

  static String keyFor(String? ownerId) =>
      ownerId == null ? guestKey : 'app_data_user_$ownerId';

  static bool hasData(SharedPreferences prefs, String? ownerId) =>
      prefs.containsKey(keyFor(ownerId));

  static Future<AppData> load(
    SharedPreferences prefs, {
    String? ownerId,
  }) async {
    final raw = prefs.getString(keyFor(ownerId));
    if (raw == null) return AppData.initial();
    try {
      return AppData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Corrupt local data must never crash the app; start clean.
      return AppData.initial();
    }
  }

  static Future<void> save(
    SharedPreferences prefs,
    AppData data, {
    String? ownerId,
  }) => prefs.setString(keyFor(ownerId), jsonEncode(data.toJson()));

  /// Removes one owner's cache document (account deletion).
  static Future<void> removeOwner(SharedPreferences prefs, String ownerId) =>
      prefs.remove(keyFor(ownerId));
}

/// Overridden in main() with the loaded data and preferences instance.
/// Tests override these with in-memory values.
final initialDataProvider = Provider<AppData>((ref) => AppData.initial());
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

final appDataProvider = NotifierProvider<AppDataController, AppData>(
  AppDataController.new,
);

class AppDataController extends Notifier<AppData> {
  Timer? _saveTimer;
  AppData? _pendingSave;
  SharedPreferences? _prefs;

  /// Null = guest. Set by the sync coordinator on sign-in/out.
  String? _ownerId;
  String? get ownerId => _ownerId;

  /// Set by the sync coordinator; called after core mutations so
  /// dirty records/tombstones can be recorded for the next sync.
  /// Null in guest-only builds and tests: behavior is unchanged.
  void Function(CoreChange change)? onCoreChange;

  void _emit(CoreChange change) => onCoreChange?.call(change);

  /// 30-day trash (Phase 13): deleted records stay restorable
  /// locally for 30 days. Sync tombstones still propagate; a
  /// restore re-adds the same id, clearing the tombstone.
  List<TrashItem> _trashWith(TrashItem item) {
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    return [
      item,
      ...state.trash.where(
        (e) => e.id != item.id && e.deletedAt.isAfter(cutoff),
      ),
    ];
  }

  TrashItem _trashItem(
    String kind,
    String title,
    Map<String, dynamic> payload,
  ) => TrashItem(
    id: newId(),
    kind: kind,
    title: title,
    payload: payload,
    deletedAt: DateTime.now(),
  );

  /// Switches the visible cache to [ownerId]'s document (null =
  /// guest), flushing any pending save for the previous owner first.
  void switchOwner(String? ownerId, AppData data) {
    _flushSave();
    _ownerId = ownerId;
    // Phase 15 cash-only merge on every owner switch (guest claim,
    // sign-in cache, sign-out guest doc).
    final merge = mergeAccountsIntoCash(data);
    state = merge.data;
    _pendingSave = merge.data;
    _flushSave();
    _emitCashMerge(merge);
  }

  /// Queues a cash merge for sync: merged bank/wallet accounts are
  /// tombstoned, reassigned records + Cash are dirty. Guest merges
  /// emit too but the coordinator ignores guest changes.
  void _emitCashMerge(CashMergeResult merge) {
    if (!merge.changed) return;
    _emit(
      CoreChange(
        accountIds: merge.cashChanged
            ? {merge.data.accounts.first.id}
            : const {},
        deletedAccounts: merge.mergedAccounts,
        transactionIds: merge.changedTransactionIds,
        khataEntryIds: merge.changedKhataEntryIds,
        recordIds: merge.changedRecordKeys,
      ),
    );
  }

  /// Account deletion (Phase 10), called ONLY after the server
  /// confirms the account is gone: removes this user's local
  /// cache, sync queue and AI chat history, then switches the
  /// visible data back to the guest document. Guest data is not
  /// touched.
  Future<void> clearOwnerCacheAfterAccountDeletion(String ownerId) async {
    _saveTimer?.cancel();
    _saveTimer = null;
    _pendingSave = null;
    final prefs = _prefs;
    var guest = AppData.initial();
    if (prefs != null) {
      await LocalStore.removeOwner(prefs, ownerId);
      await prefs.remove('sync_meta_$ownerId');
      await prefs.remove('ai_chat_$ownerId');
      guest = await LocalStore.load(prefs);
    }
    _ownerId = null;
    state = guest;
  }

  /// Applies a sync outcome to the current owner's cache without
  /// re-marking records dirty.
  void replaceFromSync(AppData data) {
    // A pull from an older app version may reintroduce bank/wallet
    // accounts; merge again and queue tombstones so the next sync
    // archives them in the cloud. No merge = no emit = no loop.
    final merge = mergeAccountsIntoCash(data);
    state = merge.data;
    _pendingSave = merge.data;
    _flushSave();
    _emitCashMerge(merge);
  }

  @override
  AppData build() {
    _prefs = ref.read(sharedPreferencesProvider);
    // Flush any debounced save if the provider is torn down.
    ref.onDispose(_flushSave);
    return mergeAccountsIntoCash(ref.read(initialDataProvider)).data;
  }

  void _update(AppData next) {
    state = next;
    // Debounced persistence: encoding the whole document to JSON and
    // writing it on every change (switch toggles, category fixes,
    // quick-add + undo) is wasted work. Rapid changes coalesce into
    // one write 300ms after the last change; the in-memory state is
    // always the truth while the app runs.
    _pendingSave = next;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), _flushSave);
  }

  void _flushSave() {
    _saveTimer?.cancel();
    _saveTimer = null;
    final pending = _pendingSave;
    _pendingSave = null;
    final prefs = _prefs;
    if (pending != null && prefs != null) {
      // Fire-and-forget local save; the in-memory state is the truth.
      LocalStore.save(prefs, pending, ownerId: _ownerId);
    }
  }

  // ---- Settings -------------------------------------------------------
  void updateSettings(AppSettings settings) {
    _update(state.copyWith(settings: settings));
    _emit(const CoreChange(preferencesChanged: true));
  }

  void completeOnboarding() =>
      updateSettings(state.settings.copyWith(onboarded: true));

  // ---- Transactions ---------------------------------------------------
  void addTransaction(Transaction transaction) {
    // Cash-only: every entry lands in Cash whatever account an old
    // form/trash payload/AI parse named (name kept in the note by
    // callers that know it, e.g. "easypaisa se bheje").
    final cashId = state.accounts.isEmpty
        ? transaction.accountId
        : state.accounts.first.id;
    final stamped = transaction.copyWith(
      accountId: cashId,
      toAccountId: transaction.type == TxType.transfer
          ? cashId
          : transaction.toAccountId,
      updatedAt: DateTime.now(),
    );
    _update(state.copyWith(transactions: [stamped, ...state.transactions]));
    _emit(CoreChange(transactionIds: {stamped.id}));
  }

  void updateTransaction(Transaction transaction) {
    final stamped = transaction.copyWith(updatedAt: DateTime.now());
    // Editing a khata-linked transaction keeps the khata entry in
    // step (amount/account/date), so the two never disagree.
    final linked = state.khataEntries
        .where((e) => e.transactionId == stamped.id)
        .toList();
    _update(
      state.copyWith(
        transactions: [
          for (final t in state.transactions)
            if (t.id == stamped.id) stamped else t,
        ],
        khataEntries: linked.isEmpty
            ? state.khataEntries
            : [
                for (final e in state.khataEntries)
                  if (e.transactionId == stamped.id)
                    e.copyWith(
                      amountMinor: stamped.amountMinor,
                      accountId: stamped.accountId,
                      dateTime: DateTime(
                        stamped.date.year,
                        stamped.date.month,
                        stamped.date.day,
                        e.dateTime.hour,
                        e.dateTime.minute,
                      ),
                      updatedAt: DateTime.now(),
                    )
                  else
                    e,
              ],
      ),
    );
    _emit(
      CoreChange(
        transactionIds: {stamped.id},
        khataEntryIds: linked.map((e) => e.id).toSet(),
      ),
    );
  }

  void deleteTransaction(String id) {
    final deleted = state.transactions.where((t) => t.id == id).toList();
    // Deleting a khata-linked transaction also removes its khata
    // entry (no orphan hisaab). Undo in the UI restores both via
    // restoreKhataEntry/deleteKhataEntry pairs where offered.
    final linkedEntries = state.khataEntries
        .where((e) => e.transactionId == id)
        .toList();
    _update(
      state.copyWith(
        transactions: state.transactions.where((t) => t.id != id).toList(),
        khataEntries: state.khataEntries
            .where((e) => e.transactionId != id)
            .toList(),
        trash: deleted.isEmpty
            ? state.trash
            : _trashWith(
                linkedEntries.isEmpty
                    ? _trashItem('transaction', deleted.first.name, {
                        'transaction': deleted.first.toJson(),
                      })
                    : _trashItem('khataEntry', deleted.first.name, {
                        'entry': linkedEntries.first.toJson(),
                        'transaction': deleted.first.toJson(),
                      }),
              ),
      ),
    );
    // Tombstone so the delete propagates on sync; Undo re-adds the
    // same id, which clears the tombstone again.
    _emit(
      CoreChange(
        deletedTransactions: deleted,
        deletedKhataEntries: linkedEntries,
      ),
    );
  }

  // ---- Accounts -------------------------------------------------------
  /// Phase 15 cash-only: no new bank/wallet accounts can be
  /// created. Kept as a guard so old call sites cannot resurrect
  /// presets; the single Cash account is edited via updateAccount.
  void addAccount(Account account) {
    if (!isCashAccountRecord(account)) return;
    if (state.accounts.isNotEmpty) return;
    final stamped = account.copyWith(updatedAt: DateTime.now());
    _update(state.copyWith(accounts: [stamped]));
    _emit(CoreChange(accountIds: {stamped.id}));
  }

  void updateAccount(Account account) {
    // Cash is always ON (Ahmed, Phase 12): it can be renamed/
    // rebalanced but never excluded from the overview.
    final guarded = _isCashAccount(account)
        ? account.copyWith(includedInOverview: true)
        : account;
    final stamped = guarded.copyWith(updatedAt: DateTime.now());
    _update(
      state.copyWith(
        accounts: [
          for (final a in state.accounts)
            if (a.id == stamped.id) stamped else a,
        ],
      ),
    );
    _emit(CoreChange(accountIds: {stamped.id}));
  }

  static bool _isCashAccount(Account a) => isCashAccountRecord(a);

  void deleteAccount(String id) {
    // Cash can never be deleted/archived (always ON).
    if (state.accounts.any((a) => a.id == id && _isCashAccount(a))) return;
    final deleted = state.accounts.where((a) => a.id == id).toList();
    _update(
      state.copyWith(
        accounts: state.accounts.where((a) => a.id != id).toList(),
      ),
    );
    _emit(CoreChange(deletedAccounts: deleted));
  }

  // ---- Budgets --------------------------------------------------------
  void upsertBudget(Budget budget) {
    final stamped = budget.copyWith(updatedAt: DateTime.now());
    final exists = state.budgets.any((b) => b.id == stamped.id);
    _update(
      state.copyWith(
        budgets: exists
            ? [
                for (final b in state.budgets)
                  if (b.id == stamped.id) stamped else b,
              ]
            : [...state.budgets, stamped],
      ),
    );
    _emit(CoreChange(budgetIds: {stamped.id}));
  }

  void deleteBudget(String id) {
    final deleted = state.budgets.where((b) => b.id == id).toList();
    _update(
      state.copyWith(
        budgets: state.budgets.where((b) => b.id != id).toList(),
        trash: deleted.isEmpty
            ? state.trash
            : _trashWith(
                _trashItem(
                  'budget',
                  deleted.first.category ?? 'Overall budget',
                  {'record': deleted.first.toJson()},
                ),
              ),
      ),
    );
    _emit(CoreChange(deletedBudgets: deleted));
  }

  // ---- Goals ----------------------------------------------------------
  void upsertGoal(SavingsGoal goal) {
    final stamped = goal.copyWith(updatedAt: DateTime.now());
    final exists = state.goals.any((g) => g.id == stamped.id);
    _update(
      state.copyWith(
        goals: exists
            ? [
                for (final g in state.goals)
                  if (g.id == stamped.id) stamped else g,
              ]
            : [...state.goals, stamped],
      ),
    );
    _emit(CoreChange(goalIds: {stamped.id}));
  }

  void deleteGoal(String id) {
    final deleted = state.goals.where((g) => g.id == id).toList();
    _update(
      state.copyWith(
        goals: state.goals.where((g) => g.id != id).toList(),
        trash: deleted.isEmpty
            ? state.trash
            : _trashWith(
                _trashItem('goal', deleted.first.name, {
                  'record': deleted.first.toJson(),
                }),
              ),
      ),
    );
    _emit(CoreChange(deletedGoals: deleted));
  }

  // ---- Bills ----------------------------------------------------------
  void upsertBill(Bill bill) {
    final stamped = bill.copyWith(updatedAt: DateTime.now());
    final exists = state.bills.any((b) => b.id == stamped.id);
    _update(
      state.copyWith(
        bills: exists
            ? [
                for (final b in state.bills)
                  if (b.id == stamped.id) stamped else b,
              ]
            : [...state.bills, stamped],
      ),
    );
    _emit(CoreChange(billIds: {stamped.id}));
  }

  void deleteBill(String id) {
    final deleted = state.bills.where((b) => b.id == id).toList();
    _update(
      state.copyWith(
        bills: state.bills.where((b) => b.id != id).toList(),
        trash: deleted.isEmpty
            ? state.trash
            : _trashWith(
                _trashItem('bill', deleted.first.name, {
                  'record': deleted.first.toJson(),
                }),
              ),
      ),
    );
    _emit(CoreChange(deletedBills: deleted));
  }

  /// Marks a bill paid and records the matching expense transaction so
  /// balances and reports stay consistent.
  void markBillPaid(Bill bill) {
    final accountId = state.accounts.isEmpty ? '' : state.accounts.first.id;
    final transaction = Transaction(
      id: newId(),
      name: bill.name,
      amountMinor: bill.amountMinor,
      type: bill.isIncome ? TxType.income : TxType.expense,
      category: bill.isIncome ? 'Business' : 'Bills & Utilities',
      accountId: accountId,
      date: DateTime.now(),
      source: 'bill_payment',
    );
    _update(
      state.copyWith(
        bills: [
          for (final b in state.bills)
            if (b.id == bill.id)
              b.copyWith(state: BillState.paid, updatedAt: DateTime.now())
            else
              b,
        ],
        transactions: [transaction, ...state.transactions],
      ),
    );
    _emit(CoreChange(transactionIds: {transaction.id}, billIds: {bill.id}));
  }

  // ---- Udhar Khata (Phase 9) -----------------------------------------
  // Every entry moves money through an account via a linked
  // transaction (category Udhar, excluded from income/spending
  // reports — principal is neither). Entry and transaction are
  // created/edited/deleted together so balances and hisaab agree.

  KhataPerson? khataPersonByName(String name) {
    final needle = name.trim().toLowerCase();
    for (final person in state.khataPeople) {
      if (person.name.trim().toLowerCase() == needle) return person;
    }
    return null;
  }

  void upsertKhataPerson(KhataPerson person) {
    final stamped = person.copyWith(updatedAt: DateTime.now());
    final exists = state.khataPeople.any((p) => p.id == stamped.id);
    _update(
      state.copyWith(
        khataPeople: exists
            ? [
                for (final p in state.khataPeople)
                  if (p.id == stamped.id) stamped else p,
              ]
            : [...state.khataPeople, stamped],
      ),
    );
    _emit(CoreChange(khataPersonIds: {stamped.id}));
  }

  Transaction _khataTransaction(
    KhataEntry entry,
    String personName, {
    String source = 'manual',
  }) {
    final label = switch (entry.kind) {
      KhataKind.borrowed => 'Udhar liye — $personName',
      KhataKind.lent => 'Udhar diye — $personName',
      KhataKind.repaidGiven => 'Udhar wapas kiye — $personName',
      KhataKind.repaidReceived => 'Udhar wapas milay — $personName',
    };
    return Transaction(
      id: entry.transactionId ?? newId(),
      name: label,
      amountMinor: entry.amountMinor,
      type: entry.kind.moneyIn ? TxType.income : TxType.expense,
      category: kUdharCategory,
      accountId:
          entry.accountId ??
          (state.accounts.isEmpty ? '' : state.accounts.first.id),
      date: entry.dateTime,
      note: entry.note,
      tags: ['khata:${entry.id}'],
      source: source,
      updatedAt: DateTime.now(),
    );
  }

  /// Adds an entry (creating the person when [personName] is new)
  /// plus its linked transaction. Returns the stored entry.
  KhataEntry addKhataEntry({
    required String personName,
    required KhataKind kind,
    required int amountMinor,
    DateTime? dateTime,
    String note = '',
    String? accountId,
    String source = 'manual',
    DateTime? dueAt,
  }) {
    final existing = khataPersonByName(personName);
    final person =
        existing ??
        KhataPerson(
          id: newId(),
          name: personName.trim(),
          updatedAt: DateTime.now(),
        );
    final entry = KhataEntry(
      id: newId(),
      personId: person.id,
      kind: kind,
      amountMinor: amountMinor,
      dateTime: dateTime ?? DateTime.now(),
      note: note,
      // Cash-only: ignore any legacy accountId.
      accountId: state.accounts.isEmpty ? null : state.accounts.first.id,
      updatedAt: DateTime.now(),
      dueAt: dueAt,
    );
    final transaction = _khataTransaction(entry, person.name, source: source);
    final stored = entry.copyWith(transactionId: transaction.id);
    _update(
      state.copyWith(
        khataPeople: existing == null
            ? [...state.khataPeople, person]
            : state.khataPeople,
        khataEntries: [stored, ...state.khataEntries],
        transactions: [transaction, ...state.transactions],
      ),
    );
    _emit(
      CoreChange(
        khataPersonIds: existing == null ? {person.id} : const {},
        khataEntryIds: {stored.id},
        transactionIds: {transaction.id},
      ),
    );
    return stored;
  }

  /// Restores a deleted entry + linked transaction (Undo).
  void restoreKhataEntry(KhataEntry entry, Transaction? transaction) {
    final cashId = state.accounts.isEmpty ? null : state.accounts.first.id;
    _update(
      state.copyWith(
        khataEntries: [
          entry.copyWith(updatedAt: DateTime.now(), accountId: cashId),
          ...state.khataEntries.where((e) => e.id != entry.id),
        ],
        transactions: transaction == null
            ? state.transactions
            : [
                transaction.copyWith(
                  updatedAt: DateTime.now(),
                  accountId: cashId ?? transaction.accountId,
                ),
                ...state.transactions.where((t) => t.id != transaction.id),
              ],
      ),
    );
    _emit(
      CoreChange(
        khataEntryIds: {entry.id},
        transactionIds: transaction == null ? const {} : {transaction.id},
      ),
    );
  }

  void updateKhataEntry(KhataEntry entry) {
    final stamped = entry.copyWith(updatedAt: DateTime.now());
    final person = state.khataPeople
        .where((p) => p.id == stamped.personId)
        .firstOrNull;
    final oldTx = state.transactions
        .where((t) => t.id == stamped.transactionId)
        .firstOrNull;
    final newTx = _khataTransaction(stamped, person?.name ?? 'Udhar');
    _update(
      state.copyWith(
        khataEntries: [
          for (final e in state.khataEntries)
            if (e.id == stamped.id) stamped else e,
        ],
        transactions: oldTx == null
            ? [newTx, ...state.transactions]
            : [
                for (final t in state.transactions)
                  if (t.id == oldTx.id) newTx else t,
              ],
      ),
    );
    _emit(CoreChange(khataEntryIds: {stamped.id}, transactionIds: {newTx.id}));
  }

  void deleteKhataEntry(String id) {
    final deleted = state.khataEntries.where((e) => e.id == id).toList();
    final linkedTxIds = deleted
        .map((e) => e.transactionId)
        .whereType<String>()
        .toSet();
    final deletedTxs = state.transactions
        .where((t) => linkedTxIds.contains(t.id))
        .toList();
    _update(
      state.copyWith(
        khataEntries: state.khataEntries.where((e) => e.id != id).toList(),
        transactions: state.transactions
            .where((t) => !linkedTxIds.contains(t.id))
            .toList(),
        trash: deleted.isEmpty
            ? state.trash
            : _trashWith(
                _trashItem(
                  'khataEntry',
                  deletedTxs.isEmpty ? 'Udhar entry' : deletedTxs.first.name,
                  {
                    'entry': deleted.first.toJson(),
                    'transaction': deletedTxs.isEmpty
                        ? null
                        : deletedTxs.first.toJson(),
                  },
                ),
              ),
      ),
    );
    _emit(
      CoreChange(deletedKhataEntries: deleted, deletedTransactions: deletedTxs),
    );
  }

  /// Deletes a person, all their entries and linked transactions.
  void deleteKhataPerson(String id) {
    final deletedPeople = state.khataPeople.where((p) => p.id == id).toList();
    final deletedEntries = state.khataEntries
        .where((e) => e.personId == id)
        .toList();
    final linkedTxIds = deletedEntries
        .map((e) => e.transactionId)
        .whereType<String>()
        .toSet();
    final deletedTxs = state.transactions
        .where((t) => linkedTxIds.contains(t.id))
        .toList();
    final deletedCommitments = state.khataCommitments
        .where((c) => c.personId == id)
        .toList();
    _update(
      state.copyWith(
        khataCommitments: state.khataCommitments
            .where((c) => c.personId != id)
            .toList(),
        khataPeople: state.khataPeople.where((p) => p.id != id).toList(),
        khataEntries: state.khataEntries
            .where((e) => e.personId != id)
            .toList(),
        transactions: state.transactions
            .where((t) => !linkedTxIds.contains(t.id))
            .toList(),
      ),
    );
    _emit(
      CoreChange(
        deletedKhataPeople: deletedPeople,
        deletedKhataEntries: deletedEntries,
        deletedTransactions: deletedTxs,
        deletedRecords: [
          for (final c in deletedCommitments)
            Phase13Deleted('commitment', c.toJson()),
        ],
      ),
    );
  }

  // ---- Phase 13: commitments, committee, zakat, trash ----
  KhataCommitment addKhataCommitment({
    required String personName,
    required CommitmentDirection direction,
    required int amountMinor,
    required DateTime dueAt,
    String note = '',
  }) {
    final existing = khataPersonByName(personName);
    final person =
        existing ??
        KhataPerson(
          id: newId(),
          name: personName.trim(),
          updatedAt: DateTime.now(),
        );
    final commitment = KhataCommitment(
      id: newId(),
      personId: person.id,
      direction: direction,
      amountMinor: amountMinor,
      dueAt: dueAt,
      note: note,
      updatedAt: DateTime.now(),
    );
    _update(
      state.copyWith(
        khataPeople: existing == null
            ? [...state.khataPeople, person]
            : state.khataPeople,
        khataCommitments: [commitment, ...state.khataCommitments],
      ),
    );
    _emit(
      CoreChange(
        khataPersonIds: existing == null ? {person.id} : const {},
        recordIds: {'commitment:${commitment.id}'},
      ),
    );
    return commitment;
  }

  void upsertKhataCommitment(KhataCommitment commitment) {
    final stamped = commitment.copyWith(updatedAt: DateTime.now());
    final exists = state.khataCommitments.any((c) => c.id == stamped.id);
    _update(
      state.copyWith(
        khataCommitments: exists
            ? [
                for (final c in state.khataCommitments)
                  if (c.id == stamped.id) stamped else c,
              ]
            : [stamped, ...state.khataCommitments],
      ),
    );
    _emit(CoreChange(recordIds: {'commitment:${stamped.id}'}));
  }

  void deleteKhataCommitment(String id) {
    final deleted = state.khataCommitments.where((c) => c.id == id).toList();
    _update(
      state.copyWith(
        khataCommitments: state.khataCommitments
            .where((c) => c.id != id)
            .toList(),
      ),
    );
    _emit(
      CoreChange(
        deletedRecords: [
          for (final c in deleted) Phase13Deleted('commitment', c.toJson()),
        ],
      ),
    );
  }

  /// Mark paid: NOW the real entry + linked transaction are
  /// created and the balance moves. Pay = repaidGiven when I owe,
  /// else lent; receive = repaidReceived when they owe, else
  /// borrowed. Returns the created entry.
  KhataEntry? markCommitmentPaid(String id, {String? accountId}) {
    final commitment = state.khataCommitments
        .where((c) => c.id == id)
        .firstOrNull;
    if (commitment == null || !commitment.isPending) return null;
    final person = state.khataPeople
        .where((p) => p.id == commitment.personId)
        .firstOrNull;
    if (person == null) return null;
    var balance = 0;
    for (final e in state.khataEntries.where((e) => e.personId == person.id)) {
      balance += e.signedBalanceMinor;
    }
    final kind = switch (commitment.direction) {
      CommitmentDirection.pay =>
        balance > 0 ? KhataKind.repaidGiven : KhataKind.lent,
      CommitmentDirection.receive =>
        balance < 0 ? KhataKind.repaidReceived : KhataKind.borrowed,
    };
    final entry = addKhataEntry(
      personName: person.name,
      kind: kind,
      amountMinor: commitment.amountMinor,
      note: commitment.note,
      accountId: accountId,
      source: 'khata_commitment',
    );
    upsertKhataCommitment(
      commitment.copyWith(status: CommitmentStatus.paid, paidEntryId: entry.id),
    );
    return entry;
  }

  void upsertCommittee(Committee committee) {
    final stamped = committee.copyWith(updatedAt: DateTime.now());
    final exists = state.committees.any((c) => c.id == stamped.id);
    _update(
      state.copyWith(
        committees: exists
            ? [
                for (final c in state.committees)
                  if (c.id == stamped.id) stamped else c,
              ]
            : [...state.committees, stamped],
      ),
    );
    _emit(CoreChange(recordIds: {'committee:${stamped.id}'}));
  }

  void deleteCommittee(String id) {
    final deleted = state.committees.where((c) => c.id == id).toList();
    final payments = state.committeePayments
        .where((p) => p.committeeId == id)
        .toList();
    final txIds = payments
        .map((p) => p.transactionId)
        .whereType<String>()
        .toSet();
    final deletedTxs = state.transactions
        .where((t) => txIds.contains(t.id))
        .toList();
    _update(
      state.copyWith(
        committees: state.committees.where((c) => c.id != id).toList(),
        committeePayments: state.committeePayments
            .where((p) => p.committeeId != id)
            .toList(),
        transactions: state.transactions
            .where((t) => !txIds.contains(t.id))
            .toList(),
        trash: deleted.isEmpty
            ? state.trash
            : _trashWith(
                _trashItem('committee', deleted.first.name, {
                  'committee': deleted.first.toJson(),
                  'payments': payments.map((p) => p.toJson()).toList(),
                  'transactions': deletedTxs.map((t) => t.toJson()).toList(),
                }),
              ),
      ),
    );
    _emit(
      CoreChange(
        deletedTransactions: deletedTxs,
        deletedRecords: [
          for (final p in payments)
            Phase13Deleted('committeePayment', p.toJson()),
          for (final c in deleted) Phase13Deleted('committee', c.toJson()),
        ],
      ),
    );
  }

  /// Marks an instalment paid (or pot received) with a linked
  /// Committee-category transaction: savings-like, excluded from
  /// income/spending reports, balance moves.
  CommitteePayment? markCommitteePayment(
    String committeeId, {
    required int monthIndex,
    required CommitteePaymentKind kind,
    String? accountId,
    DateTime? paidAt,
  }) {
    final committee = state.committees
        .where((c) => c.id == committeeId)
        .firstOrNull;
    if (committee == null) return null;
    final existing = state.committeePayments
        .where(
          (p) =>
              p.committeeId == committeeId &&
              p.monthIndex == monthIndex &&
              p.kind == kind,
        )
        .firstOrNull;
    if (existing != null) return existing;
    final amount = kind == CommitteePaymentKind.pot
        ? committee.potMinor
        : committee.installmentMinor;
    final when = paidAt ?? DateTime.now();
    final transaction = Transaction(
      id: newId(),
      name: kind == CommitteePaymentKind.pot
          ? 'Committee pot mili — ${committee.name}'
          : 'Committee qist — ${committee.name} (month $monthIndex)',
      amountMinor: amount,
      type: kind == CommitteePaymentKind.pot ? TxType.income : TxType.expense,
      category: kCommitteeCategory,
      accountId:
          accountId ?? (state.accounts.isEmpty ? '' : state.accounts.first.id),
      date: when,
      tags: ['committee:$committeeId'],
      source: 'committee',
      updatedAt: DateTime.now(),
    );
    final payment = CommitteePayment(
      id: newId(),
      committeeId: committeeId,
      monthIndex: monthIndex,
      kind: kind,
      amountMinor: amount,
      paidAt: when,
      accountId: transaction.accountId,
      transactionId: transaction.id,
      updatedAt: DateTime.now(),
    );
    _update(
      state.copyWith(
        committeePayments: [...state.committeePayments, payment],
        transactions: [transaction, ...state.transactions],
      ),
    );
    _emit(
      CoreChange(
        transactionIds: {transaction.id},
        recordIds: {'committeePayment:${payment.id}'},
      ),
    );
    return payment;
  }

  void deleteCommitteePayment(String id) {
    final deleted = state.committeePayments.where((p) => p.id == id).toList();
    final txIds = deleted
        .map((p) => p.transactionId)
        .whereType<String>()
        .toSet();
    final deletedTxs = state.transactions
        .where((t) => txIds.contains(t.id))
        .toList();
    _update(
      state.copyWith(
        committeePayments: state.committeePayments
            .where((p) => p.id != id)
            .toList(),
        transactions: state.transactions
            .where((t) => !txIds.contains(t.id))
            .toList(),
      ),
    );
    _emit(
      CoreChange(
        deletedTransactions: deletedTxs,
        deletedRecords: [
          for (final p in deleted)
            Phase13Deleted('committeePayment', p.toJson()),
        ],
      ),
    );
  }

  void upsertZakatRecord(ZakatRecord record) {
    final stamped = record.copyWith(updatedAt: DateTime.now());
    final exists = state.zakatRecords.any((z) => z.id == stamped.id);
    _update(
      state.copyWith(
        zakatRecords: exists
            ? [
                for (final z in state.zakatRecords)
                  if (z.id == stamped.id) stamped else z,
              ]
            : [stamped, ...state.zakatRecords],
      ),
    );
    _emit(CoreChange(recordIds: {'zakat:${stamped.id}'}));
  }

  void deleteZakatRecord(String id) {
    final deleted = state.zakatRecords.where((z) => z.id == id).toList();
    _update(
      state.copyWith(
        zakatRecords: state.zakatRecords.where((z) => z.id != id).toList(),
      ),
    );
    _emit(
      CoreChange(
        deletedRecords: [
          for (final z in deleted) Phase13Deleted('zakat', z.toJson()),
        ],
      ),
    );
  }

  void restoreTrash(String trashId) {
    final item = state.trash.where((e) => e.id == trashId).firstOrNull;
    if (item == null) return;
    _update(
      state.copyWith(trash: state.trash.where((e) => e.id != trashId).toList()),
    );
    final payload = item.payload;
    switch (item.kind) {
      case 'transaction':
        addTransaction(
          Transaction.fromJson(payload['transaction'] as Map<String, dynamic>),
        );
      case 'khataEntry':
        restoreKhataEntry(
          KhataEntry.fromJson(payload['entry'] as Map<String, dynamic>),
          payload['transaction'] == null
              ? null
              : Transaction.fromJson(
                  payload['transaction'] as Map<String, dynamic>,
                ),
        );
      case 'budget':
        upsertBudget(
          Budget.fromJson(payload['record'] as Map<String, dynamic>),
        );
      case 'goal':
        upsertGoal(
          SavingsGoal.fromJson(payload['record'] as Map<String, dynamic>),
        );
      case 'bill':
        upsertBill(Bill.fromJson(payload['record'] as Map<String, dynamic>));
      case 'committee':
        upsertCommittee(
          Committee.fromJson(payload['committee'] as Map<String, dynamic>),
        );
        for (final tx in (payload['transactions'] as List? ?? const [])) {
          addTransaction(Transaction.fromJson(tx as Map<String, dynamic>));
        }
        final cashId = state.accounts.isEmpty ? null : state.accounts.first.id;
        final payments = [
          for (final pay in (payload['payments'] as List? ?? const []))
            CommitteePayment.fromJson(pay as Map<String, dynamic>)
                .copyWith(accountId: cashId),
        ];
        _update(
          state.copyWith(
            committeePayments: [...state.committeePayments, ...payments],
          ),
        );
        _emit(
          CoreChange(
            recordIds: payments.map((p) => 'committeePayment:${p.id}').toSet(),
          ),
        );
    }
  }

  void deleteTrashItem(String trashId) {
    _update(
      state.copyWith(trash: state.trash.where((e) => e.id != trashId).toList()),
    );
  }

  /// Deletes all GUEST local financial data and returns to
  /// first-run state, keeping appearance/currency preferences.
  /// Guest data has no cloud copy, so this is permanent.
  ///
  /// Signed-in users must NOT use this path for "delete data on
  /// this device": Phase 10 originally emitted deletions here,
  /// which sync pushed to the cloud as soft deletes — so the data
  /// never came back on Sync now / re-login (Ahmed, 2026-12-27).
  /// Signed-in local wipe goes through
  /// SyncCoordinator.wipeLocalDataAndRedownload, which clears the
  /// cache + sync queue WITHOUT tombstoning anything, then pulls
  /// the cloud copy back. As a safety net this method also refuses
  /// to emit deletions while an owner is signed in.
  void deleteAllData() {
    final fresh = AppData.initial();
    _update(
      fresh.copyWith(
        settings: state.settings.copyWith(
          startingBalanceMinor: 0,
          bufferMinor: 0,
          onboarded: true,
        ),
      ),
    );
    if (_ownerId == null) {
      _emit(const CoreChange(preferencesChanged: true));
    }
  }

  /// Signed-in "delete data on this device": clears ONLY the local
  /// cache document. Emits nothing, so no tombstone can reach the
  /// cloud; the coordinator resets the sync queue and re-downloads.
  /// Settings are kept locally until the pull overwrites them with
  /// the cloud preferences.
  void wipeLocalCacheOnly() {
    final fresh = AppData.initial();
    state = fresh.copyWith(settings: state.settings.copyWith(onboarded: true));
    _pendingSave = state;
    _flushSave();
  }
}
