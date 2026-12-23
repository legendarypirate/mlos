import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import 'leave_datetime_button.dart';
import 'leave_type_chip.dart';

class LeaveFormCard extends StatelessWidget {
  const LeaveFormCard({
    super.key,
    required this.formKey,
    required this.reasonController,
    required this.leaveType,
    required this.startAt,
    required this.endAt,
    required this.calculatedHours,
    required this.loading,
    required this.onLeaveTypeChanged,
    required this.onPickStart,
    required this.onPickEnd,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController reasonController;
  final String leaveType;
  final DateTime? startAt;
  final DateTime? endAt;
  final double? calculatedHours;
  final bool loading;
  final ValueChanged<String> onLeaveTypeChanged;
  final VoidCallback onPickStart;
  final VoidCallback onPickEnd;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final hours = calculatedHours;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(radius: 14),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.lightTeal,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.event_busy_outlined,
                    color: AppTheme.primaryTeal,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Шинэ хүсэлт', style: AppTheme.cardTitle),
                      Text(
                        'Огноо, цаг болон шалтгаанаа оруулна уу',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('ЧӨЛӨӨНИЙ ТӨРӨЛ', style: AppTheme.labelStyle),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: LeaveTypeChip(
                    value: 'paid',
                    label: 'Цалинтай',
                    selected: leaveType == 'paid',
                    onTap: () => onLeaveTypeChanged('paid'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LeaveTypeChip(
                    value: 'unpaid',
                    label: 'Цалингүй',
                    selected: leaveType == 'unpaid',
                    onTap: () => onLeaveTypeChanged('unpaid'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: LeaveDateTimeButton(
                    title: 'ЭХЛЭХ',
                    subtitle: 'Эхлэх цаг',
                    value: startAt,
                    onTap: onPickStart,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: LeaveDateTimeButton(
                    title: 'ДУУСАХ',
                    subtitle: 'Дуусах цаг',
                    value: endAt,
                    onTap: onPickEnd,
                  ),
                ),
              ],
            ),
            if (hours != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.lightTeal,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.timelapse,
                      color: AppTheme.primaryTeal,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Тооцогдсон: ',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: AppTheme.darkText,
                      ),
                    ),
                    Text(
                      '${hours.toStringAsFixed(2)} цаг',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryTeal,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            Text('ШАЛТГААН', style: AppTheme.labelStyle),
            const SizedBox(height: 6),
            TextFormField(
              controller: reasonController,
              maxLines: 3,
              style: GoogleFonts.nunito(fontSize: 14, color: AppTheme.darkText),
              decoration: AppTheme.inputDecoration(
                hint: 'Чөлөө авах шалтгаанаа бичнэ үү...',
              ).copyWith(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Шалтгаан оруулна уу';
                return null;
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 44,
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: loading ? null : onSubmit,
                style: AppTheme.primaryButtonStyle,
                icon: loading
                    ? const SizedBox.shrink()
                    : Icon(
                        Icons.send_rounded,
                        size: 18,
                        color: AppTheme.onNeon,
                      ),
                label: loading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppTheme.onNeon,
                        ),
                      )
                    : Text(
                        'Илгээх',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppTheme.onNeon,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
