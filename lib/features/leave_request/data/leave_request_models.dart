import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';

class LeaveRequestItem {
  const LeaveRequestItem({
    required this.id,
    required this.leaveType,
    required this.status,
    this.startAt,
    this.endAt,
    this.startDate,
    this.endDate,
    this.totalHours,
    this.reason,
    this.reviewNote,
  });

  final String id;
  final String leaveType;
  final String status;
  final String? startAt;
  final String? endAt;
  final String? startDate;
  final String? endDate;
  final dynamic totalHours;
  final String? reason;
  final String? reviewNote;

  factory LeaveRequestItem.fromJson(Map<String, dynamic> json) {
    return LeaveRequestItem(
      id: json['id']?.toString() ?? '',
      leaveType: json['leave_type']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      startAt: json['start_at']?.toString(),
      endAt: json['end_at']?.toString(),
      startDate: json['start_date']?.toString(),
      endDate: json['end_date']?.toString(),
      totalHours: json['total_hours'],
      reason: json['reason']?.toString(),
      reviewNote: json['review_note']?.toString(),
    );
  }

  String typeLabel() {
    switch (leaveType) {
      case 'paid':
        return 'Цалинтай';
      case 'unpaid':
        return 'Цалингүй';
      default:
        return leaveType.isEmpty ? '—' : leaveType;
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

  String formatRange(DateFormat displayFmt) {
    if (startAt != null && endAt != null) {
      try {
        final start = DateTime.parse(startAt!).toLocal();
        final end = DateTime.parse(endAt!).toLocal();
        return '${displayFmt.format(start)} → ${displayFmt.format(end)}';
      } catch (_) {}
    }
    return '${startDate ?? '—'} → ${endDate ?? '—'}';
  }
}

class LeaveCreatePayload {
  const LeaveCreatePayload({
    required this.leaveType,
    required this.startAt,
    required this.endAt,
    required this.reason,
  });

  final String leaveType;
  final DateTime startAt;
  final DateTime endAt;
  final String reason;

  Map<String, dynamic> toJson() {
    return {
      'leave_type': leaveType,
      'start_at': startAt.toIso8601String(),
      'end_at': endAt.toIso8601String(),
      'start_date': DateFormat('yyyy-MM-dd').format(startAt),
      'end_date': DateFormat('yyyy-MM-dd').format(endAt),
      'start_time': DateFormat('HH:mm').format(startAt),
      'end_time': DateFormat('HH:mm').format(endAt),
      'reason': reason,
    };
  }
}

class LeaveSubmitResult {
  const LeaveSubmitResult({
    required this.ok,
    this.message,
  });

  final bool ok;
  final String? message;
}
