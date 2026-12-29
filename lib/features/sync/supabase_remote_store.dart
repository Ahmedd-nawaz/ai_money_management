/// Supabase implementation of [RemoteStore] (Phase 6A/6B), plus sync
/// error mapping. Errors name their real cause — never a generic
/// "check your connection" when the connection may be fine. Debug
/// builds log one `[sync]` line with operation + code only: no
/// amounts, names, emails or keys ever reach the log.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../app/strings.dart';
import 'sync_engine.dart';

/// Phase 12 columns (migration 12): accounts.preset,
/// khata_entries.due_at, user_preferences.notify_khata. Until the
/// migration is applied, upserts carrying these keys fail with a
/// missing-column error; the store retries once without them so
/// core sync never breaks. The values stay on the device and sync
/// on the next edit after the migration lands.
const Set<String> phase12Columns = {
  'preset',
  'due_at',
  'notify_khata',
  // Phase 13/14 columns, same graceful strip-retry: until
  // migrations 13/14 land, these values stay on the device.
  'notify_committee',
  'language',
  'snoozed_until',
};

/// Copies of [rows] with every Phase 12 key removed.
List<Row> stripPhase12Columns(List<Row> rows) => [
  for (final row in rows)
    Map<String, dynamic>.of(row)
      ..removeWhere((key, _) => phase12Columns.contains(key)),
];

/// True for PostgREST/Postgres "column does not exist" failures:
/// 42703 (undefined_column) or PGRST204 (column not in schema cache).
bool isMissingColumnError(Object error) =>
    error is PostgrestException &&
    (error.code == '42703' || error.code == 'PGRST204');

class SupabaseRemoteStore implements RemoteStore {
  SupabaseRemoteStore(this._client);
  final SupabaseClient _client;

  /// Upserts [rows] into [table]; on a missing-column error retries
  /// once with Phase 12 keys stripped (see [phase12Columns]). Any
  /// other failure — or a failed retry — goes through [_guard]'s
  /// normal error mapping.
  Future<void> _upsertWithPhase12Fallback(
    String operation,
    String table,
    List<Row> rows,
  ) => _guard(operation, () async {
    try {
      await _client.from(table).upsert(rows);
    } catch (e) {
      if (!isMissingColumnError(e)) rethrow;
      if (kDebugMode) {
        debugPrint(
          '[sync] $operation: Phase 12 column missing, retrying '
          'without preset/due_at/notify_khata (apply migration 12)',
        );
      }
      await _client.from(table).upsert(stripPhase12Columns(rows));
    }
  });

  Future<T> _guard<T>(String operation, Future<T> Function() run) async {
    try {
      return await run();
    } catch (e) {
      final mapped = mapSyncError(e);
      if (kDebugMode) {
        debugPrint(
          '[sync] $operation failed: kind=${mapped.kind.name} '
          'code=${mapped.code ?? '-'}',
        );
      }
      throw mapped;
    }
  }

  /// PostgREST caps a response at 1000 rows by default; page through
  /// so a large history syncs completely.
  Future<List<Row>> _fetchAll(
    String table, {
    String? userId,
    String columns = '*',
  }) async {
    final rows = <Row>[];
    const pageSize = 1000;
    for (var offset = 0; ; offset += pageSize) {
      var query = _client.from(table).select(columns);
      if (userId != null) query = query.eq('user_id', userId);
      final page = List<Row>.from(
        await query.range(offset, offset + pageSize - 1),
      );
      rows.addAll(page);
      if (page.length < pageSize) return rows;
    }
  }

  @override
  Future<List<Row>> fetchCategories() => _guard(
    'fetchCategories',
    () => _fetchAll('categories', columns: 'id,user_id,name,kind'),
  );

  @override
  Future<Row> createCategory({
    required String userId,
    required String name,
    required String kind,
  }) => _guard(
    'createCategory',
    () async => await _client
        .from('categories')
        .insert({'user_id': userId, 'name': name, 'kind': kind})
        .select('id,user_id,name,kind')
        .single(),
  );

  @override
  Future<List<Row>> fetchAccounts(String userId) =>
      _guard('fetchAccounts', () => _fetchAll('accounts', userId: userId));

  @override
  Future<void> upsertAccounts(List<Row> rows) =>
      _upsertWithPhase12Fallback('upsertAccounts', 'accounts', rows);

  @override
  Future<List<Row>> fetchTransactions(String userId) => _guard(
    'fetchTransactions',
    () => _fetchAll('transactions', userId: userId),
  );

  @override
  Future<void> upsertTransactions(List<Row> rows) => _guard(
    'upsertTransactions',
    () async => _client.from('transactions').upsert(rows),
  );

  @override
  Future<List<Row>> fetchBudgets(String userId) => _guard(
    'fetchBudgets',
    () => _fetchAll(
      'budgets',
      userId: userId,
      // Explicit columns incl. deleted_at: if migration 09 is not
      // applied this fails here, and the engine pauses only the
      // planning section instead of blocking core sync (Phase 9).
      columns:
          'id,user_id,category_id,period,amount_minor,currency,'
          'rollover,starts_on,deleted_at,created_at,updated_at',
    ),
  );

  @override
  Future<void> upsertBudgets(List<Row> rows) =>
      _guard('upsertBudgets', () async => _client.from('budgets').upsert(rows));

