import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

/// Section title: 19px, weight 800.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Semantics(
      header: true,
      child: Text(
        text,
        style: GoogleFonts.onest(
          fontSize: 19,
          height: 26 / 19,
          fontWeight: FontWeight.w800,
          color: AppTheme.text,
        ),
      ),
    );
  }
}

/// Flat row with a 1px line under it (moved from Нүүр and Профайл):
/// icon, 16px title, chevron or a trailing widget.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.icon,
    this.color,
    this.weight,
    this.subtitle,
    this.trailing,
    this.showChevron = true,
    this.divider = true,
    this.minHeight = 56,
    this.mergeSemantics = false,
    this.onTap,
  });

  final String title;
  final IconData? icon;

  /// Colour of the icon and title (default: accent icon, text title).
  final Color? color;
  final FontWeight? weight;
  final String? subtitle;
  final Widget? trailing;
  final bool showChevron;
  final bool divider;
  final double minHeight;

  /// Reads the row and its trailing control (a Switch) as one.
  final bool mergeSemantics;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final sub = subtitle;
    final row = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: minHeight),
          decoration:
              divider
                  ? BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppTheme.line)),
                  )
                  : null,
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, color: color ?? AppTheme.accent, size: 24),
                const SizedBox(width: 14),
              ],
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.onest(
                          fontSize: 16,
                          fontWeight: weight ?? FontWeight.w600,
                          color: color ?? AppTheme.text,
                        ),
                      ),
                      if (sub != null && sub.isNotEmpty)
                        Text(
                          sub,
                          style: GoogleFonts.onest(
                            fontSize: 14,
                            height: 19 / 14,
                            color: AppTheme.muted,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (trailing != null) trailing!,
              if (trailing == null && showChevron)
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.muted,
                  size: 22,
                ),
            ],
          ),
        ),
      ),
    );
    return mergeSemantics ? MergeSemantics(child: row) : row;
  }
}
