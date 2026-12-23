import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';

import '../../data/attendance_correction_models.dart';

class CorrectionRequestCard extends StatelessWidget {
  const CorrectionRequestCard({
    super.key,
    required this.item,
    required this.displayFmt,
  });

  final AttendanceCorrectionItem item;
  final DateFormat displayFmt;

  @override
  Widget build(BuildContext context) {
    final statusColor = item.statusColor();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.cardDecoration(radius: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.lightTeal,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.typeLabel(),
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primaryTeal,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.statusLabel(),
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.calendar_today, size: 14, color: AppTheme.primaryTeal),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.workDate ?? '—',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.darkText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.schedule, size: 14, color: AppTheme.primaryTeal),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  item.formatTimes(displayFmt),
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: AppTheme.mutedText,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          if (item.reason != null && item.reason!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              item.reason!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: AppTheme.mutedText,
                height: 1.35,
              ),
            ),
          ],
          if (item.reviewNote != null && item.reviewNote!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.screenBg,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Тайлбар: ${item.reviewNote}',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  color: AppTheme.mutedText,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
