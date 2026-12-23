import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';

import '../../../leave_request/presentation/widgets/leave_datetime_button.dart';

class CorrectionFormCard extends StatelessWidget {
  const CorrectionFormCard({
    super.key,
    required this.formKey,
    required this.reasonController,
    required this.correctionType,
    required this.workDate,
    required this.checkInAt,
    required this.checkOutAt,
    required this.loading,
    required this.onCorrectionTypeChanged,
    required this.onPickWorkDate,
    required this.onPickCheckIn,
    required this.onPickCheckOut,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController reasonController;
  final String correctionType;
  final DateTime? workDate;
  final DateTime? checkInAt;
  final DateTime? checkOutAt;
  final bool loading;
  final ValueChanged<String> onCorrectionTypeChanged;
  final VoidCallback onPickWorkDate;
  final VoidCallback onPickCheckIn;
  final VoidCallback onPickCheckOut;
  final VoidCallback onSubmit;

  bool get _needsCheckIn =>
      correctionType == 'missed_check_in' || correctionType == 'missed_both';

  bool get _needsCheckOut =>
      correctionType == 'missed_check_out' || correctionType == 'missed_both';

  @override
  Widget build(BuildContext context) {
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
                    Icons.access_time_filled,
                    color: AppTheme.primaryTeal,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ирцийн нөхөлт', style: AppTheme.cardTitle),
                      Text(
                        'Мартсан ирсэн/явсан цагаа нөхөн илгээнэ үү',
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
            Text('ТӨРӨЛ', style: AppTheme.labelStyle),
            const SizedBox(height: 6),
            _typeOption('missed_check_in', 'Ирсэн цаг мартсан'),
            const SizedBox(height: 6),
            _typeOption('missed_check_out', 'Явсан цаг мартсан'),
            const SizedBox(height: 6),
            _typeOption('missed_both', 'Ирсэн/явсан хоёулаа'),
            const SizedBox(height: 12),
            Text('АЖЛЫН ӨДӨР', style: AppTheme.labelStyle),
            const SizedBox(height: 6),
            _DateButton(
              title: 'ӨДӨР',
              subtitle: 'Ажлын өдөр',
              value: workDate,
              onTap: onPickWorkDate,
              dateOnly: true,
            ),
            if (_needsCheckIn || _needsCheckOut) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (_needsCheckIn)
                    Expanded(
                      child: LeaveDateTimeButton(
                        title: 'ИРСЭН',
                        subtitle: 'Ирсэн цаг',
                        value: checkInAt,
                        onTap: onPickCheckIn,
                      ),
                    ),
                  if (_needsCheckIn && _needsCheckOut) const SizedBox(width: 8),
                  if (_needsCheckOut)
                    Expanded(
                      child: LeaveDateTimeButton(
                        title: 'ЯВСАН',
                        subtitle: 'Явсан цаг',
                        value: checkOutAt,
                        onTap: onPickCheckOut,
                      ),
                    ),
                ],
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
                hint: 'Яагаад цаг мартсан талаар бичнэ үү...',
              ).copyWith(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
              ),
              validator: (v) {
                if (v == null || v.trim().length < 3) {
                  return 'Шалтгаан дор хаяж 3 тэмдэгт байх ёстой';
                }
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
                    : Icon(Icons.send_rounded, size: 18, color: AppTheme.onNeon),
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

  Widget _typeOption(String value, String label) {
    final selected = correctionType == value;
    return InkWell(
      onTap: () => onCorrectionTypeChanged(value),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.lightTeal : AppTheme.screenBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected ? AppTheme.primaryTeal : AppTheme.borderColor,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 18,
              color: selected ? AppTheme.primaryTeal : AppTheme.mutedText,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppTheme.primaryTeal : AppTheme.darkText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onTap,
    this.dateOnly = false,
  });

  final String title;
  final String subtitle;
  final DateTime? value;
  final VoidCallback onTap;
  final bool dateOnly;

  static final _dateFmt = DateFormat('yyyy-MM-dd');
  static final _dateTimeFmt = DateFormat('MM/dd HH:mm');

  @override
  Widget build(BuildContext context) {
    final display = value == null
        ? 'Сонгох'
        : dateOnly
            ? _dateFmt.format(value!)
            : _dateTimeFmt.format(value!);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppTheme.screenBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: GoogleFonts.nunito(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryTeal,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: GoogleFonts.nunito(fontSize: 11, color: AppTheme.mutedText),
            ),
            const SizedBox(height: 4),
            Text(
              display,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: value == null ? AppTheme.mutedText : AppTheme.darkText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
