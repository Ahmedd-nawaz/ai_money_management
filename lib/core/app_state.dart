import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// Local persistence (Phase 0). The whole [AppData] document is stored
/// as JSON in shared_preferences. Later phases replace this with
/// Supabase repositories behind the same controller interface.
abstract final class LocalStore {
  static const String _key = 'app_data_v1';

  static Future<AppData> load(SharedPreferences prefs) async {
    final raw = prefs.getString(_key);
    if (raw == null) return AppData.initial();
    try {
      return AppData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Corrupt local data must never crash the app; start clean.
      return AppData.initial();
    }
  }

  static Future<void> save(SharedPreferences prefs, AppData data) =>
      prefs.setString(_key, jsonEncode(data.toJson()));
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
      LocalStore.save(prefs, pending);
    }
  }

  // ---- Settings -------------------------------------------------------
  void updateSettings(AppSettings settings) =>
      _update(state.copyWith(settings: settings));

  void completeOnboarding() =>
      updateSettings(state.settings.copyWith(onboarded: true));

  // ---- Transactions ---------------------------------------------------
  void addTransaction(Transaction transaction) => _update(
    state.copyWith(transactions: [transaction, ...state.transactions]),
  );

  void updateTransaction(Transaction transaction) => _update(
    state.copyWith(
      transactions: [
        for (final t in state.transactions)
          if (t.id == transaction.id) transaction else t,
      ],
    ),
  );

  void deleteTransaction(String id) => _update(
    state.copyWith(
      transactions: state.transactions.where((t) => t.id != id).toList(),
    ),
  );

  // ---- Accounts -------------------------------------------------------
  void addAccount(Account account) =>
      _update(state.copyWith(accounts: [...state.accounts, account]));

  void updateAccount(Account account) => _update(
    state.copyWith(
      accounts: [
        for (final a in state.accounts)
          if (a.id == account.id) account else a,
      ],
    ),
  );

  void deleteAccount(String id) => _update(
    state.copyWith(accounts: state.accounts.where((a) => a.id != id).toList()),
  );

  // ---- Budgets --------------------------------------------------------
  void upsertBudget(Budget budget) {
    final exists = state.budgets.any((b) => b.id == budget.id);
    _update(
      state.copyWith(
        budgets: exists
            ? [
                for (final b in state.budgets)
                  if (b.id == budget.id) budget else b,
              ]
            : [...state.budgets, budget],
      ),
    );
  }

  void deleteBudget(String id) => _update(
    state.copyWith(budgets: state.budgets.where((b) => b.id != id).toList()),
  );

  // ---- Goals ----------------------------------------------------------
  void upsertGoal(SavingsGoal goal) {
    final exists = state.goals.any((g) => g.id == goal.id);
    _update(
      state.copyWith(
        goals: exists
            ? [
                for (final g in state.goals)
                  if (g.id == goal.id) goal else g,
              ]
            : [...state.goals, goal],
      ),
    );
  }

  void deleteGoal(String id) => _update(
    state.copyWith(goals: state.goals.where((g) => g.id != id).toList()),
  );

  // ---- Bills ----------------------------------------------------------
  void upsertBill(Bill bill) {
    final exists = state.bills.any((b) => b.id == bill.id);
    _update(
      state.copyWith(
        bills: exists
            ? [
                for (final b in state.bills)
                  if (b.id == bill.id) bill else b,
              ]
            : [...state.bills, bill],
      ),
    );
  }

  void deleteBill(String id) => _update(
    state.copyWith(bills: state.bills.where((b) => b.id != id).toList()),
  );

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
            if (b.id == bill.id) b.copyWith(state: BillState.paid) else b,
        ],
        transactions: [transaction, ...state.transactions],
      ),
    );
  }

  /// Deletes all local financial data and returns to first-run state,
  /// keeping appearance/currency preferences.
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
  }
}
