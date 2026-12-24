import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_typography.dart';

/// Raw colour values for the ХБТ redesign (design/SPEC.md → Colors).
///
/// Every token exists in a light and a dark variant. Screens should not use
/// these directly: `lib/color/color.dart` exposes mode-aware getters.
class AppTheme {
  AppTheme._();

  // ── Redesign tokens: light ───────────────────────────────────────────────
  static const Color heroLight = Color(0xFF96191F);
  static const Color accentLight = Color(0xFF96191F);
  static const Color onAccentLight = Color(0xFFFFFFFF);
  static const Color screenBgLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color tintLight = Color(0xFFF8EFEE);
  static const Color navPillLight = Color(0xFFF6DAD8);
  static const Color textLight = Color(0xFF211715);
  static const Color mutedLight = Color(0xFF655855);
  static const Color lineLight = Color(0xFFEBE4E2);
  static const Color controlBorderLight = Color(0xFF8F827F);
  static const Color dangerLight = Color(0xFFB3261E);
  static const Color lateLight = Color(0xFF9A5B00);
  // Bottom nav background and blocked attendance buttons (design/html).
  static const Color navBarLight = Color(0xFFFFFFFF);
  static const Color blockedBgLight = Color(0xFFEFEAE9);
  static const Color blockedFgLight = Color(0xFF6B5E5B);
  // Part 2 (design2/SPEC2.md → New tokens; values from the red brand table).
  static const Color defectLight = Color(0xFFB45309);
  static const Color onDefectLight = Color(0xFFFFFFFF);
  static const Color defectBgLight = Color(0xFFFDF0E0);
  static const Color segmentBgLight = Color(0xFFF3EFEE);
  static const Color segmentOnLight = Color(0xFFFFFFFF);

  // ── Redesign tokens: dark ────────────────────────────────────────────────
  static const Color heroDark = Color(0xFF5C1216);
  static const Color accentDark = Color(0xFFFF9C97);
  static const Color onAccentDark = Color(0xFF151010);
  static const Color screenBgDark = Color(0xFF151010);
  static const Color cardDark = Color(0xFF231B1A);
  static const Color tintDark = Color(0xFF5A2023);
  static const Color navPillDark = Color(0xFF5A2023);
  static const Color textDark = Color(0xFFF7F2F1);
  static const Color mutedDark = Color(0xFFBDAFAC);
  static const Color lineDark = Color(0xFF3A2E2D);
  static const Color controlBorderDark = Color(0xFF8C7B78);
  static const Color dangerDark = Color(0xFFFF9A8F);
  static const Color lateDark = Color(0xFFFFC24B);
  static const Color navBarDark = Color(0xFF1C1514);
  // Not in the mockups: dark variant of the blocked attendance buttons.
  static const Color blockedBgDark = Color(0xFF2E2423);
  static const Color blockedFgDark = Color(0xFFBDAFAC);
  static const Color defectDark = Color(0xFFFFB066);
  static const Color onDefectDark = Color(0xFF151010);
  static const Color defectBgDark = Color(0xFF3A2614);
  static const Color segmentBgDark = Color(0xFF231B1A);
  static const Color segmentOnDark = Color(0xFF3A2E2D);

  // Brand change (red): darker hero shade, and the neutral "ok" colour.
  // Red never means "good": ok / done states use near-black (light) or
  // near-white (dark) instead of the accent.
  static const Color heroDeepLight = Color(0xFF5E0E12);
  static const Color heroDeepDark = Color(0xFF34080B);
  static const Color okLight = Color(0xFF211715);
  static const Color okDark = Color(0xFFF7F2F1);
  static const Color onOkLight = Color(0xFFFFFFFF);
  static const Color onOkDark = Color(0xFF151010);
  // Road illustration dashes on the hero (both modes).
  static const Color roadDash = Color(0xFFDC9592);
  // GPS "moving": blue, so it never reads as the red alarm.
  static const Color gpsMoving = Color(0xFF1D6FB8);

  // ── Redesign tokens: same in both modes ──────────────────────────────────
  static const Color action = Color(0xFFFFC72C);
  static const Color onAction = Color(0xFF211715);
  static const Color heroMuted = Color(0xFFF6DAD8);
  static const Color warningBg = Color(0xFFFFF1C9);
  static const Color warningText = Color(0xFF211715);
  static const Color warningIcon = Color(0xFF8A5200);
  // License plates are physical: white plate, dark ink, in both modes.
  static const Color plateBg = Color(0xFFFFFFFF);
  static const Color plateInk = Color(0xFF211715);
  // Snackbars (unchanged values, moved here from the pages).
  // Plain message: warm dark neutral (white text 12:1), never red.
  static const Color snackBg = Color(0xFF3A2E2D);
  static const Color snackSuccess = Color(0xFF211715);
  static const Color dangerSnack = Color(0xFFB42318);
  // Warning snack / alert: amber dark enough for white text (5.3:1).
  static const Color warningSnack = Color(0xFF9A5B00);

