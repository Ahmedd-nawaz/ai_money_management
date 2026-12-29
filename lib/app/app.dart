// ignore_for_file: prefer_interpolation_to_compose_strings
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/app_state.dart';
import '../core/models.dart';
import '../features/ai/ai_chat_screen.dart';
import '../shared/skeleton.dart';
import '../shared/motion.dart';
import '../shared/widgets.dart';
import '../features/activity/activity_screen.dart';
import '../features/auth/auth_providers.dart';
import '../features/auth/auth_screens.dart';
import '../features/home/home_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/khata/commitment_due.dart';
import '../features/menu/app_menu.dart';
import '../features/plan/committee_zakat_screens.dart';
import '../features/notifications/notification_service.dart';
import '../features/notifications/reminder_plan.dart';
import '../features/profile/profile_screen.dart';
import '../features/sync/sync_coordinator.dart';
import '../features/transactions/add_transaction_sheet.dart';
import 'strings.dart';
import 'config/app_config.dart';
import 'theme.dart';

final _navigatorKey = GlobalKey<NavigatorState>();

class MoneyApp extends ConsumerWidget {
  const MoneyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(
      appDataProvider.select((d) => d.settings.appearance),
    );
    final language = ref.watch(
      appDataProvider.select((d) => d.settings.language),
    );
    final strings = AppStrings(language);
    currentAppLanguage = language;
    final themeMode = switch (appearance) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    // Password-recovery deep links: route to set-new-password.
    ref.listen(passwordRecoveryProvider, (previous, next) {
      if (next.hasValue) {
        _navigatorKey.currentState?.push(
          MaterialPageRoute(builder: (_) => const ResetPasswordScreen()),
        );
      }
    });
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      // Phase 14 language: Urdu script = RTL + Nastaliq theme +
      // framework localization; Roman Urdu stays LTR.
      locale: strings.locale,
      supportedLocales: const [Locale('en'), Locale('ur', 'PK')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: strings.isUrdu ? appLightThemeUrdu : appLightTheme,
      darkTheme: strings.isUrdu ? appDarkThemeUrdu : appDarkTheme,
      themeMode: themeMode,
      builder: (context, child) => LanguageScope(
        strings: strings,
        child: Directionality(
          textDirection: strings.direction,
          child: child ?? const SizedBox.shrink(),
        ),
      ),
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

  // Phase 12 local notifications: rebuild the reminder plan on app
  // start and (debounced) after every data change, then hand it to
  // the notification service, which replaces pending reminders.
  // Permission is asked once when the first reminder exists, and
  // again if the user turns a notification toggle on; denial is
  // graceful (the OS just does not display). All service calls are
  // fire-and-forget and never throw into the UI.
  Timer? _notificationTimer;
  Future<void> _notificationChain = Future.value();
  AppSettings? _previousSettings;
  bool _permissionAskedThisSession = false;

  static const String _permissionAskedKey = 'notifications_permission_asked_v1';

  bool _dueDialogShownThisSession = false;

  @override
  void initState() {
    super.initState();
    notificationTapPayload.addListener(_onNotificationTap);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _rescheduleNotifications();
        _maybeShowDueDialog();
        _onNotificationTap();
      }
    });
  }

  /// Phase 14: on app open, if an Upcoming dene/lene date has
  /// arrived, ask "de diye ya nahi?" before anything changes.
  void _maybeShowDueDialog() {
    if (_dueDialogShownThisSession || !mounted) return;
    final data = ref.read(appDataProvider);
    final due =
        data.khataCommitments
            .where((c) => c.needsDueConfirmation(DateTime.now()))
            .toList()
          ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    if (due.isEmpty) return;
    _dueDialogShownThisSession = true;
    final navContext = _navigatorKey.currentContext;
    if (navContext != null) {
      showCommitmentDueDialog(navContext, ref, due.first);
    }
  }

  void _onNotificationTap() {
    final payload = notificationTapPayload.value;
    if (payload == null || !mounted) return;
    notificationTapPayload.value = null;
    final nav = _navigatorKey.currentState;
    final navContext = _navigatorKey.currentContext;
    if (nav == null || navContext == null) return;
    // Phase 15 notification actions: action:mark_paid:commitment:ID
    if (payload.startsWith('action:')) {
      final rest = payload.substring('action:'.length);
      final sep = rest.indexOf(':');
      if (sep > 0) {
        final action = rest.substring(0, sep);
        final inner = rest.substring(sep + 1);
        if (inner.startsWith('commitment:')) {
          final cid = inner.substring('commitment:'.length);
          final controller = ref.read(appDataProvider.notifier);
          if (action == 'mark_paid') {
            controller.markCommitmentPaid(cid);
          } else if (action == 'remind_tomorrow') {
            final c = ref
                .read(appDataProvider)
                .khataCommitments
                .where((e) => e.id == cid)
                .firstOrNull;
            if (c != null && c.isPending) {
              final tomorrow = DateTime.now().add(const Duration(days: 1));
              controller.upsertKhataCommitment(
                c.copyWith(
                  snoozedUntil: DateTime(
                    tomorrow.year,
                    tomorrow.month,
                    tomorrow.day,
                  ),
                ),
              );
            }
          }
          return;
        }
      }
    }
    final parts = payload.split(':');
    if (parts.length < 2) return;
    final kind = parts.first;
    final id = parts.sublist(1).join(':');
    switch (kind) {
      case 'commitment':
        final commitment = ref
            .read(appDataProvider)
            .khataCommitments
            .where((c) => c.id == id)
            .firstOrNull;
        if (commitment != null && commitment.isPending) {
          _dueDialogShownThisSession = true;
          showCommitmentDueDialog(navContext, ref, commitment);
        } else {
          nav.push(MaterialPageRoute(builder: (_) => const KhataScreen()));
        }
      case 'khata':
        nav.push(MaterialPageRoute(builder: (_) => const KhataScreen()));
      case 'committee':
        nav.push(MaterialPageRoute(builder: (_) => const CommitteeScreen()));
      case 'zakat':
        nav.push(MaterialPageRoute(builder: (_) => const ZakatScreen()));
      default:
        break;
    }
  }

  @override
  void dispose() {
    notificationTapPayload.removeListener(_onNotificationTap);
    _notificationTimer?.cancel();
    super.dispose();
  }

  void _onDataChanged(AppData? previous, AppData next) {
    final prev = previous?.settings ?? _previousSettings;
    _previousSettings = next.settings;
    final turnedOn =
        prev != null &&
        ((!prev.notifyBills && next.settings.notifyBills) ||
            (!prev.notifyBudgets && next.settings.notifyBudgets) ||
            (!prev.notifyGoals && next.settings.notifyGoals) ||
            (!prev.notifyKhata && next.settings.notifyKhata));
    _notificationTimer?.cancel();
    _notificationTimer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) _rescheduleNotifications(askPermission: turnedOn);
    });
  }

  void _rescheduleNotifications({bool askPermission = false}) {
    final data = ref.read(appDataProvider);
    final plan = buildReminderPlan(data, DateTime.now());
    final service = ref.read(notificationServiceProvider);
    final prefs = ref.read(sharedPreferencesProvider);
    final askedBefore =
        _permissionAskedThisSession ||
        (prefs?.getBool(_permissionAskedKey) ?? false);
    _notificationChain = _notificationChain.then((_) async {
      if (!plan.isEmpty && (askPermission || !askedBefore)) {
        _permissionAskedThisSession = true;
        await prefs?.setBool(_permissionAskedKey, true);
        await service.requestPermission();
      }
      await service.applyPlan(plan);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(appDataProvider, _onDataChanged);
    // Phase 6A: starts owner-cache switching + sync on sign-in/out.
    ref.watch(syncCoordinatorProvider);
    // Phase 4 age gate: a Google account with no date of birth on
    // file completes it once before entering the app. Unknown
    // profile status never gates (see needsDateOfBirthCompletion).
    final needsDob = ref.watch(dobCompletionProvider);
    if (needsDob.value == true) {
      return const DateOfBirthCompletionScreen();
    }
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

/// Main shell (Phase 16, Ahmed): bottom nav Home, Activity,
/// CENTER raised + (opens add menu, all tabs), Insights, Profile.
/// Plan moved into the hamburger menu. AI pill bottom-right on
/// Home only (previous rule kept), rotating animated phrases.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  int _index = 0;
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  void _openMenu() => _scaffoldKey.currentState?.openDrawer();

  /// Phase 14 back behavior (Ahmed: back closed the app from any
  /// menu): drawer open -> close it; on a tab other than Home ->
  /// go Home; on Home -> exit. Pushed screens and sheets are
  /// routes above the shell, so system back pops those first and
  /// never reaches here; dirty forms ask save/discard via
  /// FormSheetGuard.
  void _handleBack() {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      _scaffoldKey.currentState?.closeDrawer();
    } else if (_index != 0) {
      _openTab(0);
    } else {
      SystemNavigator.pop();
    }
  }

  /// Tabs are built lazily on first visit, then kept alive in an
  /// [IndexedStack] so scroll position and in-progress state (search
  /// text, AI chat, selected report period) survive tab switches and
  /// switching back is instant instead of a full rebuild. Unvisited
  /// tabs cost nothing at startup. [TickerMode] pauses animations in
  /// hidden tabs.
  final Set<int> _visited = {0};

  void _openTab(int index) {
    if (index != _index) HapticFeedback.selectionClick();
    setState(() {
      _index = index;
      _visited.add(index);
    });
  }

  Widget _screen(int index) {
    final screen = switch (index) {
      0 => HomeScreen(onOpenTab: _openTab, onOpenMenu: _openMenu),
      1 => ActivityScreen(onOpenMenu: _openMenu),
      2 => InsightsScreen(onOpenMenu: _openMenu),
      _ => ProfileScreen(onOpenMenu: _openMenu),
    };
    // Phase 14 skeletons: Activity/Plan/Insights/Profile show a
    // skeleton during the first sync pull if nothing is loaded
    // yet (Home shows its own skeleton card; local data renders
    // instantly and empty states stay honest after sync).
    if (index == 0) return screen;
    return FirstSyncSkeletonGate(isEmpty: appDataIsEmpty, child: screen);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _handleBack();
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: AppMenuDrawer(onOpenProfile: () => _openTab(3)),
        body: IndexedStack(
          index: _index,
          children: [
            for (var i = 0; i < 4; i++)
              if (_visited.contains(i))
                TickerMode(enabled: i == _index, child: _screen(i))
              else
                const SizedBox.shrink(),
          ],
        ),
        // Phase 16: AI pill bottom-right (old + position), Home
        // only, rotating phrases. Center + is in the nav bar.
        floatingActionButton: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _index == 0
              ? _AiFab(
                  key: const ValueKey('home_ai_fab'),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AiChatScreen()),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('no_fab_stack')),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        bottomNavigationBar: _BottomNav(
          index: _index,
          onChanged: _openTab,
          onAdd: () => _showAddMenu(context),
        ),
      ),
    );
  }
}

