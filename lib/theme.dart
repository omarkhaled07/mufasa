import 'package:flutter/material.dart';

/// Shared spacing scale. Use these instead of ad-hoc numbers.
class Gap {
  Gap._();
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Warm savanna palette: amber gold, deep maroon, cream, and a warm charcoal
/// for dark mode. No green anywhere.
class AppTheme {
  AppTheme._();

  static const Color _seed = Color(0xFF8A5A16);

  /// Macro colours, lifted a little in dark mode so the bars stay readable on
  /// charcoal. Kept distinguishable from each other and from the gold primary.
  static const Color _proteinLight = Color(0xFFA8434B);
  static const Color _proteinDark = Color(0xFFDE9298);
  static const Color _carbLight = Color(0xFFAE7420);
  static const Color _carbDark = Color(0xFFE3B769);
  static const Color _fatLight = Color(0xFF4F7695);
  static const Color _fatDark = Color(0xFF93B6D2);

  static Color protein(Brightness b) =>
      b == Brightness.dark ? _proteinDark : _proteinLight;
  static Color carb(Brightness b) =>
      b == Brightness.dark ? _carbDark : _carbLight;
  static Color fat(Brightness b) =>
      b == Brightness.dark ? _fatDark : _fatLight;

  /// Numbers that stay in place while they change (kcal, kg, reps).
  static TextStyle? num(TextStyle? base) =>
      base?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness b) {
    final dark = b == Brightness.dark;
    final base = ColorScheme.fromSeed(seedColor: _seed, brightness: b);
    final scheme = base.copyWith(
      surface: dark ? const Color(0xFF16130F) : const Color(0xFFFAF4E9),
      onSurface: dark ? const Color(0xFFECE3D5) : const Color(0xFF2B231A),
      onSurfaceVariant: dark ? const Color(0xFFA89A86) : const Color(0xFF6E6153),
      primary: dark ? const Color(0xFFE9B96A) : const Color(0xFF8A5A16),
      onPrimary: dark ? const Color(0xFF2A1C05) : const Color(0xFFFFFFFF),
      primaryContainer: dark ? const Color(0xFF3A2A10) : const Color(0xFFF6E4C4),
      onPrimaryContainer: dark ? const Color(0xFFF7E1BA) : const Color(0xFF3A2606),
      secondary: dark ? const Color(0xFFCE9484) : const Color(0xFF7A3A2E),
      onSecondary: dark ? const Color(0xFF34140E) : const Color(0xFFFFFFFF),
      secondaryContainer: dark ? const Color(0xFF45241C) : const Color(0xFFF2DCD3),
      onSecondaryContainer:
          dark ? const Color(0xFFF3DCD4) : const Color(0xFF3D1B14),
      tertiary: dark ? const Color(0xFFC7A87A) : const Color(0xFF6F5B3E),
      onTertiary: dark ? const Color(0xFF2A1F0C) : const Color(0xFFFFFFFF),
      tertiaryContainer: dark ? const Color(0xFF33281A) : const Color(0xFFEFE3CD),
      onTertiaryContainer:
          dark ? const Color(0xFFEADCC2) : const Color(0xFF33280F),
      surfaceContainerLowest:
          dark ? const Color(0xFF100E0B) : const Color(0xFFFFFFFF),
      surfaceContainerLow:
          dark ? const Color(0xFF1D1915) : const Color(0xFFFFFDF8),
      surfaceContainer:
          dark ? const Color(0xFF241F19) : const Color(0xFFF4ECDD),
      surfaceContainerHighest:
          dark ? const Color(0xFF2E2820) : const Color(0xFFEAE0CB),
      outlineVariant:
          dark ? const Color(0xFF3A332A) : const Color(0xFFE2D6BF),
    );
    final text = (dark ? Typography.whiteMountainView : Typography.blackMountainView)
        .apply(
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    )
        .copyWith(
      headlineMedium: const TextStyle(
          fontSize: 30, fontWeight: FontWeight.w700, height: 1.1, letterSpacing: -0.5),
      headlineSmall: const TextStyle(
          fontSize: 22, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: -0.2),
      titleLarge: const TextStyle(
          fontSize: 19, fontWeight: FontWeight.w700, height: 1.3, letterSpacing: -0.2),
      titleMedium: const TextStyle(
          fontSize: 15, fontWeight: FontWeight.w600, height: 1.4, letterSpacing: -0.1),
      titleSmall: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.4),
      bodyLarge: const TextStyle(fontSize: 15.5, height: 1.5),
      bodyMedium: const TextStyle(fontSize: 14, height: 1.5),
      bodySmall: TextStyle(fontSize: 12, height: 1.45, color: scheme.onSurfaceVariant),
      labelMedium: TextStyle(
          fontSize: 12, fontWeight: FontWeight.w600, height: 1.3,
          color: scheme.onSurfaceVariant),
      labelSmall: TextStyle(
          fontSize: 11, height: 1.3, letterSpacing: 0.1, color: scheme.onSurfaceVariant),
    );

    final radius = BorderRadius.circular(14);
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: text,
      visualDensity: VisualDensity.standard,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        toolbarHeight: 58,
        titleTextStyle: text.titleLarge,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      }),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        minVerticalPadding: 8,
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
        enabledBorder:
            OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
            borderRadius: radius,
            borderSide: BorderSide(color: scheme.primary, width: 1.5)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: text.titleSmall,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          side: BorderSide(color: scheme.outlineVariant),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: text.titleSmall,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 44),
          shape: RoundedRectangleBorder(borderRadius: radius),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(44, 44)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide.none,
        backgroundColor: scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: text.labelMedium,
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 70,
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        indicatorShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll(text.labelMedium),
      ),
      switchTheme: SwitchThemeData(
        thumbIcon: const WidgetStatePropertyAll(Icon(null)),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          side: WidgetStatePropertyAll(
              BorderSide(color: scheme.outlineVariant)),
          shape: WidgetStatePropertyAll(RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12))),
          textStyle: WidgetStatePropertyAll(text.labelMedium),
          visualDensity: VisualDensity.compact,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        strokeCap: StrokeCap.round,
      ),
      tabBarTheme: TabBarThemeData(
        labelStyle: text.titleSmall,
        unselectedLabelStyle: text.bodyMedium,
        dividerColor: scheme.outlineVariant,
        indicatorSize: TabBarIndicatorSize.label,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    );
  }
}
