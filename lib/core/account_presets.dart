/// Manual account presets (Phase 12).
///
/// A preset is only a label, a type, a generic color and initials so
/// a wallet/bank account is recognizable at a glance. Nothing here
/// connects to any bank or wallet — there is no public consumer API
/// for Easypaisa/JazzCash/Pakistani banks, so balances are always
/// typed by the user ("Manual balance · not connected" in the UI).
/// Colors are brand-ish generic tones chosen for distinction and
/// white-initials contrast; no logos or brand artwork are copied.
library;

import 'package:material_ui/material_ui.dart';

import 'models.dart';

/// Picker grouping in the Add/Edit account sheet.
enum AccountPresetGroup { cash, wallets, banks, other }

extension AccountPresetGroupLabel on AccountPresetGroup {
  String get label => switch (this) {
    AccountPresetGroup.cash => 'Cash',
    AccountPresetGroup.wallets => 'Wallets',
    AccountPresetGroup.banks => 'Banks',
    AccountPresetGroup.other => 'Other',
  };
}

class AccountPreset {
  const AccountPreset({
    required this.key,
    required this.displayName,
    required this.type,
    required this.color,
    required this.initials,
    required this.group,
  });

  /// Stable key stored on [Account.preset] (e.g. 'easypaisa').
  final String key;
  final String displayName;
  final AccountType type;

  /// Generic distinct color for the avatar disc. Initials are drawn
  /// in white on it, so every color here is dark enough for that.
  final Color color;
  final String initials;
  final AccountPresetGroup group;

  /// True for bank/wallet presets whose balance is typed manually
  /// and never synced from the provider (honest UI subtitle).
  bool get isManualProvider => group != AccountPresetGroup.cash;
}

/// All presets, in picker order. Cash first (it always exists and is
/// always ON); the Add sheet offers wallets/banks/other because a
/// second Cash account is never needed.
const List<AccountPreset> kAccountPresets = [
  AccountPreset(
    key: 'cash',
    displayName: 'Cash',
    type: AccountType.cash,
    color: Color(0xFF2E7D5B),
    initials: 'Rs',
    group: AccountPresetGroup.cash,
  ),
  // Wallets ---------------------------------------------------------
  AccountPreset(
    key: 'easypaisa',
    displayName: 'Easypaisa',
    type: AccountType.wallet,
    color: Color(0xFF1E8A49),
    initials: 'EP',
    group: AccountPresetGroup.wallets,
  ),
  AccountPreset(
    key: 'jazzcash',
    displayName: 'JazzCash',
    type: AccountType.wallet,
    color: Color(0xFFA4133C),
    initials: 'JC',
    group: AccountPresetGroup.wallets,
  ),
  AccountPreset(
    key: 'raast',
    displayName: 'Raast',
    type: AccountType.wallet,
    color: Color(0xFF0F766E),
    initials: 'Ra',
    group: AccountPresetGroup.wallets,
  ),
  AccountPreset(
    key: 'sadapay',
    displayName: 'SadaPay',
    type: AccountType.wallet,
    color: Color(0xFF6D28D9),
    initials: 'SP',
    group: AccountPresetGroup.wallets,
  ),
  AccountPreset(
    key: 'nayapay',
    displayName: 'NayaPay',
    type: AccountType.wallet,
    color: Color(0xFFC2410C),
    initials: 'NP',
    group: AccountPresetGroup.wallets,
  ),
  // Banks -----------------------------------------------------------
  AccountPreset(
    key: 'hbl',
    displayName: 'HBL',
    type: AccountType.checking,
    color: Color(0xFF14532D),
    initials: 'HBL',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'meezan',
    displayName: 'Meezan Bank',
    type: AccountType.checking,
    color: Color(0xFF0E7490),
    initials: 'MB',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'ubl',
    displayName: 'UBL',
    type: AccountType.checking,
    color: Color(0xFF1D4ED8),
    initials: 'UBL',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'mcb',
    displayName: 'MCB',
    type: AccountType.checking,
    color: Color(0xFF365314),
    initials: 'MCB',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'allied',
    displayName: 'Allied Bank',
    type: AccountType.checking,
    color: Color(0xFF9A3412),
    initials: 'AB',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'alfalah',
    displayName: 'Bank Alfalah',
    type: AccountType.checking,
    color: Color(0xFFB91C1C),
    initials: 'BA',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'faysal',
    displayName: 'Faysal Bank',
    type: AccountType.checking,
    color: Color(0xFF4338CA),
    initials: 'FB',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'habibmetro',
    displayName: 'HabibMetro',
    type: AccountType.checking,
    color: Color(0xFF0F4C81),
    initials: 'HM',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'askari',
    displayName: 'Askari Bank',
    type: AccountType.checking,
    color: Color(0xFF7C2D12),
    initials: 'AK',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'bankislami',
    displayName: 'BankIslami',
    type: AccountType.checking,
    color: Color(0xFF166534),
    initials: 'BI',
    group: AccountPresetGroup.banks,
  ),
  AccountPreset(
    key: 'standard_chartered',
    displayName: 'Standard Chartered',
    type: AccountType.checking,
    color: Color(0xFF0369A1),
    initials: 'SC',
    group: AccountPresetGroup.banks,
  ),
  // Other -----------------------------------------------------------
  AccountPreset(
    key: 'other_bank',
    displayName: 'Other bank',
    type: AccountType.checking,
    color: Color(0xFF475569),
    initials: 'B',
    group: AccountPresetGroup.other,
  ),
  AccountPreset(
    key: 'other_wallet',
    displayName: 'Other wallet',
    type: AccountType.wallet,
    color: Color(0xFF86198F),
    initials: 'W',
    group: AccountPresetGroup.other,
  ),
  AccountPreset(
    key: 'other_savings',
    displayName: 'Savings account',
    type: AccountType.savings,
    color: Color(0xFF854D0E),
    initials: 'S',
    group: AccountPresetGroup.other,
  ),
];

