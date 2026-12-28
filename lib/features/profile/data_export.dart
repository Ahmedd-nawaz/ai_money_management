// ignore_for_file: prefer_interpolation_to_compose_strings
/// Data export (Phase 10): full JSON + transactions CSV, shared as
/// real files through the native share sheet.
///
/// Works in guest and signed-in mode from the on-device data (the
/// same records sync keeps in the cloud). The export contains the
/// user's financial records only — never passwords, API keys, or
/// session tokens (none exist in [AppData]).
library;

import 'dart:convert';

import '../../app/strings.dart';

import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/calculations.dart';
import '../../core/models.dart';

enum ExportKind { json, csv }

extension ExportKindInfo on ExportKind {
  String get extension => this == ExportKind.json ? 'json' : 'csv';
  String get mimeType =>
      this == ExportKind.json ? 'application/json' : 'text/csv';
}

/// Full export document. Amounts stay in integer minor units with
/// the currency code, so nothing is lost to rounding; dates are
/// ISO-8601. [accountEmail] is included only when signed in, so the
/// file says whose records these are.
Map<String, dynamic> buildExportJson(
  AppData data, {
  required DateTime exportedAt,
  String? accountEmail,
}) => {
  'app': 'AI Money Management',
  'exportVersion': 1,
  'exportedAt': exportedAt.toIso8601String(),
  'accountEmail': ?accountEmail,
  'currencyCode': data.settings.currencyCode,
  'amountUnit': 'minor units (e.g. paisa); divide by 100',
  'cashOnly': true,
  'counts': {
    'accounts': data.accounts.length,
    'transactions': data.transactions.length,
    'budgets': data.budgets.length,
    'goals': data.goals.length,
    'bills': data.bills.length,
    'khataPeople': data.khataPeople.length,
    'khataEntries': data.khataEntries.length,
    'khataCommitments': data.khataCommitments.length,
    'committees': data.committees.length,
    'committeePayments': data.committeePayments.length,
    'zakatRecords': data.zakatRecords.length,
  },
  'accounts': data.accounts.map((e) => e.toJson()).toList(),
  'transactions': data.transactions.map((e) => e.toJson()).toList(),
  'budgets': data.budgets.map((e) => e.toJson()).toList(),
  'goals': data.goals.map((e) => e.toJson()).toList(),
  'bills': data.bills.map((e) => e.toJson()).toList(),
  'khataPeople': data.khataPeople.map((e) => e.toJson()).toList(),
  'khataEntries': data.khataEntries.map((e) => e.toJson()).toList(),
  'khataCommitments': data.khataCommitments.map((e) => e.toJson()).toList(),
  'committees': data.committees.map((e) => e.toJson()).toList(),
  'committeePayments': data.committeePayments.map((e) => e.toJson()).toList(),
  'zakatRecords': data.zakatRecords.map((e) => e.toJson()).toList(),
  'preferences': data.settings.toJson(),
};

String buildExportContent(
  ExportKind kind,
  AppData data, {
  required DateTime exportedAt,
  String? accountEmail,
}) => switch (kind) {
  ExportKind.json => const JsonEncoder.withIndent('  ').convert(
    buildExportJson(data, exportedAt: exportedAt, accountEmail: accountEmail),
  ),
  ExportKind.csv => Calc.transactionsCsv(data),
};

String exportFileName(ExportKind kind, DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  final base = kind == ExportKind.json
      ? 'ai-money-export'
      : 'ai-money-transactions';
  return '$base-$y-$m-$d.${kind.extension}';
}

/// Shares one generated file. Injectable so tests can capture the
/// file instead of opening a platform share sheet.
typedef ShareExportFile = Future<void> Function({
  required String fileName,
  required String content,
  required String mimeType,
});

Future<void> _shareViaSheet({
  required String fileName,
  required String content,
  required String mimeType,
}) async {
  final dir = await getTemporaryDirectory();
  final file = File('${dir.path}/$fileName');
  await file.writeAsString(content);
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile(file.path, mimeType: mimeType)],
      subject: 'AI Money Management export',
      title: tr('Export my data'),
    ),
  );
}

class DataExportService {
  const DataExportService({this._shareFile = _shareViaSheet});

  final ShareExportFile _shareFile;

  /// Builds the export and opens the share sheet. Throws if the
  /// platform share fails; the UI then offers clipboard copy.
  Future<String> exportAndShare(
    ExportKind kind,
    AppData data, {
    String? accountEmail,
    DateTime? now,
  }) async {
    final at = now ?? DateTime.now();
    final content = buildExportContent(
      kind,
      data,
      exportedAt: at,
      accountEmail: accountEmail,
    );
    final fileName = exportFileName(kind, at);
    await _shareFile(
      fileName: fileName,
      content: content,
      mimeType: kind.mimeType,
    );
    return fileName;
  }
}

final dataExportServiceProvider = Provider<DataExportService>(
  (ref) => const DataExportService(),
);
