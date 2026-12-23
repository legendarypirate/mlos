import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_typography.dart';

/// Neo-green brand aligned with the zam web (`--neon-green` / dark road theme).
class AppTheme {
  AppTheme._();

  static const Color neon = Color(0xFF21CDA8);
  static const Color neonDim = Color(0xFF00C7A3);
  static const Color neonDark = Color(0xFF009778);
  static const Color neonBright = Color(0xFF00E0A5);

  static const Color ink = Color(0xFF121A26);
  static const Color inkSoft = Color(0xFF1E2430);

  static const Color lightBg = Color(0xFFF3F7F6);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightMuted = Color(0xFF6B7580);
  static const Color lightBorder = Color(0xFFE2EAE7);

  static const Color darkBg = Color(0xFF1C1C1E);
  static const Color darkCard = Color(0xFF26282C);
  static const Color darkMuted = Color(0xFF9A9AA0);
  static const Color darkBorder = Color(0x14FFFFFF);

  static List<Color> get headerGradient => const [
        Color(0xFF007A62),
        neonDark,
        neon,
      ];

  static List<Color> get headerGradientDark => const [
        Color(0xFF0A1F1A),
        Color(0xFF0D3D32),
        neonDark,
      ];

  static String? get fontFamily => AppTypography.fontFamily;

  static TextStyle text({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) =>
      GoogleFonts.nunito(
        fontSize: fontSize ?? AppTypography.body,
        fontWeight: fontWeight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  static ThemeData get light => _build(
        brightness: Brightness.light,
        primary: neonDark,
        onPrimary: Colors.white,
        secondary: neon,
        surface: lightBg,
        card: lightCard,
        inkColor: inkSoft,
        muted: lightMuted,
        border: lightBorder,
        scaffold: lightBg,
        appBarBg: neon,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        primary: neon,
        onPrimary: darkBg,
        secondary: neonBright,
        surface: darkBg,
        card: darkCard,
        inkColor: const Color(0xFFF5F5F7),
        muted: darkMuted,
        border: darkBorder,
        scaffold: darkBg,
        appBarBg: darkCard,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color primary,
    required Color onPrimary,
    required Color secondary,
    required Color surface,
    required Color card,
    required Color inkColor,
    required Color muted,
    required Color border,
    required Color scaffold,
    required Color appBarBg,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      secondary: secondary,
      onSecondary: isDark ? darkBg : ink,
      error: const Color(0xFFED085B),
      onError: Colors.white,
      surface: surface,
      onSurface: inkColor,
      surfaceContainerHighest: card,
      outline: border,
      outlineVariant: border,
    );

    final textTheme = AppTypography.textTheme(ink: inkColor);
    final nunito = AppTypography.fontFamily;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffold,
      fontFamily: nunito,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: appBarBg,
        foregroundColor: isDark ? neon : Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppTypography.style(
          AppTextVariant.subtitle,
          color: isDark ? const Color(0xFFF5F5F7) : Colors.white,
          weight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(
          color: isDark ? const Color(0xFFF5F5F7) : Colors.white,
          size: 20,
        ),
        actionsIconTheme: IconThemeData(
          color: isDark ? const Color(0xFFF5F5F7) : Colors.white,
          size: 20,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: EdgeInsets.zero,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        elevation: 0,
        height: 64,
        indicatorColor: neon.withValues(alpha: isDark ? 0.22 : 0.16),
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return AppTypography.style(
            AppTextVariant.micro,
            weight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? (isDark ? neon : inkSoft) : muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? neon : muted,
            size: 22,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: AppTypography.style(AppTextVariant.button),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          side: BorderSide(color: primary.withValues(alpha: 0.4)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: AppTypography.style(AppTextVariant.button),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: AppTypography.style(AppTextVariant.subtitle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        labelStyle: AppTypography.style(AppTextVariant.caption, color: muted),
        hintStyle: AppTypography.style(AppTextVariant.caption, color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: neon, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: neon,
        foregroundColor: isDark ? darkBg : Colors.white,
        elevation: 2,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: neon.withValues(alpha: isDark ? 0.16 : 0.1),
        selectedColor: neon.withValues(alpha: 0.28),
        labelStyle: AppTypography.style(AppTextVariant.label),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        side: BorderSide.none,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        iconColor: muted,
        titleTextStyle:
            AppTypography.style(AppTextVariant.subtitle, color: inkColor),
        subtitleTextStyle:
            AppTypography.style(AppTextVariant.caption, color: muted),
      ),
      dividerTheme: DividerThemeData(color: border, space: 1),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: neon),
      dialogTheme: DialogThemeData(
        titleTextStyle: AppTypography.style(
          AppTextVariant.title,
          color: inkColor,
          weight: FontWeight.w700,
        ),
        contentTextStyle:
            AppTypography.style(AppTextVariant.body, color: inkColor),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: neonDark,
        contentTextStyle: AppTypography.style(
          AppTextVariant.body,
          color: Colors.white,
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelStyle:
            AppTypography.style(AppTextVariant.label, weight: FontWeight.w700),
        unselectedLabelStyle: AppTypography.style(AppTextVariant.label),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.selected)) return neon;
          return null;
        }),
        trackColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.selected)) {
            return neon.withValues(alpha: 0.35);
          }
          return null;
        }),
      ),
    );
  }
}
