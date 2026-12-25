import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import 'status_text.dart';

/// One earlier request in a list: title, status in words, detail lines and
/// an optional reviewer note. Flat row with a line under it.
class RequestRow extends StatelessWidget {
  const RequestRow({
    super.key,
    required this.title,
    required this.status,
    required this.tone,
    this.lines = const [],
    this.note,
    this.onTap,
  });

  final String title;
  final String status;
  final StatusTone tone;
  final List<String> lines;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final n = note;
    final body = Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              StatusText(status, tone: tone),
            ],
          ),
          for (final l in lines)
            if (l.trim().isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  l,
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    height: 20 / 14,
                    color: AppTheme.muted,
                  ),
                ),
              ),
          if (n != null && n.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                n,
                style: GoogleFonts.onest(
                  fontSize: 14,
                  height: 20 / 14,
                  color: AppTheme.text,
                ),
              ),
            ),
        ],
      ),
    );
    if (onTap == null) return body;
    return InkWell(onTap: onTap, child: body);
  }
}

/// One option of a short single-choice list: radio, label; 52 high.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? AppTheme.tint : AppTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected ? AppTheme.accent : AppTheme.controlBorder,
            width: selected ? 2 : 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 22,
                    color: selected ? AppTheme.accent : AppTheme.muted,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        height: 22 / 16,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: AppTheme.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
