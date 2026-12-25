import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart' as neo;
import '../theme/theme_provider.dart';

export '../theme/app_typography.dart';

/// Legacy brand alias → accent (follows light/dark mode).
class AppColors {
  static Color get primaryColor => AppTheme.accent;
}

/// Legacy accessor — API base is shared ([AppConfig.apiBaseUrl]).
class Url {
  static String get url => AppConfig.apiBaseUrl;
  static String get tenantDomain => AppConfig.tenantDomain;

  static Map<String, String> headers({
    bool json = true,
    String? token,
    String? deviceId,
  }) {
    final headers = AppConfig.tenantHeaders(json: json);
    if (token != null && token.isNotEmpty) {
      final t = token.trim();
      headers['Authorization'] =
          t.toLowerCase().startsWith('bearer ') ? t : 'Bearer $t';
    }
    if (deviceId != null && deviceId.isNotEmpty) {
      headers['X-Device-Id'] = deviceId;
    }
    return headers;
  }
}

/// Compatibility facade: old Road call sites + the brand (red) tokens.
/// Surface / text colors adapt to [themeProvider] so light/dark actually switch.
class AppTheme {
  AppTheme._();

  static bool get isDark => themeProvider.isDarkLooking;

  /// Call at the top of a build that reads these colours: it makes the
  /// widget rebuild on a theme switch, even when it was built `const`.
  static void watch(BuildContext context) => Theme.of(context);

  // ── Redesign tokens (design/SPEC.md → Colors), mode-aware ───────────────
  static Color get hero => isDark ? neo.AppTheme.heroDark : neo.AppTheme.heroLight;
  static Color get heroDeep =>
      isDark ? neo.AppTheme.heroDeepDark : neo.AppTheme.heroDeepLight;
  static Color get accent =>
      isDark ? neo.AppTheme.accentDark : neo.AppTheme.accentLight;
  static Color get onAccent =>
      isDark ? neo.AppTheme.onAccentDark : neo.AppTheme.onAccentLight;
  static Color get action =>
      isDark ? neo.AppTheme.actionDark : neo.AppTheme.actionLight;
  static const Color onAction = neo.AppTheme.onAction;
  static Color get card => isDark ? neo.AppTheme.cardDark : neo.AppTheme.cardLight;
  static Color get tint => isDark ? neo.AppTheme.tintDark : neo.AppTheme.tintLight;
  static Color get navPill =>
      isDark ? neo.AppTheme.navPillDark : neo.AppTheme.navPillLight;
  static Color get text => isDark ? neo.AppTheme.textDark : neo.AppTheme.textLight;
  static Color get muted =>
      isDark ? neo.AppTheme.mutedDark : neo.AppTheme.mutedLight;
  static Color get line => isDark ? neo.AppTheme.lineDark : neo.AppTheme.lineLight;
  static Color get controlBorder => isDark
      ? neo.AppTheme.controlBorderDark
      : neo.AppTheme.controlBorderLight;
  static Color get heroMuted =>
      isDark ? neo.AppTheme.heroMutedDark : neo.AppTheme.heroMutedLight;

  /// Text, icons and logo on hero headers.
  static Color get heroInk =>
      isDark ? neo.AppTheme.heroInkDark : neo.AppTheme.heroInkLight;

  /// Initials circle.
  static Color get avatarBg =>
      isDark ? neo.AppTheme.avatarBgDark : neo.AppTheme.avatarBgLight;
  static Color get avatarInk =>
      isDark ? neo.AppTheme.avatarInkDark : neo.AppTheme.avatarInkLight;

  /// Filled accent areas: main buttons, selected chips, checkboxes, switches
  /// that are on. [accent] itself is for text, icons and thin borders only.
  /// Text on it: [onAccent].
  static Color get accentFill =>
      isDark ? neo.AppTheme.accentFillDark : neo.AppTheme.accentFillLight;

  /// Neutral "good / done" colour: red must never mean good.
  static Color get ok => isDark ? neo.AppTheme.okDark : neo.AppTheme.okLight;
  static Color get onOk => isDark ? neo.AppTheme.onOkDark : neo.AppTheme.onOkLight;

  /// Selected OK and finished circles (text on it: [onOk]).
  static Color get okFill =>
      isDark ? neo.AppTheme.okFillDark : neo.AppTheme.okFillLight;
  static Color get okFillBorder =>
      isDark ? neo.AppTheme.okFillBorderDark : neo.AppTheme.okFillBorderLight;

  /// Road illustration: finished part and dashes.
  static Color get roadDone =>
      isDark ? neo.AppTheme.roadDoneDark : neo.AppTheme.roadDoneLight;
  static Color get roadDash =>
      isDark ? neo.AppTheme.roadDashDark : neo.AppTheme.roadDashLight;
  static const Color gpsMoving = neo.AppTheme.gpsMoving;
  static Color get danger =>
      isDark ? neo.AppTheme.dangerDark : neo.AppTheme.dangerLight;
  static Color get late => isDark ? neo.AppTheme.lateDark : neo.AppTheme.lateLight;
  /// Filled delete / logout buttons (text on it: [onDanger]).
  static Color get dangerFill =>
      isDark ? neo.AppTheme.dangerFillDark : neo.AppTheme.dangerFillLight;
  static Color get onDanger =>
      isDark ? neo.AppTheme.onDangerDark : neo.AppTheme.onDangerLight;
  static Color get warningBg =>
      isDark ? neo.AppTheme.warningBgDark : neo.AppTheme.warningBgLight;
  static Color get warningText =>
      isDark ? neo.AppTheme.warningTextDark : neo.AppTheme.warningTextLight;
  static Color get warningIcon =>
      isDark ? neo.AppTheme.warningIconDark : neo.AppTheme.warningIconLight;

