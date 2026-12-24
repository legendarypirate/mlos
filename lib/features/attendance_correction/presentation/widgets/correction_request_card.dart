import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/widgets/request_row.dart';
import 'package:skyradio/widgets/status_text.dart';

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
    final reason = item.reason;
    final note = item.reviewNote;
    return RequestRow(
      title: item.typeLabel(),
      status: item.statusLabel(),
      tone: requestStatusTone(item.status),
      lines: [
        item.workDate ?? '—',
        item.formatTimes(displayFmt),
        if (reason != null && reason.isNotEmpty) reason,
      ],
      note: note != null && note.isNotEmpty ? 'Тайлбар: $note' : null,
    );
  }
}
