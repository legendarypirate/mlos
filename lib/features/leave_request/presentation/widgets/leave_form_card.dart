import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/segmented_tabs.dart';

import 'leave_datetime_button.dart';

/// The leave form fields. The send button is the page's fixed main button.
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
    AppTheme.watch(context);
    final hours = calculatedHours;

    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Шинэ хүсэлт'),
          const SizedBox(height: 2),
          Text(
            'Огноо, цаг болон шалтгаанаа оруулна уу',
            style: GoogleFonts.onest(fontSize: 14, color: AppTheme.muted),
          ),
          const SizedBox(height: 16),
          LabeledField(
            label: 'Чөлөөний төрөл',
            child: SegmentedTabs<String>(
              segments: const [('paid', 'Цалинтай'), ('unpaid', 'Цалингүй')],
              selected: leaveType,
              onChanged: onLeaveTypeChanged,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: LeaveDateTimeButton(
                  title: 'Эхлэх',
                  subtitle: 'Эхлэх цаг',
                  value: startAt,
                  onTap: onPickStart,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LeaveDateTimeButton(
                  title: 'Дуусах',
                  subtitle: 'Дуусах цаг',
                  value: endAt,
                  onTap: onPickEnd,
                ),
              ),
            ],
          ),
          if (hours != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.tint,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.timelapse, color: AppTheme.accent, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    'Тооцогдсон: ',
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      color: AppTheme.text,
                    ),
                  ),
                  Text(
                    '${hours.toStringAsFixed(2)} цаг',
                    style: GoogleFonts.onest(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.accent,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          LabeledField(
            label: 'Шалтгаан',
            child: TextFormField(
              controller: reasonController,
              maxLines: 3,
              style: appInputTextStyle,
              decoration: appInputDecoration(
                hint: 'Чөлөө авах шалтгаанаа бичнэ үү...',
              ),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Шалтгаан оруулна уу';
                return null;
              },
            ),
          ),
        ],
      ),
    );
  }
}
