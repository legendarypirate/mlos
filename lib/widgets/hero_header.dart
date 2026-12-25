import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../color/color.dart';

/// Status bar for screens with the brand hero header: light icons in both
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

/// Hero header block of every redesigned page: hero color, bottom corners
/// radius 28, white text, light status bar icons.
///
/// It reaches behind the status bar in both layouts: without a SafeArea it
/// adds the status bar height itself ([includeTopInset]); inside a SafeArea
/// (most older pages) it paints the gap the SafeArea left above it.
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
    AppTheme.watch(context);
    final top = includeTopInset ? MediaQuery.paddingOf(context).top : 0.0;
    final view = View.maybeOf(context);
    final screenTop =
        view == null ? 0.0 : view.padding.top / view.devicePixelRatio;
    final color = AppTheme.hero;
    return _StatusBarBleed(
      color: color,
      maxGap: screenTop,
      style: heroOverlayStyle(),
      child: Container(
        width: double.infinity,
        padding: padding.copyWith(top: padding.top + top),
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(
            bottom: Radius.circular(28),
          ),
        ),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: AppTheme.heroInk),
          child: IconTheme.merge(
            data: IconThemeData(color: AppTheme.heroInk),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 48 round button on the hero (back, add, ...): heroDeep fill, white icon.
class HeroCircleButton extends StatelessWidget {
  const HeroCircleButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.iconSize = 24,
  });

  /// Back button: chevron, 'Буцах'.
  const HeroCircleButton.back({super.key, required this.onPressed})
      : icon = Icons.chevron_left_rounded,
        tooltip = 'Буцах',
        iconSize = 30;

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppTheme.heroDeep,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: AppTheme.heroInk, size: iconSize),
          ),
        ),
      ),
    );
  }
}

/// Paints [color] into the gap between the screen top and this widget (when
/// a SafeArea above left one) and marks header + gap with [style], so the
/// status bar icons are light over the hero colour.
class _StatusBarBleed extends SingleChildRenderObjectWidget {
  const _StatusBarBleed({
    required this.color,
    required this.maxGap,
    required this.style,
    required super.child,
  });

  final Color color;
  final double maxGap;
  final SystemUiOverlayStyle style;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderStatusBarBleed(color, maxGap, style);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderStatusBarBleed renderObject,
  ) {
    renderObject
      ..color = color
      ..maxGap = maxGap
      ..style = style;
  }
}

class _RenderStatusBarBleed extends RenderProxyBox {
  _RenderStatusBarBleed(this._color, this._maxGap, this._style);

  Color _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  double _maxGap;
  set maxGap(double value) {
    if (value == _maxGap) return;
    _maxGap = value;
    markNeedsPaint();
  }

  SystemUiOverlayStyle _style;
  set style(SystemUiOverlayStyle value) {
    if (value == _style) return;
    _style = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    var gap = 0.0;
    if (_maxGap > 0) {
      final dy = localToGlobal(Offset.zero).dy;
      if (dy > 0.5 && dy <= _maxGap + 0.5) gap = dy;
    }
    final layer = AnnotatedRegionLayer<SystemUiOverlayStyle>(
      _style,
      size: Size(size.width, size.height + gap),
      offset: offset - Offset(0, gap),
    );
    context.pushLayer(layer, (inner, innerOffset) {
      if (gap > 0) {
        inner.canvas.drawRect(
          Rect.fromLTWH(innerOffset.dx, innerOffset.dy - gap, size.width,
              gap + 1),
          Paint()..color = _color,
        );
      }
      super.paint(inner, innerOffset);
    }, offset);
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
    AppTheme.watch(context);
    final url = imageUrl;
    final initials = initialsOf(name);
    final fallback = Center(
      child: initials.isEmpty
          ? Icon(Icons.person_outline, color: AppTheme.avatarInk, size: size * 0.5)
          : Text(
              initials,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: AppTheme.avatarInk,
              ),
            ),
    );
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: AppTheme.avatarBg,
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
