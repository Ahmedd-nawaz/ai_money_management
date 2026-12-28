// Phase 10: Ahmed's fixes (compact chat input, +/AI buttons only
// on Home, alternating AI label per app open, no AI on Insights)
// + account & data controls (JSON/CSV export, Edge-Function
// account deletion with type-to-confirm).
import 'dart:async';
import 'dart:convert';

import 'package:ai_money_management/app/ai_button_label.dart';
import 'package:ai_money_management/app/app.dart';
import 'package:ai_money_management/core/app_state.dart';
import 'package:ai_money_management/core/models.dart';
import 'package:ai_money_management/features/ai/voice_input.dart';
import 'package:ai_money_management/features/auth/auth_providers.dart';
import 'package:ai_money_management/features/auth/auth_service.dart';
import 'package:ai_money_management/features/profile/account_deletion.dart';
import 'package:ai_money_management/features/profile/data_export.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeVoice implements VoiceInputService {
  @override
  bool get isListening => false;

  @override
  Future<bool> start({
    required void Function(String, bool) onWords,
    void Function(String)? onError,
  }) async => false;

  @override
  Future<void> stop() async {}
}

class _FakeAuth implements AuthService {
  final _controller = StreamController<AuthUserInfo?>.broadcast();
  AuthUserInfo? _user = const AuthUserInfo(
    id: 'user-1',
    email: 'ahmed@example.com',
    emailConfirmed: true,
  );

  @override
  bool get isConnected => true;

  @override
  AuthUserInfo? get currentUser => _user;

  @override
  Stream<AuthUserInfo?> get authStateChanges => _controller.stream;

  @override
  Stream<void> get passwordRecoveryEvents => const Stream.empty();

