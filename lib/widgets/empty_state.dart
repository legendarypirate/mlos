import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

/// Empty list: one icon, the line, an optional second line and action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.action,
    this.padding = const EdgeInsets.symmetric(vertical: 32, horizontal: 8),
  });

  final IconData icon;
  final String title;
  final String? text;
  final Widget? action;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final t = text;
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: AppTheme.muted),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.onest(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.text,
            ),
          ),
          if (t != null) ...[
            const SizedBox(height: 6),
            Text(
              t,
              textAlign: TextAlign.center,
              style: GoogleFonts.onest(
                fontSize: 14,
                height: 20 / 14,
                color: AppTheme.muted,
              ),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    );
  }
}