  // ── Legacy surface names, remapped to the redesign tokens ────────────────
  static const Color ink = textLight;
  static const Color inkSoft = textLight;

  static const Color lightBg = screenBgLight;
  static const Color lightCard = cardLight;
  static const Color lightMuted = mutedLight;
  static const Color lightBorder = lineLight;

  static const Color darkBg = screenBgDark;
  static const Color darkCard = cardDark;
  static const Color darkMuted = mutedDark;
  static const Color darkBorder = lineDark;

  static List<Color> get headerGradient => const [heroLight, heroLight];

  static List<Color> get headerGradientDark => const [heroDark, heroDark];

  static String? get fontFamily => AppTypography.fontFamily;

  static TextStyle text({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? height,
    double? letterSpacing,
  }) =>
      GoogleFonts.onest(
        fontSize: fontSize ?? AppTypography.body,
        fontWeight: fontWeight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
      );

  static ThemeData get light => _build(
        brightness: Brightness.light,
        hero: heroLight,
        accent: accentLight,
        onAccent: onAccentLight,
        screenBg: screenBgLight,
        card: cardLight,
        tint: tintLight,
        navPill: navPillLight,
        inkColor: textLight,
        muted: mutedLight,
        line: lineLight,
        controlBorder: controlBorderLight,
        danger: dangerLight,
      );

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        hero: heroDark,
        accent: accentDark,
        onAccent: onAccentDark,
        screenBg: screenBgDark,
        card: cardDark,
        tint: tintDark,
        navPill: navPillDark,
        inkColor: textDark,
        muted: mutedDark,
        line: lineDark,
        controlBorder: controlBorderDark,
        danger: dangerDark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color hero,
    required Color accent,
    required Color onAccent,
    required Color screenBg,
    required Color card,
    required Color tint,
    required Color navPill,
    required Color inkColor,
    required Color muted,
    required Color line,
    required Color controlBorder,
    required Color danger,
  }) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: accent,
      onPrimary: onAccent,
      secondary: accent,
      onSecondary: onAccent,
      error: danger,
      onError: isDark ? onAccentDark : Colors.white,
      surface: screenBg,
      onSurface: inkColor,
      surfaceContainerHighest: card,
      outline: controlBorder,
      outlineVariant: line,
    );

    final textTheme = AppTypography.textTheme(ink: inkColor);
    final family = AppTypography.fontFamily;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: screenBg,
      fontFamily: family,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: hero,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppTypography.style(
          AppTextVariant.subtitle,
          color: Colors.white,
          weight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: Colors.white, size: 20),
        actionsIconTheme: const IconThemeData(color: Colors.white, size: 20),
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
        indicatorColor: navPill,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return AppTypography.style(
            AppTextVariant.micro,
            weight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? accent : muted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? accent : muted,
            size: 22,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: AppTypography.style(AppTextVariant.button),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: accent,
          side: BorderSide(color: controlBorder),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: AppTypography.style(AppTextVariant.button),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accent,
          textStyle: AppTypography.style(AppTextVariant.subtitle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        labelStyle: AppTypography.style(AppTextVariant.caption, color: muted),
        hintStyle: AppTypography.style(AppTextVariant.caption, color: muted),
        errorStyle: AppTypography.style(AppTextVariant.caption, color: danger),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: controlBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: controlBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: accent, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: danger, width: 1.4),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        elevation: 2,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tint,
        selectedColor: navPill,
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
      dividerTheme: DividerThemeData(color: line, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.selected)) return accent;
          return null;
        }),
        checkColor: WidgetStatePropertyAll(onAccent),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: card,
        titleTextStyle: AppTypography.style(
          AppTextVariant.title,
          color: inkColor,
          weight: FontWeight.w700,
        ),
        contentTextStyle:
            AppTypography.style(AppTextVariant.body, color: inkColor),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: card,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.14)),
        ),
        // Neutral, not the red hero: a plain message must not look like
        // an error.
        backgroundColor: snackSuccess,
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
          if (s.contains(WidgetState.selected)) return onAccent;
          return Colors.white;
        }),
        trackColor: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.selected)) return accent;
          return controlBorder;
        }),
        trackOutlineColor:
            const WidgetStatePropertyAll(Colors.transparent),
      ),
    );
  }
}