  @override
  Future<List<Row>> fetchGoals(String userId) => _guard(
    'fetchGoals',
    () => _fetchAll(
      'goals',
      userId: userId,
      columns:
          'id,user_id,name,target_minor,current_minor,currency,'
          'target_date,status,deleted_at,created_at,updated_at',
    ),
  );

  @override
  Future<void> upsertGoals(List<Row> rows) =>
      _guard('upsertGoals', () async => _client.from('goals').upsert(rows));

  @override
  Future<List<Row>> fetchBills(String userId) => _guard(
    'fetchBills',
    () => _fetchAll(
      'bills',
      userId: userId,
      columns:
          'id,user_id,name,amount_minor,currency,due_date,cadence,'
          'status,is_income,deleted_at,created_at,updated_at',
    ),
  );

  @override
  Future<void> upsertBills(List<Row> rows) =>
      _guard('upsertBills', () async => _client.from('bills').upsert(rows));

  @override
  Future<List<Row>> fetchKhataPeople(String userId) => _guard(
    'fetchKhataPeople',
    () => _fetchAll('khata_people', userId: userId),
  );

  @override
  Future<void> upsertKhataPeople(List<Row> rows) => _guard(
    'upsertKhataPeople',
    () async => _client.from('khata_people').upsert(rows),
  );

  @override
  Future<List<Row>> fetchKhataEntries(String userId) => _guard(
    'fetchKhataEntries',
    () => _fetchAll('khata_entries', userId: userId),
  );

  @override
  Future<void> upsertKhataEntries(List<Row> rows) =>
      _upsertWithPhase12Fallback('upsertKhataEntries', 'khata_entries', rows);

  @override
  Future<List<Row>> fetchPhase13(String table, String userId) async {
    try {
      final rows = await _client.from(table).select().eq('user_id', userId);
      return rows.map((r) => Map<String, dynamic>.from(r)).toList();
    } catch (e) {
      throw mapSyncError(e);
    }
  }

  @override
  Future<void> upsertPhase13(String table, List<Row> rows) =>
      _upsertWithPhase12Fallback('upsertPhase13:$table', table, rows);

  @override
  Future<Row?> fetchPreferences(String userId) => _guard(
    'fetchPreferences',
    () async => _client
        .from('user_preferences')
        .select()
        .eq('user_id', userId)
        .maybeSingle(),
  );

  @override
  Future<void> upsertPreferences(Row row) => _upsertWithPhase12Fallback(
    'upsertPreferences',
    'user_preferences',
    [row],
  );

  @override
  Future<Row?> fetchProfile(String userId) => _guard(
    'fetchProfile',
    () async => _client
        .from('profiles')
        .select('id,base_currency,onboarding_completed,updated_at')
        .eq('id', userId)
        .maybeSingle(),
  );

  @override
  Future<void> updateProfile({
    required String userId,
    required String currencyCode,
    required bool onboarded,
  }) => _guard(
    'updateProfile',
    () async => _client.from('profiles').upsert({
      'id': userId,
      'base_currency': currencyCode,
      'onboarding_completed': onboarded,
    }),
  );
}

/// Maps a backend failure to an accurate, user-readable cause.
SyncException mapSyncError(Object error) {
  if (error is SyncException) return error;
  if (error is SocketException || error is TimeoutException) {
    return SyncException(
      SyncErrorKind.offline,
      tr(
        'You appear to be offline. Changes are saved on this device and will sync when you are back online.',
      ),
    );
  }
  if (error is PostgrestException) {
    final code = error.code ?? '';
    if (code == '42501' || error.message.contains('row-level security')) {
      return SyncException(
        SyncErrorKind.permission,
        tr(
          'Sync was blocked by database permissions (row-level security). Your data is safe on this device; this usually means the database policies need checking.',
        ),
        code: code,
      );
    }
    if (code == '42P01' || code == 'PGRST205') {
      return SyncException(
        SyncErrorKind.schema,
        tr(
          'Sync tables were not found in the database. Apply migrations 09+10 in the Supabase SQL Editor — see docs/PHASE_9_SETUP.md. Your data is safe on this device.',
        ),
        code: code,
      );
    }
    if (code == '42703' || code == 'PGRST204') {
      return SyncException(
        SyncErrorKind.schema,
        tr(
          'A sync column is missing in the database. Apply migrations 09+10+12 in the Supabase SQL Editor — see docs/PHASE_9_SETUP.md. Your data is safe on this device.',
        ),
        code: code,
      );
    }
    if (code == '23503') {
      return SyncException(
        SyncErrorKind.schema,
        tr(
          'Sync hit a data link problem (a record points at an account or category the database does not have). Your data is safe on this device.',
        ),
        code: code,
      );
    }
    return SyncException(
      SyncErrorKind.unknown,
      tr(
        'Sync failed in the database. Your data is safe on this device and will retry.',
      ),
      code: code.isEmpty ? null : code,
    );
  }
  final text = error.toString();
  if (text.contains('Failed host lookup') ||
      text.contains('Connection refused') ||
      text.contains('Network is unreachable') ||
      text.contains('ClientException')) {
    return SyncException(
      SyncErrorKind.offline,
      tr(
        'You appear to be offline. Changes are saved on this device and will sync when you are back online.',
      ),
    );
  }
  return SyncException(
    SyncErrorKind.unknown,
    tr(
      'Sync failed unexpectedly. Your data is safe on this device and will retry.',
    ),
  );
}
