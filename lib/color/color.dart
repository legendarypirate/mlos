import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config/app_config.dart';
import '../theme/app_theme.dart' as neo;
import '../theme/theme_provider.dart';

export '../theme/app_typography.dart';

/// Legacy brand alias → neo green (Brigad / zam).
class AppColors {
  static const Color primaryColor = neo.AppTheme.neon;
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

/// Compatibility facade: old Road call sites + Brigad neo-green tokens.
/// Surface / text colors adapt to [themeProvider] so light/dark actually switch.
class AppTheme {
  AppTheme._();

  static bool get isDark => themeProvider.isDarkLooking;

  // ── Neo tokens (Brigad) ──────────────────────────────────────────────────
  static const Color neon = neo.AppTheme.neon;
  static const Color neonDim = neo.AppTheme.neonDim;
  static const Color neonDark = neo.AppTheme.neonDark;
  static const Color neonBright = neo.AppTheme.neonBright;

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
  static Color get cardBg => isDark ? darkCard : lightCard;
  static Color get darkText => isDark ? const Color(0xFFF5F5F7) : ink;
  static Color get mutedText => isDark ? darkMuted : lightMuted;
  static Color get labelColor => mutedText;
  static Color get borderColor => isDark ? darkBorder : lightBorder;
  static Color get navBg => cardBg;
  static Color get navInactive => mutedText;
  static Color get lightGrey => cardBg;
  static Color get logoutBg => cardBg;
  static Color get lightTeal =>
      isDark ? const Color(0xFF0D3D32) : const Color(0xFFE6F7F3);
  static Color get onNeon => isDark ? darkBg : Colors.white;

  static const primaryTeal = neon;
  static const goldAccent = neon;
  static const finishedGreen = neonDark;

  static BoxDecoration cardDecoration({double radius = 16}) => BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor),
      );

  static TextStyle get sectionTitle => GoogleFonts.nunito(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: darkText,
      );

  static TextStyle get cardTitle => GoogleFonts.nunito(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: darkText,
      );

  static TextStyle get labelStyle => GoogleFonts.nunito(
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
      hintStyle: GoogleFonts.nunito(color: mutedText, fontSize: 13),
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
        borderSide: const BorderSide(color: neon, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFED085B), width: 1),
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
