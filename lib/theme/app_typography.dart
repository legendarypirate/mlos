import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_theme.dart';

/// Single source of truth for Nunito type scale across the app.
///
/// Prefer [AppText] in UI. Prefer [AppTypography.style] when you need a [TextStyle].
class AppTypography {
  AppTypography._();

  // Compact mobile scale — one ladder used everywhere.
  static const double display = 22;
  static const double title = 15;
  static const double subtitle = 13.5;
  static const double body = 13;
  static const double caption = 12;
  static const double label = 11;
  static const double micro = 10;

  static const double lineTight = 1.2;
  static const double lineNormal = 1.35;

  static String? get fontFamily => GoogleFonts.nunito().fontFamily;

  static TextStyle style(
    AppTextVariant variant, {
    Color? color,
    FontWeight? weight,
    double? height,
    TextDecoration? decoration,
    FontStyle? fontStyle,
  }) {
    final token = _token(variant);
    return GoogleFonts.nunito(
      fontSize: token.size,
      fontWeight: weight ?? token.weight,
      height: height ?? token.height,
      letterSpacing: token.letterSpacing,
      color: color,
      decoration: decoration,
      fontStyle: fontStyle,
    );
  }

  static TextTheme textTheme({required Color ink}) {
    TextStyle role(AppTextVariant v, {FontWeight? weight}) =>
        style(v, color: ink, weight: weight);

    return TextTheme(
      displayLarge: role(AppTextVariant.display, weight: FontWeight.w800),
      displayMedium: role(AppTextVariant.display, weight: FontWeight.w800),
      displaySmall: role(AppTextVariant.display, weight: FontWeight.w700),
      headlineLarge: role(AppTextVariant.title, weight: FontWeight.w800),
      headlineMedium: role(AppTextVariant.title, weight: FontWeight.w700),
      headlineSmall: role(AppTextVariant.title, weight: FontWeight.w700),
      titleLarge: role(AppTextVariant.title, weight: FontWeight.w700),
      titleMedium: role(AppTextVariant.subtitle, weight: FontWeight.w700),
      titleSmall: role(AppTextVariant.subtitle, weight: FontWeight.w600),
      bodyLarge: role(AppTextVariant.body, weight: FontWeight.w500),
      bodyMedium: role(AppTextVariant.body),
      bodySmall: role(AppTextVariant.caption),
      labelLarge: role(AppTextVariant.subtitle, weight: FontWeight.w700),
      labelMedium: role(AppTextVariant.label, weight: FontWeight.w600),
      labelSmall: role(AppTextVariant.micro, weight: FontWeight.w600),
    );
  }

  static _TypeToken _token(AppTextVariant variant) {
    switch (variant) {
      case AppTextVariant.display:
        return const _TypeToken(display, FontWeight.w800, lineTight, -0.3);
      case AppTextVariant.title:
        return const _TypeToken(title, FontWeight.w700, lineTight, -0.1);
      case AppTextVariant.subtitle:
        return const _TypeToken(subtitle, FontWeight.w600, lineNormal, 0);
      case AppTextVariant.body:
        return const _TypeToken(body, FontWeight.w500, lineNormal, 0);
      case AppTextVariant.caption:
        return const _TypeToken(caption, FontWeight.w500, lineNormal, 0.05);
      case AppTextVariant.label:
        return const _TypeToken(label, FontWeight.w600, lineNormal, 0.1);
      case AppTextVariant.micro:
        return const _TypeToken(micro, FontWeight.w600, lineNormal, 0.15);
      case AppTextVariant.button:
        return const _TypeToken(subtitle, FontWeight.w700, lineTight, 0.1);
    }
  }
}

enum AppTextVariant {
  display,
  title,
  subtitle,
  body,
  caption,
  label,
  micro,
  button,
}

class _TypeToken {
  const _TypeToken(this.size, this.weight, this.height, this.letterSpacing);
  final double size;
  final FontWeight weight;
  final double height;
  final double letterSpacing;
}