/// AI pill bottom-right with 3 rotating localized phrases
/// (Phase 16). Fade/slide via AnimatedSwitcher; reduced motion
/// keeps a static first phrase. Rive-style micro-animation done
/// in Flutter (see guide Rive verdict).
class _AiFab extends StatefulWidget {
  const _AiFab({super.key, required this.onPressed});
  final VoidCallback onPressed;
  @override
  State<_AiFab> createState() => _AiFabState();
}

class _AiFabState extends State<_AiFab> {
  int _i = 0;
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    // Rotate phrases; stop after 9 turns so the pill settles
    // (and widget tests' pumpAndSettle can finish).
    var turns = 0;
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted || MediaQuery.disableAnimationsOf(context)) return;
      if (++turns > 9) {
        timer.cancel();
        return;
      }
      setState(() => _i = (_i + 1) % 3);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phrases = context.strings.aiPhrases;
    final label = phrases[_i % phrases.length];
    return Semantics(
      button: true,
      label: trTemplate('{label} — AI assistant chat', {'label': label}),
      child: PressScale(
        child: Material(
          key: const ValueKey('ai_chat_fab'),
          color: context.scheme.surface,
          shape: StadiumBorder(side: BorderSide(color: context.borderColor)),
          elevation: 2,
          shadowColor: Colors.black.withValues(alpha: 0.18),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: widget.onPressed,
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.auto_awesome_outlined,
                    size: 20,
                    color: context.accent,
                  ),
                  const SizedBox(width: 6),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 350),
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.35),
                          end: Offset.zero,
                        ).animate(anim),
                        child: child,
                      ),
                    ),
                    child: Text(
                      label,
                      key: ValueKey(label),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: context.scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Separate bottom-right circular FAB (not a navigation destination).
/// The one solid-accent element on screen: the primary action.
class _AddFab extends StatefulWidget {
  const _AddFab({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_AddFab> createState() => _AddFabState();
}

class _AddFabState extends State<_AddFab> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      label: context.strings.tr('Add transaction'),
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? 0.96 : 1,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          key: const ValueKey('add_transaction_fab'),
          color: context.accent,
          shape: const CircleBorder(),
          elevation: 2,
          shadowColor: Colors.black.withValues(alpha: 0.22),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: widget.onPressed,
            onTapDown: (_) => _setPressed(true),
            onTapUp: (_) => _setPressed(false),
            onTapCancel: () => _setPressed(false),
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(Icons.add, size: 28, color: context.scheme.onPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavDestination {
  const _NavDestination(this.icon, this.selectedIcon, this.label);
  final IconData icon;

  /// Filled variant of the same glyph marks the active destination
  /// (outline is the default state), alongside accent color, label
  /// weight, and the dot — never color alone.
  final IconData selectedIcon;
  final String label;
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.index,
    required this.onChanged,
    required this.onAdd,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onAdd;

  // One outline family with similar visual weight (the previous
  // notebook/sparkle-chart glyphs read as a different set).
  static const List<_NavDestination> _destinations = [
    _NavDestination(Icons.home_outlined, Icons.home, 'home'),
    _NavDestination(Icons.list_alt_outlined, Icons.list_alt, 'activity'),
    _NavDestination(Icons.bar_chart_outlined, Icons.bar_chart, 'insights'),
    _NavDestination(Icons.person_outline, Icons.person, 'profile'),
  ];

  String _label(BuildContext context, String key) => switch (key) {
    'home' => context.strings.home,
    'activity' => context.strings.activity,
    'insights' => context.strings.insights,
    _ => context.strings.profile,
  };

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
        height: context.strings.isUrdu ? 80 : 68,
        child: Semantics(
          container: true,
          label: context.strings.mainNavigation,
          child: Row(
            children: [
              for (var i = 0; i < 2; i++)
                Expanded(
                  child: _NavItem(
                    destination: _destinations[i],
                    label: _label(context, _destinations[i].label),
                    selected: i == index,
                    onTap: () => onChanged(i),
                  ),
                ),
              // Center raised + (Phase 16): opens add menu.
              Transform.translate(
                offset: const Offset(0, -14),
                child: _AddFab(onPressed: onAdd),
              ),
              for (var i = 2; i < _destinations.length; i++)
                Expanded(
                  child: _NavItem(
                    destination: _destinations[i],
                    label: _label(context, _destinations[i].label),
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
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final _NavDestination destination;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.accent : context.secondaryText;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? destination.selectedIcon : destination.icon,
              size: 23,
              color: color,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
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

/// Add menu behind the + FAB: manual income/expense/refund
/// only (cash-only since Phase 15; transfers between accounts
/// no longer exist). AI lives on its own floating button above the +
/// (Phase 9), not inside this menu.
void _showAddMenu(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheetContext) => SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        sheetBottomPadding(sheetContext),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (type, icon) in const [
            (TxType.expense, Icons.arrow_upward_outlined),
            (TxType.income, Icons.arrow_downward_outlined),
            (TxType.refund, Icons.undo_outlined),
          ])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon),
              title: Text(
                trTemplate('Add {type}', {'type': type.label.toLowerCase()}),
              ),
              onTap: () {
                Navigator.of(sheetContext).pop();
                showAddTransactionSheet(context, initialType: type);
              },
            ),
        ],
      ),
    ),
  );
}
