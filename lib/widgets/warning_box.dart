import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

/// Yellow warning box (moved from Нүүр).
///
/// Default: icon and text, with an optional full-width action button under
/// it (Нүүр). [compact] puts a short action on the right and makes the whole
/// box the button (e.g. the missing handover video).
class WarningBox extends StatelessWidget {
  const WarningBox({
    super.key,
    required this.text,
    this.title,
    this.icon = Icons.warning_amber_rounded,
    this.actionLabel,
    this.onAction,
    this.compact = false,
  });

  final String text;
  final String? title;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return compact ? _compact() : _full();
  }

  Widget _texts() {
    final t = title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (t != null)
          Text(
            t,
            style: GoogleFonts.onest(
              fontSize: 16,
              height: 21 / 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.warningText,
            ),
          ),
        Text(
          text,
          style: GoogleFonts.onest(
            fontSize: t != null ? 14 : 15,
            height: t != null ? 19 / 14 : 21 / 15,
            fontWeight: FontWeight.w500,
            color: AppTheme.warningText,
          ),
        ),
      ],
    );
  }

  Widget _full() {
    final label = actionLabel;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.warningBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: AppTheme.warningIcon, size: 26),
              const SizedBox(width: 12),
              Expanded(child: _texts()),
            ],
          ),
          if (label != null) ...[
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FilledButton(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.hero,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.onest(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _compact() {
    final label = actionLabel;
    return Material(
      color: AppTheme.warningBg,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onAction,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Icon(icon, color: AppTheme.warningIcon, size: 26),
                const SizedBox(width: 12),
                Expanded(child: _texts()),
                if (label != null) ...[
                  const SizedBox(width: 12),
                  Text(
                    label,
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      // warningBg is light in both modes, so use the dark
                      // hero colour, not the (light in dark mode) accent.
                      color: AppTheme.hero,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