/// Dynamic text — always Nunito + shared scale from [AppTypography].
///
/// ```dart
/// AppText('Hello', variant: AppTextVariant.title)
/// AppText('Secondary', muted: true)
/// AppText.title('Section')
/// ```
class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.variant = AppTextVariant.body,
    this.color,
    this.muted = false,
    this.weight,
    this.maxLines,
    this.overflow,
    this.textAlign,
    this.softWrap,
    this.height,
    this.decoration,
  });

  final String data;
  final AppTextVariant variant;
  final Color? color;
  final bool muted;
  final FontWeight? weight;
  final int? maxLines;
  final TextOverflow? overflow;
  final TextAlign? textAlign;
  final bool? softWrap;
  final double? height;
  final TextDecoration? decoration;

  const AppText.display(
    String data, {
    Key? key,
    Color? color,
    bool muted = false,
    FontWeight? weight,
    int? maxLines,
    TextOverflow? overflow,
    TextAlign? textAlign,
  }) : this(
          data,
          key: key,
          variant: AppTextVariant.display,
          color: color,
          muted: muted,
          weight: weight,
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign,
        );

  const AppText.title(
    String data, {
    Key? key,
    Color? color,
    bool muted = false,
    FontWeight? weight,
    int? maxLines,
    TextOverflow? overflow,
    TextAlign? textAlign,
  }) : this(
          data,
          key: key,
          variant: AppTextVariant.title,
          color: color,
          muted: muted,
          weight: weight,
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign,
        );

  const AppText.subtitle(
    String data, {
    Key? key,
    Color? color,
    bool muted = false,
    FontWeight? weight,
    int? maxLines,
    TextOverflow? overflow,
    TextAlign? textAlign,
  }) : this(
          data,
          key: key,
          variant: AppTextVariant.subtitle,
          color: color,
          muted: muted,
          weight: weight,
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign,
        );

  const AppText.body(
    String data, {
    Key? key,
    Color? color,
    bool muted = false,
    FontWeight? weight,
    int? maxLines,
    TextOverflow? overflow,
    TextAlign? textAlign,
  }) : this(
          data,
          key: key,
          variant: AppTextVariant.body,
          color: color,
          muted: muted,
          weight: weight,
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign,
        );

  const AppText.caption(
    String data, {
    Key? key,
    Color? color,
    bool muted = true,
    FontWeight? weight,
    int? maxLines,
    TextOverflow? overflow,
    TextAlign? textAlign,
  }) : this(
          data,
          key: key,
          variant: AppTextVariant.caption,
          color: color,
          muted: muted,
          weight: weight,
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign,
        );

  const AppText.label(
    String data, {
    Key? key,
    Color? color,
    bool muted = false,
    FontWeight? weight,
    int? maxLines,
    TextOverflow? overflow,
    TextAlign? textAlign,
  }) : this(
          data,
          key: key,
          variant: AppTextVariant.label,
          color: color,
          muted: muted,
          weight: weight,
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign,
        );

  const AppText.micro(
    String data, {
    Key? key,
    Color? color,
    bool muted = false,
    FontWeight? weight,
    int? maxLines,
    TextOverflow? overflow,
    TextAlign? textAlign,
  }) : this(
          data,
          key: key,
          variant: AppTextVariant.micro,
          color: color,
          muted: muted,
          weight: weight,
          maxLines: maxLines,
          overflow: overflow,
          textAlign: textAlign,
        );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final resolved = color ??
        (muted
            ? (isDark ? AppTheme.darkMuted : AppTheme.lightMuted)
            : theme.colorScheme.onSurface);

    return Text(
      data,
      maxLines: maxLines,
      overflow: overflow,
      textAlign: textAlign,
      softWrap: softWrap,
      style: AppTypography.style(
        variant,
        color: resolved,
        weight: weight,
        height: height,
        decoration: decoration,
      ),
    );
  }
}
