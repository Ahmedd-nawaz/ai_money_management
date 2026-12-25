import 'package:material_ui/material_ui.dart';

/// Design tokens — premium, calm fintech (see Ahmed's design brief).
///
/// Light: background #F5F6F8, surface #FFFFFF, primary #17191C,
/// secondary #737B84, accent #287D69, borders #E8EAED.
/// Dark: background #0B0D0F, surface #15191D, elevated #1C2227,
/// primary #F5F6F7, secondary #929AA3, accent #8BCEB8, subtle
/// low-opacity white borders. Accent is used sparingly.
abstract final class AppColors {
  // Light
  static const lightBackground = Color(0xFFF5F6F8);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightElevated = Color(0xFFFFFFFF);
  static const lightPrimary = Color(0xFF17191C);
  static const lightSecondary = Color(0xFF737B84);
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

  // Semantic (both themes, used only for genuine financial states)
  static const positive = Color(0xFF2E7D5B);
  static const warning = Color(0xFFB7791F);
  static const negative = Color(0xFFB3261E);
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
}

ThemeData buildAppTheme(Brightness brightness) {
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
  final onAccent = dark ? const Color(0xFF0B0D0F) : Colors.white;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: accent,
    onPrimary: onAccent,
    secondary: accent,
    onSecondary: onAccent,
    error: AppColors.negative,
    onError: Colors.white,
    surface: surface,
    onSurface: primary,
    surfaceContainerHighest: elevated,
    onSurfaceVariant: secondary,
    outline: border,
    outlineVariant: border,
  );

  const tabular = [FontFeature.tabularFigures()];
  final textTheme = TextTheme(
    displaySmall: TextStyle(
      fontSize: 34,
      fontWeight: FontWeight.w700,
      color: primary,
      fontFeatures: tabular,
      letterSpacing: -0.5,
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
    bodySmall: TextStyle(fontSize: 12.5, color: secondary),
    labelLarge: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: primary,
    ),
    labelMedium: TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w500,
      color: secondary,
    ),
    labelSmall: TextStyle(
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
      color: secondary,
    ),
  );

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
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: accent),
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
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: accent, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: const BorderSide(color: AppColors.negative),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: elevated,
      selectedColor: accent.withValues(alpha: dark ? 0.22 : 0.14),
      side: BorderSide(color: border),
      labelStyle: TextStyle(color: primary, fontSize: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: elevated,
        selectedBackgroundColor: accent.withValues(alpha: dark ? 0.22 : 0.14),
        foregroundColor: secondary,
        selectedForegroundColor: primary,
        side: BorderSide(color: border),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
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
      contentTextStyle: TextStyle(
        color: dark ? AppColors.darkPrimary : Colors.white,
        fontSize: 14,
      ),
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
}