  @override
  Future<AuthResult> signOut() async {
    _user = null;
    _controller.add(null);
    return const AuthInfo('Signed out');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeDeletion implements AccountDeletionService {
  _FakeDeletion(this.result);
  final DeletionResult result;
  int calls = 0;

  @override
  Future<DeletionResult> deleteAccount() async {
    calls++;
    return result;
  }
}

AppData _seed() {
  final account = Account(
    id: newId(),
    name: 'Cash, "main"',
    type: AccountType.cash,
  );
  final person = KhataPerson(id: newId(), name: 'Ahmed');
  return AppData(
    accounts: [account],
    transactions: [
      Transaction(
        id: newId(),
        name: 'Khana, doston ke saath',
        amountMinor: 200000,
        type: TxType.expense,
        category: 'Food & Dining',
        accountId: account.id,
        date: DateTime(2026, 12, 27),
        note: 'line one\nline "two"',
        tags: const ['treat'],
      ),
    ],
    budgets: [
      Budget(id: newId(), category: 'Food & Dining', amountMinor: 500000),
    ],
    goals: [SavingsGoal(id: newId(), name: 'Phone', targetMinor: 10000000)],
    bills: [
      Bill(
        id: newId(),
        name: 'Bijli',
        amountMinor: 300000,
        dueDate: DateTime(2027, 1, 5),
      ),
    ],
    khataPeople: [person],
    khataEntries: [
      KhataEntry(
        id: newId(),
        personId: person.id,
        kind: KhataKind.borrowed,
        amountMinor: 500000,
        dateTime: DateTime(2026, 12, 27, 10, 30),
      ),
    ],
    settings: const AppSettings(onboarded: true),
  );
}

Future<void> _pumpApp(
  WidgetTester tester, {
  String label = AiButtonLabel.askAi,
  _FakeAuth? auth,
  AccountDeletionService? deletion,
  SharedPreferences? prefs,
  AppData? data,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialDataProvider.overrideWithValue(data ?? _seed()),
        sharedPreferencesProvider.overrideWithValue(prefs),
        voiceInputProvider.overrideWithValue(_FakeVoice()),
        aiButtonLabelProvider.overrideWithValue(label),
        if (auth != null) authServiceProvider.overrideWithValue(auth),
        if (deletion != null)
          accountDeletionServiceProvider.overrideWithValue(deletion),
      ],
      child: const MoneyApp(),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AI button label alternates per app open', () {
    test('flips every launch and persists', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      expect(AiButtonLabel.nextForLaunch(prefs), 'Ask AI');
      expect(AiButtonLabel.nextForLaunch(prefs), 'Add expense using AI');
      expect(AiButtonLabel.nextForLaunch(prefs), 'Ask AI');
      expect(AiButtonLabel.nextForLaunch(prefs), 'Add expense using AI');
    });
  });

  group('export', () {
    test('JSON is complete and contains no secrets', () {
      final json = buildExportJson(
        _seed(),
        exportedAt: DateTime(2026, 12, 27),
        accountEmail: 'ahmed@example.com',
      );
      expect(json['counts'], {
        'accounts': 1,
        'transactions': 1,
        'budgets': 1,
        'goals': 1,
        'bills': 1,
        'khataPeople': 1,
        'khataEntries': 1,
        'khataCommitments': 0,
        'committees': 0,
        'committeePayments': 0,
        'zakatRecords': 0,
      });
      for (final key in [
        'accounts',
        'transactions',
        'budgets',
        'goals',
        'bills',
        'khataPeople',
        'khataEntries',
        'preferences',
      ]) {
        expect(json.containsKey(key), isTrue, reason: key);
      }
      final encoded = jsonEncode(json).toLowerCase();
      for (final secret in [
        'password',
        'apikey',
        'api_key',
        'token',
        'secret',
      ]) {
        expect(encoded.contains(secret), isFalse, reason: secret);
      }
    });

    test('CSV escapes commas, quotes and newlines', () {
      final csv = buildExportContent(
        ExportKind.csv,
        _seed(),
        exportedAt: DateTime(2026, 12, 27),
      );
      expect(csv, contains('"Khana, doston ke saath"'));
      expect(csv, contains('"Cash, ""main"""'));
      expect(csv, contains('"line one\nline ""two"""'));
      // Header + one logical row (embedded newline stays quoted).
      expect(csv.trim().split('\n').length, 3);
    });

    test('service shares a dated file with the right mime type', () async {
      String? sharedName;
      String? sharedMime;
      String? sharedContent;
      final service = DataExportService(
        shareFile:
            ({required fileName, required content, required mimeType}) async {
              sharedName = fileName;
              sharedMime = mimeType;
              sharedContent = content;
            },
      );
      final name = await service.exportAndShare(
        ExportKind.json,
        _seed(),
        now: DateTime(2026, 12, 27),
      );
      expect(name, 'ai-money-export-2026-12-27.json');
      expect(sharedName, name);
      expect(sharedMime, 'application/json');
      expect(jsonDecode(sharedContent!)['app'], 'AI Money Management');
      expect(
        exportFileName(ExportKind.csv, DateTime(2027, 1, 5)),
        'ai-money-transactions-2027-01-05.csv',
      );
    });
  });

  group('account deletion service', () {
    test('success only when server confirms deleted:true', () async {
      final ok = SupabaseAccountDeletionService(() async => {'deleted': true});
      expect(await ok.deleteAccount(), isA<DeletionSuccess>());

      final unconfirmed = SupabaseAccountDeletionService(
        () async => {'deleted': false},
      );
      final result = await unconfirmed.deleteAccount();
      expect(result, isA<DeletionFailure>());
      expect((result as DeletionFailure).message, contains('nothing was'));
    });

    test('404 names the deploy step; 401 names re-sign-in', () async {
      final notDeployed = SupabaseAccountDeletionService(
        () async => throw const FunctionException(status: 404),
      );
      final r404 = await notDeployed.deleteAccount() as DeletionFailure;
      expect(r404.code, 'function_not_deployed');
      expect(r404.message, contains('PHASE_10_SETUP'));
      expect(r404.message, contains('Nothing was deleted'));

      final expired = SupabaseAccountDeletionService(
        () async => throw const FunctionException(status: 401),
      );
      final r401 = await expired.deleteAccount() as DeletionFailure;
      expect(r401.message, contains('Sign in again'));
    });
  });

  testWidgets('+/AI buttons only on Home, labeled pill', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await _pumpApp(tester, prefs: prefs);

    expect(find.byKey(const ValueKey('add_transaction_fab')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai_chat_fab')), findsOneWidget);
    expect(find.text('Ask AI'), findsOneWidget);

    final nav = find.byKey(const ValueKey('bottom_navigation'));
    for (final tab in ['Activity', 'Insights', 'Profile']) {
      await tester.tap(find.descendant(of: nav, matching: find.text(tab)));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('add_transaction_fab')),
        findsOneWidget,
        reason: 'Phase 16: center + on all tabs ($tab)',
      );
      expect(
        find.byKey(const ValueKey('ai_chat_fab')),
        findsNothing,
        reason: 'AI must be hidden on $tab',
      );
    }
    await tester.tap(find.descendant(of: nav, matching: find.text('Home')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('add_transaction_fab')), findsOneWidget);
    expect(find.text('Ask AI'), findsOneWidget);
  });

  testWidgets('alternate label shows on the pill', (tester) async {
    // Phase 16: pill rotates phrases starting with Ask AI.
    await _pumpApp(tester, label: AiButtonLabel.addExpense);
    expect(find.text('Ask AI'), findsOneWidget);
  });

  testWidgets('chat writing box is compact', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await _pumpApp(tester, prefs: prefs);
    await tester.tap(find.byKey(const ValueKey('ai_chat_fab')));
    await tester.pumpAndSettle();
    final input = find.byKey(const ValueKey('ai_chat_input'));
    expect(input, findsOneWidget);
    final height = tester.getSize(input).height;
    expect(height, lessThanOrEqualTo(48), reason: 'input height $height');
    expect(find.byKey(const ValueKey('ai_chat_send')), findsOneWidget);
  });

  testWidgets('deletion: type DELETE guard, failure keeps everything', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'app_data_user_user-1': jsonEncode(_seed().toJson()),
      'sync_meta_user-1': '{}',
      'ai_chat_user-1': '[]',
    });
    final prefs = await SharedPreferences.getInstance();
    final deletion = _FakeDeletion(
      const DeletionFailure(
        'Account deletion is not set up on the server yet. '
        'Nothing was deleted.',
        code: 'function_not_deployed',
      ),
    );
    await _pumpApp(tester, auth: _FakeAuth(), deletion: deletion, prefs: prefs);

    final nav = find.byKey(const ValueKey('bottom_navigation'));
    await tester.tap(find.descendant(of: nav, matching: find.text('Profile')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Delete account'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();

    final confirm = find.byKey(const ValueKey('delete_account_confirm'));
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(
      find.byKey(const ValueKey('delete_confirm_input')),
      'delete',
    );
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(
      find.byKey(const ValueKey('delete_confirm_input')),
      'DELETE',
    );
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);

    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(deletion.calls, 1);
    expect(find.textContaining('Nothing was deleted'), findsOneWidget);
    // Local cache untouched on failure.
    expect(prefs.containsKey('app_data_user_user-1'), isTrue);
    expect(prefs.containsKey('sync_meta_user-1'), isTrue);
  });

  testWidgets('deletion success clears user cache, back to guest', (
    tester,
  ) async {
    final guest = AppData.initial().copyWith(
      settings: const AppSettings(onboarded: true),
    );
    SharedPreferences.setMockInitialValues({
      'app_data_v1': jsonEncode(guest.toJson()),
      'app_data_user_user-1': jsonEncode(_seed().toJson()),
      'sync_meta_user-1': '{}',
      'ai_chat_user-1': '[]',
    });
    final prefs = await SharedPreferences.getInstance();
    final deletion = _FakeDeletion(const DeletionSuccess());
    await _pumpApp(tester, auth: _FakeAuth(), deletion: deletion, prefs: prefs);

    final nav = find.byKey(const ValueKey('bottom_navigation'));
    await tester.tap(find.descendant(of: nav, matching: find.text('Profile')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Delete account'), 200);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete account'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('delete_confirm_input')),
      'DELETE',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('delete_account_confirm')));
    await tester.pumpAndSettle();

    expect(deletion.calls, 1);
    expect(prefs.containsKey('app_data_user_user-1'), isFalse);
    expect(prefs.containsKey('sync_meta_user-1'), isFalse);
    expect(prefs.containsKey('ai_chat_user-1'), isFalse);
    // Guest document preserved; shell is back, guest mode.
    expect(prefs.containsKey('app_data_v1'), isTrue);
    expect(find.textContaining('Account deleted'), findsOneWidget);
  });
}