/// Preset for a stored [Account.preset] key, or null for legacy /
/// custom accounts and unknown keys (they keep working with a
/// fallback avatar).
AccountPreset? presetByKey(String? key) {
  if (key == null) return null;
  for (final preset in kAccountPresets) {
    if (preset.key == key) return preset;
  }
  return null;
}

List<AccountPreset> presetsInGroup(AccountPresetGroup group) => [
  for (final preset in kAccountPresets)
    if (preset.group == group) preset,
];

/// The always-ON Cash account. Mirrors the controller guard in
/// app_state.dart exactly: the preset key, or a legacy pre-Phase-12
/// cash account still named 'Cash'. UI uses this to disable the
/// overview switch and hide delete; the controller enforces it too.
bool isCashAccount(Account account) =>
    account.preset == 'cash' ||
    (account.type == AccountType.cash && account.name == 'Cash');

/// Fallback initials for an account without a preset: first letters
/// of the first two words, uppercased ('Meri bachat' -> 'MB').
String accountInitials(String name) {
  final words = name.trim().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return '?';
  if (words.length == 1) {
    final word = words.first;
    return (word.length >= 2 ? word.substring(0, 2) : word).toUpperCase();
  }
  return (words[0][0] + words[1][0]).toUpperCase();
}

/// Generic fallback colors for preset-less accounts, picked
/// deterministically from the name so an account keeps its color.
const List<Color> _fallbackColors = [
  Color(0xFF475569),
  Color(0xFF0F766E),
  Color(0xFF7C3AED),
  Color(0xFFB45309),
  Color(0xFF1D4ED8),
  Color(0xFFBE185D),
];

Color fallbackAccountColor(String name) {
  var hash = 0;
  for (final unit in name.trim().toLowerCase().codeUnits) {
    hash = (hash * 31 + unit) & 0x7fffffff;
  }
  return _fallbackColors[hash % _fallbackColors.length];
}

/// Avatar disc for an account: preset color + initials when the
/// account has a preset, otherwise a deterministic generic color
/// with initials from the account name.
class AccountPresetAvatar extends StatelessWidget {
  const AccountPresetAvatar({
    super.key,
    required this.account,
    this.radius = 19,
  });

  final Account account;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final preset = presetByKey(account.preset);
    final color = preset?.color ?? fallbackAccountColor(account.name);
    final initials = preset?.initials ?? accountInitials(account.name);
    return CircleAvatar(
      radius: radius,
      backgroundColor: color,
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontSize: initials.length >= 3 ? radius * 0.58 : radius * 0.72,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}
