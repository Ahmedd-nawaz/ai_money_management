import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/config/app_config.dart';
import '../../app/theme.dart';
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

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appDataProvider);
    final settings = data.settings;
    final currency = settings.currencyCode;
    final controller = ref.read(appDataProvider.notifier);
    final authUser = ref.watch(authUserProvider).value;
    final authConnected = ref.watch(authServiceProvider).isConnected;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.fabClearance,
        ),
        children: [
          // Account ------------------------------------------------------
          const SectionHeader(title: 'Account'),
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
                    trailing: const Icon(Icons.chevron_right),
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
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const SignUpScreen()),
                    ),
                  ),
                ] else ...[
                  if (!authUser.emailConfirmed)
                    ListTile(
                      leading: const Icon(Icons.mark_email_unread_outlined),
                      title: const Text('Verify your email'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              VerifyEmailScreen(email: authUser.email),
                        ),
                      ),
                    ),
                  ListTile(
                    leading: const Icon(Icons.alternate_email_outlined),
                    title: const Text('Change email'),
                    trailing: const Icon(Icons.chevron_right),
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
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ResetPasswordScreen(),
                      ),
                    ),
                  ),
                  const Divider(
                    height: 1,
                    indent: 68,
                    endIndent: AppSpacing.lg,
                  ),
                  ListTile(
                    leading: const Icon(Icons.logout_outlined),
                    title: const Text('Sign out'),
                    trailing: const Icon(Icons.chevron_right),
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
                  trailing: const Icon(Icons.chevron_right),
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
                  trailing: const Icon(Icons.chevron_right),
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
          const SectionHeader(title: 'Cloud sync'),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: _SyncStatusTile(signedIn: authUser != null),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Accounts -----------------------------------------------------
          SectionHeader(
            title: 'Accounts',
            actionLabel: 'Add',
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
                        ListTile(
                          leading: CircleAvatar(
                            radius: 19,
                            backgroundColor:
                                context.scheme.surfaceContainerHighest,
                            child: Icon(
                              accountIcon(data.accounts[i].type),
                              size: 19,
                              color: context.secondaryText,
                            ),
                          ),
                          title: Text(data.accounts[i].name),
                          subtitle: Text(
                            '${data.accounts[i].type.label} · '
                            '${Money.format(Calc.accountBalance(data, data.accounts[i]), currency)}'
                            '${data.accounts[i].includedInOverview ? '' : ' · excluded from overview'}',
                          ),
                          trailing: Switch(
                            value: data.accounts[i].includedInOverview,
                            onChanged: (value) => controller.updateAccount(
                              data.accounts[i].copyWith(
                                includedInOverview: value,
                              ),
                            ),
                          ),
                          onTap: () => _showAccountSheet(
                            context,
                            ref,
                            existing: data.accounts[i],
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Preferences --------------------------------------------------
          const SectionHeader(title: 'Preferences'),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Appearance', style: context.text.titleSmall),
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
          const SectionHeader(title: 'Notifications'),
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
                    'Preferences are saved now. Notification delivery is '
                    'not connected yet in this Phase 0 build, so nothing '
                    'will be sent until that phase launches.',
                    style: context.text.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Data and privacy --------------------------------------------
          const SectionHeader(title: 'Data and privacy'),
          SectionCard(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Export transactions (CSV)'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _showCsvExport(context, data),
                ),
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('Privacy and AI data use'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                  ),
                ),
                const Divider(height: 1, indent: 68, endIndent: AppSpacing.lg),
                ListTile(
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Help and support'),
                  trailing: const Icon(Icons.chevron_right),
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
                    'Delete all my data',
                    style: TextStyle(color: context.negativeColor),
                  ),
                  onTap: () async {
                    final confirmed = await showConfirmDialog(
                      context,
                      title: 'Delete all data on this device?',
                      message:
                          'Transactions, budgets, goals, bills, and '
                          'accounts stored locally will be permanently '
                          'removed. This cannot be undone.',
                      confirmLabel: 'Delete everything',
                      destructive: true,
                    );
                    if (!confirmed || !context.mounted) return;
                    controller.deleteAllData();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('All local data deleted')),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            '${AppConfig.appName} · local-first build',
            style: context.text.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showCsvExport(BuildContext context, AppData data) {
    final csv = Calc.transactionsCsv(data);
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
            Text('Export transactions', style: context.text.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Copy the CSV below and paste it into a spreadsheet or '
              'save it as a .csv file. Native file sharing arrives '
              'with a later phase.',
              style: context.text.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            Container(
              constraints: const BoxConstraints(maxHeight: 260),
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: context.scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: context.borderColor),
              ),
              child: SingleChildScrollView(
                child: SelectableText(
                  csv,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: csv));
                if (!context.mounted) return;
                final messenger = ScaffoldMessenger.of(context);
                Navigator.of(context).pop();
                messenger.showSnackBar(
                  const SnackBar(content: Text('CSV copied to clipboard')),
                );
              },
              icon: const Icon(Icons.copy_outlined),
              label: const Text('Copy CSV'),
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (context) => FormSheetGuard(
        isDirty: () => controller.text != initialText,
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
                  onPressed: () {
                    final text = controller.text.trim();
                    final minor = text == '0' ? 0 : Money.parseToMinor(text);
                    if (minor == null) return;
                    onSave(minor);
                    Navigator.of(context).pop();
                  },
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showAccountSheet(
    BuildContext context,
    WidgetRef ref, {
    Account? existing,
  }) {
    final data = ref.read(appDataProvider);
    final nameController = TextEditingController(text: existing?.name ?? '');
    final balanceController = TextEditingController(
      text: existing == null
          ? ''
          : Money.toInputText(existing.openingBalanceMinor),
    );
    var type = existing?.type ?? AccountType.checking;
    var included = existing?.includedInOverview ?? true;
    final initialName = nameController.text;
    final initialBalance = balanceController.text;
    final initialType = type;
    final initialIncluded = included;
    bool isDirty() =>
        nameController.text != initialName ||
        balanceController.text != initialBalance ||
        type != initialType ||
        included != initialIncluded;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: false,
      enableDrag: false,
      builder: (context) => FormSheetGuard(
        isDirty: isDirty,
        child: StatefulBuilder(
          builder: (context, setSheetState) => Padding(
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
                          (t) =>
                              DropdownMenuItem(value: t, child: Text(t.label)),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setSheetState(() => type = value ?? type),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: balanceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Opening balance',
                      prefixText: '${data.settings.currencyCode} ',
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Include in overview'),
                    subtitle: const Text(
                      'Counted in total balance and available-to-spend',
                    ),
                    value: included,
                    onChanged: (value) => setSheetState(() => included = value),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  FilledButton(
                    onPressed: () {
                      if (nameController.text.trim().isEmpty) return;
                      final account = Account(
                        id: existing?.id ?? newId(),
                        name: nameController.text.trim(),
                        type: type,
                        openingBalanceMinor:
                            Money.parseToMinor(balanceController.text) ?? 0,
                        includedInOverview: included,
                      );
                      final notifier = ref.read(appDataProvider.notifier);
                      if (existing == null) {
                        notifier.addAccount(account);
                      } else {
                        notifier.updateAccount(account);
                      }
                      Navigator.of(context).pop();
                    },
                    child: const Text('Save account'),
                  ),
                  if (existing != null) ...[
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
          ),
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
                    authUser != null
                        ? 'Connected · ${authUser.email}'
                        : (auth.isConnected
                              ? 'Available — log in or create account'
                              : 'Not connected'),
                  ),
                  trailing: authUser != null
                      ? const Icon(Icons.check_circle_outline)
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
              final confirmed = await showConfirmDialog(
                context,
                title: 'Delete account?',
                message:
                    'When accounts launch, this will delete your '
                    'account and synced financial data after '
                    'confirmation. Local data can be deleted now from '
                    'Profile → Delete all my data.',
                confirmLabel: 'Continue',
                destructive: true,
              );
              if (!confirmed || !context.mounted) return;
              final result = await auth.deleteAccount();
              if (!context.mounted) return;
              if (result is AuthNotConnected) {
                await showNotConnectedDialog(
                  context,
                  title: 'Account deletion not connected yet',
                  message: result.message,
                );
              } else if (result is AuthFailure) {
                await showNotConnectedDialog(
                  context,
                  title: 'Account deletion not available yet',
                  message: result.message,
                );
              }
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
    return Scaffold(
      appBar: AppBar(title: const Text('Privacy and AI data use')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your data in this build',
                  style: context.text.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Your transactions, budgets, goals, bills, and '
                  'accounts are stored on this device and, when you '
                  'are signed in, synced to your own Supabase '
                  'account. There is no bank connection.\n\n'
                  'The AI assistant is not a financial adviser; it '
                  'only helps you understand your own records. When '
                  'Gemini is connected, a compact summary of your '
                  'balances, totals, budgets, goals, bills and '
                  'recent transactions is sent to Google to answer '
                  '— never your email, date of birth, passwords, or '
                  'transaction notes. Without a Gemini key, answers '
                  'are calculated on-device. AI quick-add always '
                  'shows a preview before saving and can be undone.\n\n'
                  'Voice quick-add uses the microphone only when '
                  'you tap Speak.',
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
                  '1. Add income and expenses with the + button.\n'
                  '2. Set budgets and goals in Plan.\n'
                  '3. Add recurring bills so Home can plan around them.\n'
                  '4. Ask the AI assistant in Insights where your money '
                  'went — answers show their evidence.\n\n'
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
