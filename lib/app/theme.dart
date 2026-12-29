import 'package:material_ui/material_ui.dart';

import '../shared/motion.dart';

/// Design tokens — premium, calm fintech (see Ahmed's design brief).
///
/// Light: background #F5F6F8, surface #FFFFFF, primary #17191C,
/// secondary #666E77 (darkened from #737B84 on 2026-12-25 for WCAG AA, Ahmed approved option B), accent #287D69, borders #E8EAED.
/// Dark: background #0B0D0F, surface #15191D, elevated #1C2227,
/// primary #F5F6F7, secondary #929AA3, accent #8BCEB8, subtle
/// low-opacity white borders. Accent is used sparingly.
abstract final class AppColors {
  // Light
  static const lightBackground = Color(0xFFF5F6F8);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightElevated = Color(0xFFFFFFFF);
  static const lightPrimary = Color(0xFF17191C);
  static const lightSecondary = Color(0xFF666E77);
  static const lightAccent = Color(0xFF287D69);
  static const lightBorder = Color(0xFFE8EAED);

  // Dark
  static const darkBackground = Color(0xFF0B0D0F);
  static const darkSurface = Color(0xFF15191D);
  static const darkElevated = Color(0xFF1C2227);
  static const darkPrimary = Color(0xFFF5F6F7);
  static const darkSecondary = Color(0xFF929AA3);
  static const darkAccent = Color(0xFF8BCEB8);
  static const darkBorder = Color(0x1FFFFFFF); // white at ~12% opacity

  // Semantic (used only for genuine financial states). Each has a
  // dark-appearance variant: the light values fail contrast on dark
  // surfaces (e.g. negative is 2.70:1 on the dark surface), so dark
  // mode is tuned per pair, not mechanically reversed. Ratios are
  // recorded in docs/DESIGN_AUDIT.md.
  static const positive = Color(0xFF2E7D5B);
  static const positiveDark = Color(0xFF7BD3A8);
  static const warning = Color(0xFFB7791F);
  static const warningDark = Color(0xFFE8C476);
  static const negative = Color(0xFFB3261E);
  static const negativeDark = Color(0xFFF2B8B5);

  /// Expense bars in income-vs-expense charts (Ahmed, 2026-12-27:
  /// income green, expense light red). Softer than [negative],
  /// which stays reserved for errors/overspending text.
  static const expenseChart = Color(0xFFD96C6C);
  static const expenseChartDark = Color(0xFFF28B82);

  /// Spend-by-category donut (Ahmed, Phase 11: "category ko alag
  /// alag colors de dena" — supersedes the Phase 8 red ramp).
  /// Premium muted categorical palette, one stable color per
  /// category (index = kCategories order; unknown categories hash
  /// into the same list). Legend carries labels + amounts, so
  /// color is never the only cue.
  static const List<Color> categoryChartLight = [
    Color(0xFFB65C38), // Food & Dining — terracotta (off-accent)
    Color(0xFF7A9A3D), // Groceries — olive
    Color(0xFF3E6FA3), // Transport — slate blue
    Color(0xFFB85C6E), // Rent & Home — muted rose
    Color(0xFFA8741A), // Bills & Utilities — deep amber
    Color(0xFF7E5AA7), // Shopping — plum
    Color(0xFFC04545), // Health — restrained red
    Color(0xFF2E7E8C), // Education — deep cyan
    Color(0xFFA64D79), // Entertainment — berry
    Color(0xFF4E89A8), // Travel — sky
    Color(0xFF4E7D4A), // Salary — green
    Color(0xFF8C6D3F), // Business — bronze
    Color(0xFF666E77), // Transfer — neutral gray
    Color(0xFF7C7468), // Other — warm gray
  ];
  static const List<Color> categoryChartDark = [
    Color(0xFFE8A37C),
    Color(0xFFB5CC7A),
    Color(0xFF8FB4D9),
    Color(0xFFE39AAB),
    Color(0xFFE5B95F),
    Color(0xFFB79BD6),
    Color(0xFFF28B82),
    Color(0xFF7FC4CF),
    Color(0xFFE39AC2),
    Color(0xFF93C4D9),
    Color(0xFFA3CCA1),
    Color(0xFFD2B48C),
    Color(0xFF929AA3),
    Color(0xFFC4BBA9),
  ];
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Bottom scroll padding on Home so the last row can always
  /// scroll clear of the bottom-right FAB stack (AI pill 48dp +
  /// gap + Add 56dp + margin) and the navigation bar. Phase 10:
  /// the + and AI buttons show ONLY on Home (Ahmed's choice), so
  /// other tabs use [tabBottomClearance] — no phantom gap.
  static const double fabClearance = 176;
  static const double tabBottomClearance = xl;
}

abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
}

/// Cached theme instances. Building [ThemeData] (text theme, component
/// themes) on every rebuild is wasted work; these are built once.
final ThemeData appLightTheme = buildAppTheme(Brightness.light);
final ThemeData appDarkTheme = buildAppTheme(Brightness.dark);

/// Phase 14 Urdu-script variants: Nastaliq family + generous line
/// height (Nastaliq words slope/stack; Latin heights clip it) and
/// zero letter-spacing (spacing breaks joined letterforms).
final ThemeData appLightThemeUrdu = buildAppTheme(Brightness.light, urdu: true);
final ThemeData appDarkThemeUrdu = buildAppTheme(Brightness.dark, urdu: true);

ThemeData buildAppTheme(Brightness brightness, {bool urdu = false}) {
  final dark = brightness == Brightness.dark;
  final background = dark
      ? AppColors.darkBackground
      : AppColors.lightBackground;
  final surface = dark ? AppColors.darkSurface : AppColors.lightSurface;
  final elevated = dark ? AppColors.darkElevated : AppColors.lightElevated;
  final primary = dark ? AppColors.darkPrimary : AppColors.lightPrimary;
  final secondary = dark ? AppColors.darkSecondary : AppColors.lightSecondary;
  final accent = dark ? AppColors.darkAccent : AppColors.lightAccent;
  final border = dark ? AppColors.darkBorder : AppColors.lightBorder;
  // Interactive boundaries (inputs/outlined/chips/segmented) need
  // 3:1 non-text contrast; card borders stay subtle (audit F5).
  final outlineStrong = dark
      ? const Color(0xFF707A84)
      : const Color(0xFF7C858E);
  final onAccent = dark ? const Color(0xFF0B0D0F) : Colors.white;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: accent,
    onPrimary: onAccent,
    secondary: accent,
    onSecondary: onAccent,
    error: dark ? AppColors.negativeDark : AppColors.negative,
    onError: dark ? const Color(0xFF17191C) : Colors.white,
    surface: surface,
    onSurface: primary,
    surfaceContainerHighest: elevated,
    onSurfaceVariant: secondary,
    outline: border,
    outlineVariant: border,
  );

  const tabular = [FontFeature.tabularFigures()];
  final baseTextTheme = TextTheme(
    displaySmall: TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w700,
      color: primary,
      fontFeatures: tabular,
      letterSpacing: -0.5,
    ),
    headlineMedium: TextStyle(
      fontSize: 28,
      fontWeight: FontWeight.w600,
      color: primary,
      fontFeatures: tabular,
      letterSpacing: -0.4,
    ),
    headlineSmall: TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      color: primary,
      letterSpacing: -0.3,
    ),
    titleLarge: TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: primary,
    ),
    titleMedium: TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: primary,
    ),
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: primary,
    ),
    bodyLarge: TextStyle(fontSize: 16, color: primary),
    bodyMedium: TextStyle(fontSize: 14, color: primary),
    // Light secondary #666E77 is 5.17:1 on white (WCAG AA pass;
    // darkened from #737B84, see docs/DESIGN_AUDIT.md). Small
    // secondary styles still sit a step larger than a 12sp caption
    // for comfortable reading.
    bodySmall: TextStyle(fontSize: 13, height: 1.35, color: secondary),
    labelLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: primary,
    ),
    labelMedium: TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: secondary,
    ),
    labelSmall: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      color: secondary,
    ),
  );
  final textTheme = urdu
      ? baseTextTheme.apply(fontFamily: 'NotoNastaliqUrdu', heightFactor: 1.55)
      : baseTextTheme;

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    textTheme: textTheme,
    dividerColor: border,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: primary,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: textTheme.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: onAccent,
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size.fromHeight(50),
        side: BorderSide(color: outlineStrong),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: accent,
        // 48dp minimum touch target for every text action.
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: elevated,
      hintStyle: TextStyle(color: secondary),
      labelStyle: TextStyle(color: secondary),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: outlineStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: accent, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(
          color: dark ? AppColors.negativeDark : AppColors.negative,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: elevated,
      selectedColor: accent.withValues(alpha: dark ? 0.28 : 0.18),
      side: BorderSide(color: outlineStrong),
      labelStyle: TextStyle(color: primary, fontSize: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: elevated,
        selectedBackgroundColor: accent.withValues(alpha: dark ? 0.28 : 0.18),
        // Unselected labels use muted primary text rather than the
        // secondary token, which is too light at this size in the
        // light palette; selection still reads via tint + weight.
        foregroundColor: primary.withValues(alpha: dark ? 0.75 : 0.72),
        selectedForegroundColor: primary,
        side: BorderSide(color: outlineStrong),
        // Concentric with the 18dp card radius around it (a pill
        // inside a card reads pinched).
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        minimumSize: const Size(0, 48),
        textStyle: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? onAccent : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? accent : null,
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      showDragHandle: true,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: dark ? AppColors.darkElevated : AppColors.lightPrimary,
      // White content AND action in both themes. The action color
      // was unset, so Material's default rendered the Undo label
      // near-black on the dark snackbar — invisible (Ahmed,
      // 2026-12-27). White on #1C2227 is ~15:1, on #17191C ~17:1.
      contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
      actionTextColor: Colors.white,
      disabledActionTextColor: Colors.white54,
      closeIconColor: Colors.white,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: secondary,
      textColor: primary,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
    // Phase 17: one calm page transition everywhere (fade + small
    // rise, instant under reduced motion) instead of platform
    // defaults that differ per OS.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: AppPageTransitionsBuilder(),
        TargetPlatform.iOS: AppPageTransitionsBuilder(),
        TargetPlatform.macOS: AppPageTransitionsBuilder(),
        TargetPlatform.windows: AppPageTransitionsBuilder(),
        TargetPlatform.linux: AppPageTransitionsBuilder(),
        TargetPlatform.fuchsia: AppPageTransitionsBuilder(),
      },
    ),
    // Drawer: tonal surface, soft end radius; slide + scrim fade
    // are the framework's, kept short by not overriding duration.
    drawerTheme: DrawerThemeData(
      backgroundColor: surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.horizontal(
          end: Radius.circular(AppRadius.xl),
        ),
      ),
    ),
  );
}

/// Convenience accessors for semantic colors in widgets.
extension AppThemeX on BuildContext {
  ColorScheme get scheme => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get secondaryText => scheme.onSurfaceVariant;
  Color get borderColor => scheme.outline;
  Color get accent => scheme.primary;

  /// Semantic colors resolved for the current appearance.
  Color get positiveColor =>
      isDark ? AppColors.positiveDark : AppColors.positive;
  Color get warningColor => isDark ? AppColors.warningDark : AppColors.warning;
  Color get negativeColor =>
      isDark ? AppColors.negativeDark : AppColors.negative;
  Color get expenseChartColor =>
      isDark ? AppColors.expenseChartDark : AppColors.expenseChart;
}
