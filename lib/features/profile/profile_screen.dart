import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../menu/app_menu.dart';
import '../../core/account_presets.dart';
import '../../core/app_state.dart';
import '../../core/calculations.dart';
import '../../core/models.dart';
import '../../core/money.dart';
import '../../shared/google_logo.dart';
import '../../shared/widgets.dart';
import '../auth/auth_providers.dart';
import '../auth/auth_screens.dart';
import '../auth/auth_service.dart';
import '../subscription/subscription_screen.dart';
import '../sync/sync_coordinator.dart';
import 'account_deletion.dart';
import 'data_export.dart';

void _noopMenu() {}

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.onOpenMenu = _noopMenu});

  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final settings = data.settings;
    final currency = settings.currencyCode;
    final controller = ref.read(appDataProvider.notifier);
    final authUser = ref.watch(authUserProvider).value;
    final authConnected = ref.watch(authServiceProvider).isConnected;

    return Scaffold(
      appBar: AppBar(
        leading: MenuButton(onPressed: onOpenMenu),
        title: Text(context.strings.profile),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.tabBottomClearance,
        ),
        children: [
          // Account ------------------------------------------------------
          SectionHeader(title: context.strings.account),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                ListTile(
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_outline),
                  ),
                  title: Text(
                    authUser == null
                        ? 'Guest mode'
                        : (authUser.displayName ?? authUser.email),
                  ),
                  subtitle: Text(
                    authUser == null
                        ? (authConnected
                              ? 'Guest data stays on this device. Log '
                                    'in to sync it to your account.'
                              : 'Data is stored on this device. '
                                    'Cloud sync is not connected in '
                                    'this build.')
                        : '${authUser.email} · '
                              '${authUser.emailConfirmed ? 'Email verified' : 'Email not verified yet'}',
                  ),
                ),
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                if (authUser == null) ...[
                  ListTile(
                    leading: const Icon(Icons.login_outlined),
                    title: const Text('Log in'),
                    trailing: const ForwardChevron(),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    ),
                  ),
                  const Divider(
                    height: 1,
                    indent: 68,
                    endIndent: AppSpacing.lg,
                  ),
                  ListTile(
                    leading: const Icon(Icons.person_add_outlined),
                    title: const Text('Create account'),
                    trailing: const ForwardChevron(),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SignUpScreen()),
                    ),
                  ),
                ] else ...[
                  if (!authUser.emailConfirmed)
                    ListTile(
                      leading: const Icon(Icons.mark_email_unread_outlined),
                      title: const Text('Verify your email'),
                      trailing: const ForwardChevron(),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              VerifyEmailScreen(email: authUser.email),
                        ),
                      ),
                    ),
                  // Google-only accounts have no email/password
                  // credential to change (Ahmed, Phase 10 fix).
                  if (!authUser.isGoogleOnly) ...[
                    ListTile(
                      leading: const Icon(Icons.alternate_email_outlined),
                      title: const Text('Change email'),
                      trailing: const ForwardChevron(),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ChangeEmailScreen(),
                        ),
                      ),
                    ),
                    const Divider(
                      height: 1,
                      indent: 68,
                      endIndent: AppSpacing.lg,
                    ),
                    ListTile(
                      leading: const Icon(Icons.lock_outline),
                      title: const Text('Change password'),
                      trailing: const ForwardChevron(),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ChangePasswordScreen(),
                        ),
                      ),
                    ),
                    const Divider(
                      height: 1,
                      indent: 68,
                      endIndent: AppSpacing.lg,
                    ),
                  ],
                  ListTile(
                    leading: const Icon(Icons.logout_outlined),
                    title: const Text('Sign out'),
                    trailing: const ForwardChevron(),
                    onTap: () async {
                      final result = await ref
                          .read(authServiceProvider)
                          .signOut();
                      if (!context.mounted) return;
                      if (result is AuthInfo) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(result.message)));
                      } else if (result is AuthFailure) {
                        await showNotConnectedDialog(
                          context,
                          title: 'Something went wrong',
                          message: result.message,
                        );
                      }
                    },
                  ),
                ],
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                ListTile(
                  leading: const Icon(Icons.link_outlined),
                  title: const Text('Connected sign-in methods'),
                  subtitle: Text(
                    authUser == null
                        ? 'Google and email'
                        : authUser.hasGoogle
                        ? 'Google connected'
                        : 'Email connected · link Google',
                  ),
                  trailing: const ForwardChevron(),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const ConnectedMethodsScreen(),
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                ListTile(
                  leading: const Icon(Icons.workspace_premium_outlined),
                  title: const Text('Plans and Premium'),
                  subtitle: const Text('Free plan · prices to be announced'),
                  trailing: const ForwardChevron(),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const SubscriptionScreen(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Cloud sync (Phase 6A) ---------------------------------------
          SectionHeader(title: context.strings.cloudSync),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: _SyncStatusTile(signedIn: authUser != null),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Accounts -----------------------------------------------------
          SectionHeader(
            title: 'Accounts',
            actionLabel: 'Add',
            actionSemanticLabel: 'Add account',
            onAction: () => _showAccountSheet(context, ref),
          ),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: data.accounts.isEmpty
                ? const EmptyState(
                    compact: true,
                    icon: Icons.account_balance_wallet_outlined,
                    title: 'No accounts yet',
                    message:
                        'Add cash, bank, savings, or credit card accounts '
                        'to track balances.',
                  )
                : Column(
                    children: [
                      for (var i = 0; i < data.accounts.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: 1,
                            indent: 68,
                            endIndent: AppSpacing.lg,
                          ),
                        _accountTile(
                          context,
                          ref,
                          data: data,
                          account: data.accounts[i],
                          currency: currency,
                          controller: controller,
                        ),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Preferences --------------------------------------------------
          SectionHeader(title: context.strings.preferences),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.strings.appearance,
                  style: context.text.titleSmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'system', label: Text('System')),
                    ButtonSegment(value: 'light', label: Text('Light')),
                    ButtonSegment(value: 'dark', label: Text('Dark')),
                  ],
                  selected: {settings.appearance},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) => controller.updateSettings(
                    settings.copyWith(appearance: selection.first),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                // Phase 14 language: English / Roman Urdu / Urdu
                // script (RTL). Persisted + synced preference.
                Text(
                  context.strings.languageLabel,
                  style: context.text.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.strings.languageSubtitle,
                  style: context.text.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                SegmentedButton<String>(
                  key: const ValueKey('language_selector'),
                  segments: const [
                    ButtonSegment(value: 'en', label: Text('English')),
                    ButtonSegment(value: 'roman', label: Text('Roman Urdu')),
                    ButtonSegment(value: 'ur', label: Text('اردو')),
                  ],
                  selected: {settings.language},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) => controller.updateSettings(
                    settings.copyWith(language: selection.first),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                DropdownButtonFormField<String>(
                  initialValue: currency,
                  decoration: const InputDecoration(labelText: 'Currency'),
                  items: kCurrencies
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (value) {
                    if (value == null) return;
                    controller.updateSettings(
                      settings.copyWith(currencyCode: value),
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Starting balance'),
                  subtitle: Text(
                    'Money outside tracked accounts: '
                    '${Money.format(settings.startingBalanceMinor, currency)}',
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _showAmountSheet(
                    context,
                    title: 'Starting balance',
                    initialMinor: settings.startingBalanceMinor,
                    currency: currency,
                    onSave: (minor) => controller.updateSettings(
                      settings.copyWith(startingBalanceMinor: minor),
                    ),
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Safety buffer'),
                  subtitle: Text(
                    'Kept aside in available-to-spend: '
                    '${Money.format(settings.bufferMinor, currency)}',
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => _showAmountSheet(
                    context,
                    title: 'Safety buffer',
                    initialMinor: settings.bufferMinor,
                    currency: currency,
                    onSave: (minor) => controller.updateSettings(
                      settings.copyWith(bufferMinor: minor),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Notifications ------------------------------------------------
          SectionHeader(title: context.strings.notifications),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Upcoming bill reminders'),
                  value: settings.notifyBills,
                  onChanged: (value) => controller.updateSettings(
                    settings.copyWith(notifyBills: value),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Budget threshold alerts'),
                  value: settings.notifyBudgets,
                  onChanged: (value) => controller.updateSettings(
                    settings.copyWith(notifyBudgets: value),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Goal milestones'),
                  value: settings.notifyGoals,
                  onChanged: (value) => controller.updateSettings(
                    settings.copyWith(notifyGoals: value),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Udhar khata due reminders'),
                  subtitle: const Text(
                    'Jis date ko paise wapas karne hain, us se pehle yaad dilayenge',
                  ),
                  value: settings.notifyKhata,
                  onChanged: (value) => controller.updateSettings(
                    settings.copyWith(notifyKhata: value),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Committee qist reminders'),
                  subtitle: const Text(
                    'Qist aur apni bari se pehle yaad dilayenge',
                  ),
                  value: settings.notifyCommittee,
                  onChanged: (value) => controller.updateSettings(
                    settings.copyWith(notifyCommittee: value),
                  ),
                ),
                SwitchListTile(
                  title: const Text('Quiet hours'),
                  value: settings.quietHours,
                  onChanged: (value) => controller.updateSettings(
                    settings.copyWith(quietHours: value),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: Text(
                    'Reminders is phone par aayenge — bill due hone se '
                    'pehle aur udhar wapas karne ki date par. Pehli dafa '
                    'phone permission mangega; mana kar dein to kuch '
                    'nahi aayega, app phir bhi chalegi.',
                    style: context.text.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Data and privacy --------------------------------------------
          SectionHeader(title: context.strings.dataAndPrivacy),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Export my data'),
                  subtitle: const Text(
                    'Full JSON backup or transactions CSV, '
                    'shared as a file',
                  ),
                  trailing: const ForwardChevron(),
                  onTap: () => _showExportSheet(context, ref, data),
                ),
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                ListTile(
                  leading: const Icon(Icons.delete_sweep_outlined),
                  title: const Text('Trash (30 days)'),
                  subtitle: Text(
                    data.trash.isEmpty
                        ? 'Deleted cheezein 30 din tak yahan se wapas aa sakti hain'
                        : '${data.trash.length} deleted item(s) — restore kar sakte hain',
                  ),
                  trailing: const ForwardChevron(),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const TrashScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy and AI data use'),
                  trailing: const ForwardChevron(),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Help and support'),
                  trailing: const ForwardChevron(),
                  onTap: () => Navigator.of(
                    context,
                  ).push(MaterialPageRoute(builder: (_) => const HelpScreen())),
                ),
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                ListTile(
                  leading: Icon(
                    Icons.delete_outline,
                    color: context.negativeColor,
                  ),
                  title: Text(
                    authUser == null
                        ? 'Delete all my data'
                        : 'Delete data on this device',
                    style: TextStyle(color: context.negativeColor),
                  ),
                  subtitle: Text(
                    authUser == null
                        ? 'Permanently removes guest data from '
                              'this device'
                        : 'Clears this device only — cloud data '
                              'stays and downloads again on sync',
                  ),
                  onTap: () async {
                    final signedIn = authUser != null;
                    final confirmed = await showConfirmDialog(
                      context,
                      title: signedIn
                          ? 'Clear data on this device?'
                          : 'Delete all data on this device?',
                      message: signedIn
                          ? 'The copy on this device will be cleared '
                                'and downloaded again from your '
                                'account. Nothing is deleted from '
                                'the cloud.'
                          : 'Transactions, budgets, goals, bills, '
                                'khata and accounts stored locally '
                                'will be permanently removed. Guest '
                                'data has no cloud copy, so this '
                                'cannot be undone.',
                      confirmLabel: signedIn
                          ? 'Clear and re-download'
                          : 'Delete everything',
                      destructive: true,
                    );
                    if (!confirmed || !context.mounted) return;
                    if (signedIn) {
                      await ref
                          .read(syncCoordinatorProvider)
                          .wipeLocalDataAndRedownload();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Device copy cleared — cloud data '
                            'downloaded again',
                          ),
                        ),
                      );
                    } else {
                      controller.deleteAllData();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('All local data deleted')),
                      );
                    }
                  },
                ),
                if (authUser != null) ...[
                  const Divider(
                    height: 1,
                    indent: 68,
                    endIndent: AppSpacing.lg,
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.person_remove_outlined,
                      color: context.negativeColor,
                    ),
                    title: Text(
                      'Delete account',
                      style: TextStyle(color: context.negativeColor),
                    ),
                    subtitle: const Text(
                      'Permanently deletes your account and all '
                      'synced data from the server',
                    ),
                    trailing: const ForwardChevron(),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DeleteAccountScreen(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            AppConfig.appName,
            style: context.text.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  /// One account row (Phase 12): preset color/initials avatar,
  /// honest "Manual balance · not connected" subtitle for
  /// bank/wallet presets, and Cash locked always-ON (disabled
  /// switch + lock label; the controller enforces the same guard).
  Widget _accountTile(
    BuildContext context,
    WidgetRef ref, {
    required AppData data,
    required Account account,
    required String currency,
    required AppDataController controller,
  }) {
    final cash = isCashAccount(account);
    final preset = presetByKey(account.preset);
    final balance = Money.format(Calc.accountBalance(data, account), currency);
    final subtitle = StringBuffer('${account.type.label} · $balance');
    if (!cash && !account.includedInOverview) {
      subtitle.write(' · excluded from overview');
    }
    if (preset != null && preset.isManualProvider) {
      subtitle.write('\nManual balance · not connected');
    }
    return ListTile(
      leading: AccountPresetAvatar(account: account),
      title: Text(account.name),
      subtitle: Text(subtitle.toString()),
      trailing: cash
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 16,
                  color: context.secondaryText,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text('Always on', style: context.text.labelMedium),
                Switch(
                  key: const ValueKey('cash_always_on_switch'),
                  value: true,
                  // Disabled: Cash is always counted in the overview.
                  onChanged: null,
                ),
              ],
            )
          : Switch(
              key: ValueKey('account_overview_switch_${account.id}'),
              value: account.includedInOverview,
              onChanged: (value) => controller.updateAccount(
                account.copyWith(includedInOverview: value),
              ),
            ),
      onTap: () => _showAccountSheet(context, ref, existing: account),
    );
  }

  /// Phase 10 export: full JSON or transactions CSV as a real
  /// file via the native share sheet; clipboard fallback if the
  /// platform share fails. Works guest and signed-in.
  void _showExportSheet(BuildContext context, WidgetRef ref, AppData data) {
    final email = ref.read(authUserProvider).value?.email;
    Future<void> runExport(ExportKind kind) async {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      try {
        final fileName = await ref
            .read(dataExportServiceProvider)
            .exportAndShare(kind, data, accountEmail: email);
        messenger.showSnackBar(
          SnackBar(content: Text('Export ready: $fileName')),
        );
      } catch (_) {
        // Share sheet unavailable/failed: clipboard fallback so the
        // export is never a dead end.
        final content = buildExportContent(
          kind,
          data,
          exportedAt: DateTime.now(),
          accountEmail: email,
        );
        await Clipboard.setData(ClipboardData(text: content));
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'File sharing failed, so the export was copied '
              'to your clipboard instead.',
            ),
          ),
        );
      }
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          sheetBottomPadding(context),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Export my data', style: context.text.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Your records only — no passwords or keys. The file '
              'contains your financial data, so share it carefully.',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.data_object_outlined),
              title: const Text('Full backup (JSON)'),
              subtitle: const Text(
                'Accounts, transactions, budgets, goals, bills, '
                'Udhar Khata and preferences',
              ),
              onTap: () => runExport(ExportKind.json),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.table_chart_outlined),
              title: const Text('Transactions (CSV)'),
              subtitle: const Text('For spreadsheets'),
              onTap: () => runExport(ExportKind.csv),
            ),
          ],
        ),
      ),
    );
  }

  void _showAmountSheet(
    BuildContext context, {
    required String title,
    required int initialMinor,
    required String currency,
    required ValueChanged<int> onSave,
  }) {
    final controller = TextEditingController(
      text: Money.toInputText(initialMinor),
    );
    final initialText = controller.text;
    void saveEntry(BuildContext context) {
      final text = controller.text.trim();
      final minor = text == '0' ? 0 : Money.parseToMinor(text);
      if (minor == null) return;
      onSave(minor);
      Navigator.of(context).pop();
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (context) => FormSheetGuard(
        isDirty: () => controller.text != initialText,
        onSave: saveEntry,
        child: Padding(
          padding: EdgeInsets.only(bottom: sheetOuterBottomInset(context)),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              sheetBottomPadding(context),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SheetHeader(title: title),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: 'Amount',
                    prefixText: '$currency ',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () => saveEntry(context),
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Add/Edit account (Phase 12): preset picker first (grouped
  /// Wallets/Banks/Other), name prefilled from the preset but
  /// editable, opening balance typed manually — presets never
  /// connect to a bank/wallet. Cash edit has no preset picker, no
  /// delete, and its overview switch is locked always-ON.
  void _showAccountSheet(
    BuildContext context,
    WidgetRef ref, {
    Account? existing,
  }) {
    final data = ref.read(appDataProvider);
    final cash = existing != null && isCashAccount(existing);
    final nameController = TextEditingController(text: existing?.name ?? '');
    final balanceController = TextEditingController(
      text: existing == null
          ? ''
          : Money.toInputText(existing.openingBalanceMinor),
    );
    var type = existing?.type ?? AccountType.checking;
    var included = cash ? true : (existing?.includedInOverview ?? true);
    var presetKey = cash ? 'cash' : existing?.preset;
    // Name last auto-filled from a preset; a user-typed name is
    // never overwritten when they tap another preset chip.
    String? autoFilledName;
    final initialName = nameController.text;
    final initialBalance = balanceController.text;
    final initialType = type;
    final initialIncluded = included;
    final initialPresetKey = presetKey;
    bool isDirty() =>
        nameController.text != initialName ||
        balanceController.text != initialBalance ||
        type != initialType ||
        included != initialIncluded ||
        presetKey != initialPresetKey;
    void saveEntry(BuildContext context) {
      if (nameController.text.trim().isEmpty) return;
      final account = Account(
        id: existing?.id ?? newId(),
        name: nameController.text.trim(),
        type: cash ? AccountType.cash : type,
        openingBalanceMinor: Money.parseToMinor(balanceController.text) ?? 0,
        includedInOverview: cash ? true : included,
        // Stamp legacy Cash with its preset so the
        // always-ON guard survives a rename.
        preset: cash ? 'cash' : presetKey,
      );
      final notifier = ref.read(appDataProvider.notifier);
      if (existing == null) {
        notifier.addAccount(account);
      } else {
        notifier.updateAccount(account);
      }
      Navigator.of(context).pop();
    }

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (context) => FormSheetGuard(
        isDirty: isDirty,
        onSave: saveEntry,
        child: StatefulBuilder(
          builder: (context, setSheetState) {
            void selectPreset(AccountPreset preset) {
              setSheetState(() {
                presetKey = preset.key;
                type = preset.type;
                if (nameController.text.trim().isEmpty ||
                    nameController.text == autoFilledName) {
                  nameController.text = preset.displayName;
                  autoFilledName = preset.displayName;
                }
              });
            }

            Widget presetGroup(AccountPresetGroup group) {
              final presets = presetsInGroup(group);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(group.label, style: context.text.labelMedium),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final preset in presets)
                        ChoiceChip(
                          key: ValueKey('account_preset_${preset.key}'),
                          avatar: CircleAvatar(
                            backgroundColor: preset.color,
                            child: Text(
                              preset.initials,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: preset.initials.length >= 3 ? 7.5 : 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          label: Text(preset.displayName),
                          selected: presetKey == preset.key,
                          onSelected: (_) => selectPreset(preset),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              );
            }

            return Padding(
              padding: EdgeInsets.only(bottom: sheetOuterBottomInset(context)),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  sheetBottomPadding(context),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SheetHeader(
                      title: existing == null ? 'Add account' : 'Edit account',
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (cash) ...[
                      Row(
                        children: [
                          AccountPresetAvatar(account: existing),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              'Cash hamesha overview mein ON rehta hai — '
                              'ye delete ya off nahi hota.',
                              style: context.text.bodySmall,
                            ),
                          ),
                          Icon(
                            Icons.lock_outline,
                            size: 18,
                            color: context.secondaryText,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ] else ...[
                      presetGroup(AccountPresetGroup.wallets),
                      presetGroup(AccountPresetGroup.banks),
                      presetGroup(AccountPresetGroup.other),
                      Text(
                        'Balance aap khud likhenge — bank/wallet se '
                        'connect nahi hota (Version 2 mein dekhenge)',
                        style: context.text.bodySmall,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                    TextField(
                      controller: nameController,
                      decoration: const InputDecoration(
                        labelText: 'Account name',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DropdownButtonFormField<AccountType>(
                      initialValue: type,
                      decoration: const InputDecoration(labelText: 'Type'),
                      items: AccountType.values
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.label),
                            ),
                          )
                          .toList(),
                      // Cash type is fixed; other accounts can still
                      // switch e.g. a bank preset to Savings.
                      onChanged: cash
                          ? null
                          : (value) =>
                                setSheetState(() => type = value ?? type),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextField(
                      controller: balanceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Opening balance (manual)',
                        prefixText: '${data.settings.currencyCode} ',
                      ),
                    ),
                    SwitchListTile(
                      key: cash
                          ? const ValueKey('cash_always_on_sheet_switch')
                          : null,
                      contentPadding: EdgeInsets.zero,
                      secondary: cash
                          ? const Icon(Icons.lock_outline, size: 18)
                          : null,
                      title: Text(
                        cash
                            ? 'Include in overview — Always on'
                            : 'Include in overview',
                      ),
                      subtitle: Text(
                        cash
                            ? 'Cash hamesha total balance mein count hota hai'
                            : 'Counted in total balance and available-to-spend',
                      ),
                      value: cash ? true : included,
                      onChanged: cash
                          ? null
                          : (value) => setSheetState(() => included = value),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton(
                      onPressed: () => saveEntry(context),
                      child: const Text('Save account'),
                    ),
                    if (existing != null && !cash) ...[
                      const SizedBox(height: AppSpacing.sm),
                      OutlinedButton(
                        onPressed: () {
                          ref
                              .read(appDataProvider.notifier)
                              .deleteAccount(existing.id);
                          Navigator.of(context).pop();
                        },
                        child: const Text('Delete account'),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class ConnectedMethodsScreen extends ConsumerWidget {
  const ConnectedMethodsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUser = ref.watch(authUserProvider).value;
    final auth = ref.read(authServiceProvider);
    Future<void> notConnected(String provider) => showNotConnectedDialog(
      context,
      title: '$provider not connected yet',
      message:
          'This sign-in method arrives in a later phase. Google '
          'and email already link to one account without '
          'duplicate profiles.',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Connected sign-in methods')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                ListTile(
                  leading: const SizedBox(
                    width: 40,
                    child: Center(child: GoogleLogo(size: 24)),
                  ),
                  title: const Text('Google'),
                  subtitle: Text(
                    authUser?.hasGoogle == true
                        ? 'Connected · ${authUser!.email}'
                        : authUser != null
                        ? 'Link Google to this account'
                        : auth.isConnected
                        ? 'Available — log in with Google'
                        : 'Not connected',
                  ),
                  trailing: authUser?.hasGoogle == true
                      ? ((authUser!.providers.length > 1)
                            ? TextButton(
                                onPressed: () async {
                                  final result = await auth.unlinkGoogle();
                                  if (!context.mounted) return;
                                  if (result is AuthInfo) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(result.message)),
                                    );
                                  } else if (result is AuthFailure) {
                                    await showNotConnectedDialog(
                                      context,
                                      title: 'Something went wrong',
                                      message: result.message,
                                    );
                                  }
                                },
                                child: const Text('Disconnect'),
                              )
                            : const Icon(Icons.check_circle_outline))
                      : TextButton(
                          onPressed: () async {
                            if (!auth.isConnected) {
                              await notConnected('Google sign-in');
                              return;
                            }
                            final result = authUser != null
                                ? await auth.linkGoogle()
                                : await auth.signInWithGoogle();
                            if (!context.mounted) return;
                            if (result is AuthSuccess) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Google connected'),
                                ),
                              );
                            } else if (result is AuthCancelled) {
                              return;
                            } else if (result is AuthNotConnected) {
                              await notConnected('Google sign-in');
                            } else if (result is AuthFailure) {
                              await showNotConnectedDialog(
                                context,
                                title: 'Something went wrong',
                                message: result.message,
                              );
                            }
                          },
                          child: const Text('Connect'),
                        ),
                ),
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('Email and password'),
                  subtitle: Text(
                    authUser == null
                        ? (auth.isConnected
                              ? 'Available — log in or create account'
                              : 'Not connected')
                        : authUser.isGoogleOnly
                        ? 'Not set up — you sign in with Google'
                        : 'Connected · ${authUser.email}',
                  ),
                  trailing: authUser != null
                      ? (authUser.isGoogleOnly
                            ? const SizedBox.shrink()
                            : const Icon(Icons.check_circle_outline))
                      : TextButton(
                          onPressed: () => auth.isConnected
                              ? Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                )
                              : notConnected('Email sign-in'),
                          child: const Text('Connect'),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton(
            onPressed: () async {
              final result = await auth.signOut();
              if (!context.mounted) return;
              if (result is AuthNotConnected) {
                await showNotConnectedDialog(
                  context,
                  title: 'Sign-out not connected yet',
                  message: result.message,
                );
              } else if (result is AuthInfo) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(result.message)));
                Navigator.of(context).pop();
              } else if (result is AuthFailure) {
                await showNotConnectedDialog(
                  context,
                  title: 'Something went wrong',
                  message: result.message,
                );
              }
            },
            child: const Text('Sign out'),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: context.negativeColor,
            ),
            onPressed: () async {
              if (authUser == null) {
                await showNotConnectedDialog(
                  context,
                  title: 'No account to delete',
                  message:
                      'You are in guest mode. Guest data can be '
                      'deleted from Profile → Delete all my data.',
                );
                return;
              }
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DeleteAccountScreen()),
              );
            },
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
  }
}

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget section(String title, String body) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: context.text.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          Text(body, style: context.text.bodyMedium),
        ],
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy and AI data use')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                section(
                  'What is stored, and where',
                  'Guest mode: everything stays on this device. '
                      'Signed in: your accounts, transactions, '
                      'categories, budgets, goals, bills, Udhar '
                      'Khata and preferences sync to your own '
                      'Supabase account, protected by row-level '
                      'security so only your account can read them. '
                      'There is no bank connection. Passwords are '
                      'handled only by Supabase Auth and are never '
                      'stored or logged by the app.',
                ),
                section(
                  'AI and Gemini',
                  'The AI assistant is not a financial adviser; '
                      'it only helps you understand your own '
                      'records. When Gemini is connected, a compact '
                      'summary of your balances, totals, budgets, '
                      'goals, bills, Udhar Khata balances and recent '
                      'transactions is sent to Google to answer or '
                      'to parse a quick-add message — never your '
                      'email, date of birth, passwords, or '
                      'transaction notes. On Google\'s free tier, '
                      'content may be used to improve their '
                      'products; without a Gemini key, answers are '
                      'calculated on-device. Sending a chat message '
                      'adds the entry immediately, with Undo/Edit '
                      'on the confirmation card. Voice input uses '
                      'the microphone only when you tap Speak.',
                ),
                section(
                  'Your controls',
                  'Export: Profile → Export my data downloads a '
                      'full JSON backup or a transactions CSV as a '
                      'file you can keep or share.\n\n'
                      'Delete on this device: Profile → Delete '
                      'data on this device wipes the local copy '
                      'only; signed-in cloud data stays and will '
                      'sync back.\n\n'
                      'Delete account: Profile → Delete account '
                      'permanently deletes your account and all '
                      'synced data from the server and clears this '
                      'account from the device. It cannot be '
                      'undone, so export first if you want a copy.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Help and support')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Getting started', style: context.text.titleMedium),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  '1. On Home, add income and expenses with the + '
                  'button.\n'
                  '2. Tap the AI button above + to add by voice or '
                  'typing ("Ahmed se 5000 udhar liye") or to ask '
                  'where your money went.\n'
                  '3. Set budgets, goals, bills and Udhar Khata '
                  'in Plan.\n'
                  '4. Export a backup or delete your account from '
                  'Profile → Data and privacy.\n\n'
                  'Transfers between your own accounts never count as '
                  'spending, refunds reduce spending, and pending '
                  'transactions are excluded until posted.\n\n'
                  'Support contact details will be added before public '
                  'release.',
                  style: context.text.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Subtle sync status (Phase 6A): state, last synced time, pending
/// count, and a manual Sync now. Errors show their real cause.
class _SyncStatusTile extends ConsumerWidget {
  const _SyncStatusTile({required this.signedIn});
  final bool signedIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(syncStatusProvider);
    final (icon, title, subtitle) = switch (status.state) {
      SyncState.guest => (
        Icons.cloud_off_outlined,
        'On this device only',
        signedIn
            ? 'Preparing sync…'
            : 'Log in to back up accounts and transactions '
                  'to your account.',
      ),
      SyncState.notConnected => (
        Icons.cloud_off_outlined,
        'Cloud sync not connected',
        'This build has no backend configuration.',
      ),
      SyncState.syncing => (
        Icons.sync_outlined,
        'Syncing…',
        'Accounts, transactions and preferences.',
      ),
      SyncState.synced => (
        Icons.cloud_done_outlined,
        'Synced',
        status.lastSyncedAt == null
            ? 'Accounts, transactions and preferences are backed up.'
            : 'Last synced ${_timeLabel(status.lastSyncedAt!)}'
                  '${status.pendingCount > 0 ? ' · ${status.pendingCount} pending' : ''}',
      ),
      SyncState.partial => (
        Icons.cloud_done_outlined,
        'Synced — one step left',
        status.message ??
            'Apply migrations 09+10 in Supabase to sync budgets, '
                'goals, bills and Udhar Khata.',
      ),
      SyncState.offline => (
        Icons.cloud_off_outlined,
        'Offline — will sync later',
        status.message ??
            'Changes are saved on this device and will sync '
                'when you are back online.',
      ),
      SyncState.error => (
        Icons.cloud_off_outlined,
        'Sync needs attention',
        status.message ?? 'Your data is safe on this device.',
      ),
    };
    return ListTile(
      leading: CircleAvatar(
        radius: 19,
        backgroundColor: context.scheme.surfaceContainerHighest,
        child: Icon(icon, size: 19, color: context.secondaryText),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: signedIn && status.state != SyncState.syncing
          ? TextButton(
              onPressed: () => ref.read(syncCoordinatorProvider).syncNow(),
              child: const Text('Sync now'),
            )
          : null,
    );
  }

  String _timeLabel(DateTime time) {
    final now = DateTime.now();
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    final sameDay =
        time.year == now.year && time.month == now.month && time.day == now.day;
    return sameDay ? 'today $hh:$mm' : '${time.day}/${time.month} $hh:$mm';
  }
}

/// 30-day trash (Phase 13): restore deleted transactions, khata
/// entries, budgets, goals, bills and committees.
class TrashScreen extends ConsumerWidget {
  const TrashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final cutoff = DateTime.now().subtract(const Duration(days: 30));
    final items = data.trash.where((e) => e.deletedAt.isAfter(cutoff)).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Trash (30 days)')),
      body: items.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Text(
                  'Trash khaali hai. Delete ki hui cheezein 30 din tak '
                  'yahan rehti hain, phir khud saaf ho jati hain.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                SectionCard(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0)
                          const Divider(
                            height: 1,
                            indent: AppSpacing.lg,
                            endIndent: AppSpacing.lg,
                          ),
                        ListTile(
                          title: Text(
                            items[i].title.isEmpty
                                ? items[i].kind
                                : items[i].title,
                          ),
                          subtitle: Text(
                            '${items[i].kind} · deleted ${formatDate(items[i].deletedAt)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () {
                                  ref
                                      .read(appDataProvider.notifier)
                                      .restoreTrash(items[i].id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Restore kar diya ✅'),
                                    ),
                                  );
                                },
                                child: const Text('Restore'),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_forever_outlined),
                                tooltip: 'Delete forever',
                                onPressed: () => ref
                                    .read(appDataProvider.notifier)
                                    .deleteTrashItem(items[i].id),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
