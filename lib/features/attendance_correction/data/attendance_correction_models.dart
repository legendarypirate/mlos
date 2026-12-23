import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';

class AttendanceCorrectionItem {
  const AttendanceCorrectionItem({
    required this.id,
    required this.correctionType,
    required this.status,
    this.workDate,
    this.requestedCheckInAt,
    this.requestedCheckOutAt,
    this.reason,
    this.reviewNote,
  });

  final String id;
  final String correctionType;
  final String status;
  final String? workDate;
  final String? requestedCheckInAt;
  final String? requestedCheckOutAt;
  final String? reason;
  final String? reviewNote;

  factory AttendanceCorrectionItem.fromJson(Map<String, dynamic> json) {
    return AttendanceCorrectionItem(
      id: json['id']?.toString() ?? '',
      correctionType: json['correction_type']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      workDate: json['work_date']?.toString(),
      requestedCheckInAt: json['requested_check_in_at']?.toString(),
      requestedCheckOutAt: json['requested_check_out_at']?.toString(),
      reason: json['reason']?.toString(),
      reviewNote: json['review_note']?.toString(),
    );
  }

  String typeLabel() {
    switch (correctionType) {
      case 'missed_check_in':
        return 'Ирсэн цаг мартсан';
      case 'missed_check_out':
        return 'Явсан цаг мартсан';
      case 'missed_both':
        return 'Ирсэн/явсан хоёулаа';
      default:
        return correctionType.isEmpty ? '—' : correctionType;
    }
  }

  String statusLabel() {
    switch (status) {
      case 'pending':
        return 'Хүлээгдэж буй';
      case 'approved':
        return 'Зөвшөөрсөн';
      case 'rejected':
        return 'Татгалзсан';
      default:
        return status.isEmpty ? '—' : status;
    }
  }

  Color statusColor() {
    switch (status) {
      case 'approved':
        return AppTheme.finishedGreen;
      case 'rejected':
        return Colors.red;
      default:
        return AppTheme.primaryTeal;
    }
  }

  String formatTimes(DateFormat displayFmt) {
    final parts = <String>[];
    if (requestedCheckInAt != null) {
      try {
        parts.add('Ирсэн: ${displayFmt.format(DateTime.parse(requestedCheckInAt!).toLocal())}');
      } catch (_) {}
    }
    if (requestedCheckOutAt != null) {
      try {
        parts.add('Явсан: ${displayFmt.format(DateTime.parse(requestedCheckOutAt!).toLocal())}');
      } catch (_) {}
    }
    return parts.isEmpty ? (workDate ?? '—') : parts.join(' · ');
  }
}

class AttendanceCorrectionCreatePayload {
  const AttendanceCorrectionCreatePayload({
    required this.workDate,
    required this.correctionType,
    this.requestedCheckInAt,
    this.requestedCheckOutAt,
    required this.reason,
  });

  final DateTime workDate;
  final String correctionType;
  final DateTime? requestedCheckInAt;
  final DateTime? requestedCheckOutAt;
  final String reason;

  Map<String, dynamic> toJson() {
    return {
      'work_date': DateFormat('yyyy-MM-dd').format(workDate),
      'correction_type': correctionType,
      if (requestedCheckInAt != null)
        'requested_check_in_at': requestedCheckInAt!.toUtc().toIso8601String(),
      if (requestedCheckOutAt != null)
        'requested_check_out_at': requestedCheckOutAt!.toUtc().toIso8601String(),
      'reason': reason,
    };
  }
}

class AttendanceCorrectionSubmitResult {
  const AttendanceCorrectionSubmitResult({
    required this.ok,
    this.message,
  });

  final bool ok;
  final String? message;
}
