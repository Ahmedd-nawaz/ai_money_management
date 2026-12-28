// ignore_for_file: prefer_interpolation_to_compose_strings
import 'package:material_ui/material_ui.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../shared/skeleton.dart';
import '../../shared/widgets.dart';
import '../khata/commitment_due.dart';
import '../khata/khata_screens.dart';
import '../plan/committee_zakat_screens.dart';
import '../plan/plan_screen.dart';
import '../profile/profile_screen.dart';

/// Phase 14 hamburger menu (Ahmed): Udhar Khata, Committee/BC and
/// Zakat Calculator live here; Plan keeps only budgets, savings
/// goals, bills & recurring and cash flow. Calm grouped list, one
/// accent touch, no generic drawer slop.
class AppMenuDrawer extends StatelessWidget {
  const AppMenuDrawer({super.key, required this.onOpenProfile});

  /// Switches the shell to the Profile tab (settings/language).
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    void push(Widget screen) {
      Navigator.of(context).pop(); // close drawer
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    }

    return Drawer(
      backgroundColor: context.scheme.surface,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: context.accent,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    Icons.account_balance_wallet_outlined,
                    color: context.scheme.onPrimary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('AI Money Management'),
                        style: context.text.titleSmall,
                      ),
                      Text(s.menuSubtitle, style: context.text.bodySmall),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            _MenuItem(
              icon: Icons.track_changes_outlined,
              title: s.plan,
              subtitle: s.tr('Budgets, goals, bills and cash flow'),
              onTap: () => push(const PlanScreen(pushed: true)),
            ),
            _MenuItem(
              icon: Icons.menu_book_outlined,
              title: s.udharKhata,
              subtitle: tr('Dene / lene ka hisaab'),
              onTap: () => push(const KhataScreen()),
            ),
            _MenuItem(
              icon: Icons.groups_outlined,
              title: s.committee,
              subtitle: tr('Qistein, pot aur apni bari'),
              onTap: () => push(const CommitteeScreen()),
            ),
            _MenuItem(
              icon: Icons.volunteer_activism_outlined,
              title: s.zakatCalculator,
              subtitle: tr('Nisab par 2.5% hisaab'),
              onTap: () => push(const ZakatScreen()),
            ),
            const Divider(height: AppSpacing.xl),
            _MenuItem(
              icon: Icons.delete_outline,
              title: s.trash,
              subtitle: tr('Delete ki hui entries wapas'),
              onTap: () => push(const TrashScreen()),
            ),
            _MenuItem(
              icon: Icons.settings_outlined,
              title: s.settings,
              subtitle: s.languageLabel,
              onTap: () {
                Navigator.of(context).pop();
                onOpenProfile();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      minTileHeight: 56,
      leading: CircleAvatar(
        radius: 19,
        backgroundColor: context.scheme.surfaceContainerHighest,
        child: Icon(icon, size: 19, color: context.secondaryText),
      ),
      title: Text(title, style: context.text.bodyLarge),
      subtitle: Text(subtitle, style: context.text.bodySmall),
      trailing: const ForwardChevron(),
      onTap: onTap,
    );
  }
}

/// Phase 16 header (Ahmed): Home shows the app name BOLD;
/// other tabs show the TAB name, slightly smaller, not the app
/// name. Hamburger fixed at the start on every tab. RTL-safe.
class AppHeaderBar extends StatelessWidget implements PreferredSizeWidget {
  const AppHeaderBar({
    super.key,
    required this.onOpenMenu,
    required this.tabLabel,
    this.showAppName = false,
  });

  final VoidCallback onOpenMenu;
  final String tabLabel;
  final bool showAppName;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: MenuButton(onPressed: onOpenMenu),
      titleSpacing: 0,
      title: Text(
        showAppName ? 'AI Money Management' : tabLabel,
        key: const ValueKey('app_header_name'),
        style: showAppName
            ? context.text.titleLarge?.copyWith(fontWeight: FontWeight.w700)
            : context.text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Menu button for tab AppBars / Home header. Opens the shell
/// drawer via the callback (nested Scaffolds cannot find it).
class MenuButton extends StatelessWidget {
  const MenuButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const ValueKey('app_menu_button'),
      icon: const Icon(Icons.menu),
      tooltip: context.strings.menu,
      onPressed: onPressed,
    );
  }
}

/// Udhar Khata as its own screen (moved out of Plan, Phase 14).
class KhataScreen extends StatelessWidget {
  const KhataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.strings.udharKhata)),
      body: FirstSyncSkeletonGate(
        isEmpty: (d) => d.khataPeople.isEmpty,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: const [DueCommitmentsBanner(), KhataSection()],
        ),
      ),
    );
  }
}

/// Committee/BC as its own screen (moved out of Plan, Phase 14).
class CommitteeScreen extends StatelessWidget {
  const CommitteeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.strings.committee)),
      body: FirstSyncSkeletonGate(
        isEmpty: (d) => d.committees.isEmpty,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: const [CommitteeSection()],
        ),
      ),
    );
  }
}