  // ── Part 2 tokens (design2/SPEC2.md) ─────────────────────────────────────
  static Color get defect =>
      isDark ? neo.AppTheme.defectDark : neo.AppTheme.defectLight;
  static Color get onDefect =>
      isDark ? neo.AppTheme.onDefectDark : neo.AppTheme.onDefectLight;
  /// Selected Гэмтэл and defect circles (text on it: [onDefect]).
  static Color get defectFill =>
      isDark ? neo.AppTheme.defectFillDark : neo.AppTheme.defectFillLight;
  static Color get defectBg =>
      isDark ? neo.AppTheme.defectBgDark : neo.AppTheme.defectBgLight;
  static Color get segmentBg =>
      isDark ? neo.AppTheme.segmentBgDark : neo.AppTheme.segmentBgLight;
  static Color get segmentOn =>
      isDark ? neo.AppTheme.segmentOnDark : neo.AppTheme.segmentOnLight;
  static Color get plateBg =>
      isDark ? neo.AppTheme.plateBgDark : neo.AppTheme.plateBgLight;
  static const Color plateInk = neo.AppTheme.plateInk;
  static const Color snackBg = neo.AppTheme.snackBg;
  static const Color snackSuccess = neo.AppTheme.snackSuccess;
  /// Error snack / alert. Dark: the softer dangerFill, not a glaring red.
  static Color get dangerSnack =>
      isDark ? neo.AppTheme.dangerFillDark : neo.AppTheme.dangerSnack;
  static const Color warningSnack = neo.AppTheme.warningSnack;

  /// Progress track drawn on a tint box (light: nav pill, dark: page).
  static Color get trackOnTint => isDark ? screenBg : navPill;

  // ── Legacy accent names ──────────────────────────────────────────────────
  // `neon` is used both as a fill and as an icon/text colour, so it must
  // follow the mode (light #96191F, dark #FF9C97). `neonDark` is used as a
  // fill behind white text, so it maps to hero.
  static Color get neon => accent;
  static Color get neonDim => accent;
  static Color get neonDark => hero;
  static Color get neonBright => accent;

  static const Color darkBg = neo.AppTheme.darkBg;
  static const Color darkCard = neo.AppTheme.darkCard;
  static const Color darkMuted = neo.AppTheme.darkMuted;
  static const Color darkBorder = neo.AppTheme.darkBorder;
  static const Color lightBg = neo.AppTheme.lightBg;
  static const Color lightCard = neo.AppTheme.lightCard;
  static const Color lightMuted = neo.AppTheme.lightMuted;
  static const Color lightBorder = neo.AppTheme.lightBorder;
  static const Color ink = neo.AppTheme.inkSoft;

  static ThemeData get materialLight => neo.AppTheme.light;
  static ThemeData get materialDark => neo.AppTheme.dark;
  static List<Color> get headerGradient => neo.AppTheme.headerGradient;
  static List<Color> get headerGradientDark => neo.AppTheme.headerGradientDark;

  // ── Adaptive surfaces / text ─────────────────────────────────────────────
  static Color get screenBg => isDark ? darkBg : lightBg;
  static Color get cardBg => card;
  static Color get darkText => text;
  static Color get mutedText => muted;
  static Color get labelColor => mutedText;
  static Color get borderColor => line;
  static Color get navBg =>
      isDark ? neo.AppTheme.navBarDark : neo.AppTheme.navBarLight;
  static Color get blockedBg =>
      isDark ? neo.AppTheme.blockedBgDark : neo.AppTheme.blockedBgLight;
  static Color get blockedFg =>
      isDark ? neo.AppTheme.blockedFgDark : neo.AppTheme.blockedFgLight;
  static Color get navInactive => mutedText;
  static Color get lightGrey => cardBg;
  static Color get logoutBg => cardBg;
  static Color get lightTeal => tint;
  static Color get onNeon => onAccent;

  static Color get primaryTeal => accent;
  static Color get goldAccent => accent;
  // Status text for approved / finished: neutral ok, never the red accent.
  static Color get finishedGreen => ok;

  static BoxDecoration cardDecoration({double radius = 16}) => BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      );

  static TextStyle get sectionTitle => GoogleFonts.onest(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: darkText,
      );

  static TextStyle get cardTitle => GoogleFonts.onest(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: darkText,
      );

  static TextStyle get labelStyle => GoogleFonts.onest(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.2,
        color: labelColor,
      );

  /// Narrow / minimal inputs (Brigad-style).
  static InputDecoration inputDecoration({
    required String hint,
    Widget? prefixIcon,
    Widget? suffixIcon,
    int maxLines = 1,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.onest(color: mutedText, fontSize: 13),
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: isDark ? darkBg : const Color(0xFFF7FAF9),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: neon, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: danger, width: 1),
      ),
    );
  }

  static ButtonStyle get primaryButtonStyle => FilledButton.styleFrom(
        backgroundColor: neon,
        disabledBackgroundColor: neon.withValues(alpha: 0.45),
        foregroundColor: onNeon,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );

  static ButtonStyle get outlinedButtonStyle => OutlinedButton.styleFrom(
        foregroundColor: neon,
        backgroundColor: Colors.transparent,
        side: BorderSide(color: neon.withValues(alpha: 0.4)),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        minimumSize: const Size(0, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );
}
