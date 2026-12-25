import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_state.dart';
import '../features/activity/activity_screen.dart';
import '../features/auth/auth_screens.dart';
import '../features/home/home_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/transactions/add_transaction_sheet.dart';
import 'config/app_config.dart';
import 'theme.dart';

class MoneyApp extends ConsumerWidget {
  const MoneyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(
      appDataProvider.select((d) => d.settings.appearance),
    );
    final themeMode = switch (appearance) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: themeMode,
      home: const _Root(),
    );
  }
}

class _Root extends ConsumerStatefulWidget {
  const _Root();

  @override
  ConsumerState<_Root> createState() => _RootState();
}

class _RootState extends ConsumerState<_Root> {
  bool _enteredApp = false;

  @override
  Widget build(BuildContext context) {
    final onboarded = ref.watch(
      appDataProvider.select((d) => d.settings.onboarded),
    );
    if (!onboarded && !_enteredApp) {
      return WelcomeScreen(
        onContinueAsGuest: () => setState(() => _enteredApp = true),
      );
    }
    return const AppShell();
  }
}

/// Main shell.
///
/// Bottom navigation has EXACTLY five destinations: Home, Activity,
/// Plan, Insights, Profile. The Add Transaction button is NOT a
/// navigation item — it is a separate centered floating action button
/// overlapping the tab bar's top edge.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  void _openTab(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final screens = <Widget>[
      HomeScreen(onOpenTab: _openTab),
      const ActivityScreen(),
      const PlanScreen(),
      const InsightsScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: AnimatedSwitcher(
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        child: KeyedSubtree(key: ValueKey(_index), child: screens[_index]),
      ),
      floatingActionButton: _AddFab(
        onPressed: () => showAddTransactionSheet(context),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _BottomNav(index: _index, onChanged: _openTab),
    );
  }
}

/// Separate centered circular FAB (not a navigation destination).
class _AddFab extends StatelessWidget {
  const _AddFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Add transaction',
      child: Material(
        color: context.accent,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(Icons.add, size: 28, color: context.scheme.onPrimary),
          ),
        ),
      ),
    );
  }
}

class _NavDestination {
  const _NavDestination(this.icon, this.label);
  final IconData icon;
  final String label;
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onChanged});

  final int index;
  final ValueChanged<int> onChanged;

  static const List<_NavDestination> _destinations = [
    _NavDestination(Icons.home_outlined, 'Home'),
    _NavDestination(Icons.receipt_long_outlined, 'Activity'),
    _NavDestination(Icons.pie_chart_outline, 'Plan'),
    _NavDestination(Icons.insights_outlined, 'Insights'),
    _NavDestination(Icons.person_outline, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return Container(
      key: const ValueKey('bottom_navigation'),
      decoration: BoxDecoration(
        color: context.scheme.surface,
        border: Border(top: BorderSide(color: context.borderColor)),
      ),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: 64,
        child: Semantics(
          container: true,
          label: 'Main navigation',
          child: Row(
            children: [
              for (var i = 0; i < _destinations.length; i++)
                Expanded(
                  child: _NavItem(
                    destination: _destinations[i],
                    selected: i == index,
                    onTap: () => onChanged(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final _NavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.accent : context.secondaryText;
    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(destination.icon, size: 23, color: color),
            const SizedBox(height: 3),
            Text(
              destination.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            // Subtle active dot — no oversized pill background.
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? context.accent : Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
