import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/widgets/request_row.dart';
import 'package:skyradio/widgets/status_text.dart';

import '../../data/leave_request_models.dart';

class LeaveRequestCard extends StatelessWidget {
  const LeaveRequestCard({
    super.key,
    required this.item,
    required this.displayFmt,
  });

  final LeaveRequestItem item;
  final DateFormat displayFmt;

  @override
  Widget build(BuildContext context) {
    final note = item.reviewNote;
    return RequestRow(
      title: item.typeLabel(),
      status: item.statusLabel(),
      tone: requestStatusTone(item.status),
      lines: [
        item.formatRange(displayFmt),
        '${item.totalHours ?? '0'} цаг • ${item.reason ?? ''}',
      ],
      note: note != null && note.isNotEmpty ? 'Тайлбар: $note' : null,
    );
  }
}
