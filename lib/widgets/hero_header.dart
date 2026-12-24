import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../color/color.dart';

/// Status bar for screens with the green hero header: light icons in both
/// modes. The navigation bar follows the page below.
SystemUiOverlayStyle heroOverlayStyle() {
  final dark = AppTheme.isDark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppTheme.navBg,
    systemNavigationBarIconBrightness:
        dark ? Brightness.light : Brightness.dark,
  );
}

/// Status bar for every other screen: icons follow the theme.
SystemUiOverlayStyle defaultOverlayStyle() {
  final dark = AppTheme.isDark;
  return SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
    statusBarBrightness: dark ? Brightness.dark : Brightness.light,
    systemNavigationBarColor: AppTheme.navBg,
    systemNavigationBarIconBrightness:
        dark ? Brightness.light : Brightness.dark,
  );
}

/// Green header block of the redesigned tabs (Нүүр, Модуль, Профайл):
/// hero color, bottom corners radius 28, white text.
class HeroHeader extends StatelessWidget {
  const HeroHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 24, 20, 26),
    this.includeTopInset = true,
  });

  final Widget child;
  final EdgeInsets padding;

  /// Adds the status bar height on top, so the hero extends behind it.
  final bool includeTopInset;

  @override
  Widget build(BuildContext context) {
    final top = includeTopInset ? MediaQuery.paddingOf(context).top : 0.0;
    return Container(
      width: double.infinity,
      padding: padding.copyWith(top: padding.top + top),
      decoration: BoxDecoration(
        color: AppTheme.hero,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(color: Colors.white),
        child: child,
      ),
    );
  }
}

/// Round avatar used in the hero: the photo, or initials when there is none.
class HeroAvatar extends StatelessWidget {
  const HeroAvatar({
    super.key,
    required this.name,
    this.imageUrl,
    this.size = 46,
    this.fontSize = 16,
  });

  final String name;
  final String? imageUrl;
  final double size;
  final double fontSize;

  /// "Б. Тэмүүлэн" → "ТБ": first letter of the given name, then the initial.
  static String initialsOf(String name) {
    final words = name
        .split(RegExp(r'[\s.]+'))
        .where((w) => w.trim().isNotEmpty)
        .toList();
    if (words.isEmpty) return '';
    if (words.length == 1) return words.first.characters.first.toUpperCase();
    return (words.last.characters.first + words.first.characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    final initials = initialsOf(name);
    final fallback = Center(
      child: initials.isEmpty
          ? Icon(Icons.person_outline, color: AppTheme.hero, size: size * 0.5)
          : Text(
              initials,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: AppTheme.hero,
              ),
            ),
    );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        clipBehavior: Clip.antiAlias,
        child: url != null && url.isNotEmpty
            ? Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              )
            : fallback,
      ),
    );
  }
}
