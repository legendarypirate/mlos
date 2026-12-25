import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/request_row.dart';

import '../../../leave_request/presentation/widgets/leave_datetime_button.dart';

/// The correction form fields. The send button is the page's fixed main
/// button.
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

  static final _dateFmt = DateFormat('yyyy-MM-dd');

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final date = workDate;
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Ирцийн нөхөлт'),
          const SizedBox(height: 2),
          Text(
            'Мартсан ирсэн/явсан цагаа нөхөн илгээнэ үү',
            style: GoogleFonts.onest(fontSize: 14, color: AppTheme.muted),
          ),
          const SizedBox(height: 16),
          const FieldLabel('Төрөл'),
          const SizedBox(height: 6),
          _typeOption('missed_check_in', 'Ирсэн цаг мартсан'),
          const SizedBox(height: 8),
          _typeOption('missed_check_out', 'Явсан цаг мартсан'),
          const SizedBox(height: 8),
          _typeOption('missed_both', 'Ирсэн/явсан хоёулаа'),
          const SizedBox(height: 18),
          LabeledField(
            label: 'Ажлын өдөр',
            child: PickerField(
              value: date == null ? null : _dateFmt.format(date),
              hint: 'Сонгох',
              icon: Icons.calendar_today_outlined,
              onTap: onPickWorkDate,
            ),
          ),
          if (_needsCheckIn || _needsCheckOut) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                if (_needsCheckIn)
                  Expanded(
                    child: LeaveDateTimeButton(
                      title: 'Ирсэн',
                      subtitle: 'Ирсэн цаг',
                      value: checkInAt,
                      onTap: onPickCheckIn,
                    ),
                  ),
                if (_needsCheckIn && _needsCheckOut) const SizedBox(width: 10),
                if (_needsCheckOut)
                  Expanded(
                    child: LeaveDateTimeButton(
                      title: 'Явсан',
                      subtitle: 'Явсан цаг',
                      value: checkOutAt,
                      onTap: onPickCheckOut,
                    ),
                  ),
              ],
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
                hint: 'Яагаад цаг мартсан талаар бичнэ үү...',
              ),
              validator: (v) {
                if (v == null || v.trim().length < 3) {
                  return 'Шалтгаан дор хаяж 3 тэмдэгт байх ёстой';
                }
                return null;
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _typeOption(String value, String label) {
    return ChoiceRow(
      label: label,
      selected: correctionType == value,
      onTap: () => onCorrectionTypeChanged(value),
    );
  }
}
