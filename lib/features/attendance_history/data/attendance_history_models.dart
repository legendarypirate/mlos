import 'package:flutter/material.dart';
import 'package:skyradio/color/color.dart';

const _weekdaysMn = [
  'Даваа',
  'Мягмар',
  'Лхагва',
  'Пүрэв',
  'Баасан',
  'Бямба',
  'Ням',
];

class AttendanceHistoryItem {
  const AttendanceHistoryItem({
    required this.id,
    required this.workDate,
    required this.status,
    this.checkInAt,
    this.checkOutAt,
    this.lateMinutes,
  });

  final String id;
  final String workDate;
  final String status;
  final String? checkInAt;
  final String? checkOutAt;
  final int? lateMinutes;

  factory AttendanceHistoryItem.fromJson(Map<String, dynamic> json) {
    return AttendanceHistoryItem(
      id: json['id']?.toString() ?? '',
      workDate: json['workDate']?.toString() ?? '',
      status: json['status']?.toString() ?? '',
      checkInAt: json['checkInAt']?.toString(),
      checkOutAt: json['checkOutAt']?.toString(),
      lateMinutes: _asInt(json['lateMinutes']),
    );
  }

  DateTime? get workDay {
    final raw = workDate.length >= 10 ? workDate.substring(0, 10) : workDate;
    final parts = raw.split('-');
    if (parts.length != 3) return null;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null || month == null || day == null) return null;
    return DateTime(year, month, day);
  }

  String dateLabel() {
    final day = workDay;
    if (day == null) return workDate;
    return '${day.month}-р сарын ${day.day}, ${_weekdaysMn[day.weekday - 1]}';
  }

  String totalLabel() {
    final minutes = workedMinutes();
    if (minutes == null) return 'Нийт: --';
    final hours = minutes ~/ 60;
    final rest = minutes % 60;
    return 'Нийт: ${hours}ц ${rest.toString().padLeft(2, '0')}м';
  }

  int? workedMinutes() {
    if (checkInAt == null || checkOutAt == null) return null;
    try {
      final start = DateTime.parse(checkInAt!).toLocal();
      final end = DateTime.parse(checkOutAt!).toLocal();
      if (!end.isAfter(start)) return null;
      return end.difference(start).inMinutes;
    } catch (_) {
      return null;
    }
  }

  String shiftRange() => '${_hhmm(checkInAt)} - ${_hhmm(checkOutAt)}';

  String statusLabel() {
    switch (status) {
      case 'present':
        return 'хэвийн';
      case 'late':
        return 'хоцорсон';
      case 'absent':
        return 'тасалсан';
      case 'leave':
        return 'чөлөө';
      case 'half_day':
        return 'хагас өдөр';
      default:
        return status.isEmpty ? '—' : status;
    }
  }

  Color statusColor() {
    switch (status) {
      case 'present':
        return AppTheme.neonDark;
      case 'late':
        return const Color(0xFFE8A317);
      case 'absent':
        return const Color(0xFFED085B);
      case 'leave':
      case 'half_day':
        return AppTheme.neon;
      default:
        return AppTheme.mutedText;
    }
  }

  static String _hhmm(String? iso) {
    if (iso == null || iso.isEmpty || iso == 'null') return '--:--';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final h = dt.hour.toString().padLeft(2, '0');
      final m = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return '--:--';
    }
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }
}

String attendanceMonthKey(DateTime month) {
  final y = month.year.toString();
  final m = month.month.toString().padLeft(2, '0');
  return '$y-$m';
}

String attendanceMonthTitle(DateTime month) {
  return '${month.year} оны ${month.month}-р сар';
}
