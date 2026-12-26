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

  /// Switches the visible cache to [ownerId]'s document (null =
  /// guest), flushing any pending save for the previous owner first.
  void switchOwner(String? ownerId, AppData data) {
    _flushSave();
    _ownerId = ownerId;
    state = data;
    _pendingSave = data;
    _flushSave();
  }

  /// Applies a sync outcome to the current owner's cache without
  /// re-marking records dirty.
  void replaceFromSync(AppData data) {
    state = data;
    _pendingSave = data;
    _flushSave();
  }

  @override
  AppData build() {
    _prefs = ref.read(sharedPreferencesProvider);
    // Flush any debounced save if the provider is torn down.
    ref.onDispose(_flushSave);
    return ref.read(initialDataProvider);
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
    final stamped = transaction.copyWith(updatedAt: DateTime.now());
    _update(state.copyWith(transactions: [stamped, ...state.transactions]));
    _emit(CoreChange(transactionIds: {stamped.id}));
  }

  void updateTransaction(Transaction transaction) {
    final stamped = transaction.copyWith(updatedAt: DateTime.now());
    _update(
      state.copyWith(
        transactions: [
          for (final t in state.transactions)
            if (t.id == stamped.id) stamped else t,
        ],
      ),
    );
    _emit(CoreChange(transactionIds: {stamped.id}));
  }

  void deleteTransaction(String id) {
    final deleted = state.transactions.where((t) => t.id == id).toList();
    _update(
      state.copyWith(
        transactions: state.transactions.where((t) => t.id != id).toList(),
      ),
    );
    // Tombstone so the delete propagates on sync; Undo re-adds the
    // same id, which clears the tombstone again.
    _emit(CoreChange(deletedTransactions: deleted));
  }

  // ---- Accounts -------------------------------------------------------
  void addAccount(Account account) {
    final stamped = account.copyWith(updatedAt: DateTime.now());
    _update(state.copyWith(accounts: [...state.accounts, stamped]));
    _emit(CoreChange(accountIds: {stamped.id}));
  }

  void updateAccount(Account account) {
    final stamped = account.copyWith(updatedAt: DateTime.now());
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

  void deleteAccount(String id) {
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
      state.copyWith(budgets: state.budgets.where((b) => b.id != id).toList()),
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
      state.copyWith(goals: state.goals.where((g) => g.id != id).toList()),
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
      state.copyWith(bills: state.bills.where((b) => b.id != id).toList()),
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

  /// Deletes all local financial data and returns to first-run state,
  /// keeping appearance/currency preferences.
  void deleteAllData() {
    final fresh = AppData.initial();
    final deletedAccounts = state.accounts;
    final deletedTransactions = state.transactions;
    final deletedBudgets = state.budgets;
    final deletedGoals = state.goals;
    final deletedBills = state.bills;
    _update(
      fresh.copyWith(
        settings: state.settings.copyWith(
          startingBalanceMinor: 0,
          bufferMinor: 0,
          onboarded: true,
        ),
      ),
    );
    // Signed in, the wipe must propagate (soft deletes) or the next
    // pull would resurrect everything.
    _emit(
      CoreChange(
        accountIds: fresh.accounts.map((a) => a.id).toSet(),
        deletedAccounts: deletedAccounts,
        deletedTransactions: deletedTransactions,
        deletedBudgets: deletedBudgets,
        deletedGoals: deletedGoals,
        deletedBills: deletedBills,
        preferencesChanged: true,
      ),
    );
  }
}
