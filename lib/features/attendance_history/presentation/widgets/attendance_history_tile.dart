import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/status_text.dart';

import '../../data/attendance_history_models.dart';

class AttendanceHistoryTile extends StatelessWidget {
  const AttendanceHistoryTile({super.key, required this.item});

  final AttendanceHistoryItem item;

  StatusTone get _tone => switch (item.status) {
    'present' || 'leave' || 'half_day' => StatusTone.ok,
    'late' => StatusTone.warning,
    'absent' => StatusTone.danger,
    _ => StatusTone.muted,
  };

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.dateLabel(),
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.totalLabel(),
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    height: 19 / 14,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                item.shiftRange(),
                style: GoogleFonts.onest(
                  fontSize: 16,
                  height: 22 / 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              StatusText(item.statusLabel(), tone: _tone),
            ],
          ),
        ],
      ),
    );
  }
}
