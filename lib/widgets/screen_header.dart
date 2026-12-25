import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/hero_header.dart';
import 'package:skyradio/widgets/notification_bell_button.dart';

/// Brand-colour page header (design2/SPEC2.md → Header).
///
/// - Subpage ([showBack]): back button and a 22px title, with one optional
///   line of details under it.
/// - Bottom-nav page: 28px title, no back button, the bell on the right.
///
/// It reaches behind the status bar even inside a SafeArea (see
/// [HeroHeader]).
class ScreenHeader extends StatelessWidget {
  final String title;
  final bool showBack;
  final Widget? trailing;
  final VoidCallback? onBack;
  final VoidCallback? onLeading;

  /// One line of details under the title.
  final String? subtitle;

  /// Bottom-nav pages show the bell unless this is false.
  final bool showBell;

  /// Replaces the title block (e.g. a license plate).
  final Widget? titleWidget;

  /// Extra content under the title row, inside the hero colour.
  final Widget? bottom;

  const ScreenHeader({
    super.key,
    required this.title,
    this.showBack = false,
    this.trailing,
    this.onBack,
    this.onLeading,
    this.subtitle,
    this.showBell = true,
    this.titleWidget,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final big = !showBack;
    final sub = subtitle;
    final titleBlock = titleWidget ??
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.onest(
                  fontSize: big ? 28 : 22,
                  height: big ? 36 / 28 : 28 / 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: big ? -0.4 : 0,
                  color: AppTheme.heroInk,
                ),
              ),
            ),
            if (sub != null && sub.isNotEmpty)
              Text(
                sub,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.onest(
                  fontSize: 14,
                  height: 20 / 14,
                  color: AppTheme.heroMuted,
                ),
              ),
          ],
        );

    Widget? endButton;
    if (!showBack) {
      if (onLeading != null) {
        endButton = HeroCircleButton(
          icon: Icons.notifications_outlined,
          tooltip: 'Мэдэгдэл',
          onPressed: onLeading,
        );
      } else if (showBell) {
        endButton = const NotificationBellButton(onHero: true);
      }
    }

    return HeroHeader(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                if (showBack) ...[
                  HeroCircleButton.back(
                    onPressed: onBack ?? () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(child: titleBlock),
                if (trailing != null) ...[
                  const SizedBox(width: 12),
                  trailing!,
                ],
                if (endButton != null) ...[
                  const SizedBox(width: 12),
                  endButton,
                ],
              ],
            ),
          ),
          if (bottom != null) bottom!,
        ],
      ),
    );
  }
}
