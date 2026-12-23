import 'dart:convert';

import 'package:skyradio/services/api_client.dart';

import 'team_attendance_models.dart';

class TeamAttendanceRepository {
  const TeamAttendanceRepository();

  static const _teamPath = '/api/v1/attendances/mobile/team';
  static const _eligiblePath = '/api/v1/attendances/mobile/team/eligible';

  Future<bool> fetchEligible() async {
    try {
      final response = await ApiClient.get(_eligiblePath);
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        final data = json['data'];
        if (data is Map && data['eligible'] == true) return true;
      }
    } catch (_) {}
    return false;
  }

  Future<({TeamAttendanceDay? day, String? error})> fetchDay(String workDate) async {
    try {
      final response = await ApiClient.get('$_teamPath?work_date=$workDate');
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true && json['data'] is Map) {
        return (
          day: TeamAttendanceDay.fromJson(Map<String, dynamic>.from(json['data'] as Map)),
          error: null,
        );
      }
      return (
        day: null,
        error: json['message']?.toString() ?? 'Жагсаалт ачаалж чадсангүй',
      );
    } catch (e) {
      return (day: null, error: 'Сүлжээний алдаа: $e');
    }
  }

  Future<({bool ok, String? error})> setPresent({
    required String employeeId,
    required String workDate,
    required bool present,
  }) async {
    try {
      final response = await ApiClient.put(
        _teamPath,
        body: {
          'employee_id': employeeId,
          'work_date': workDate,
          'present': present,
        },
      );
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        return (ok: true, error: null);
      }
      return (ok: false, error: json['message']?.toString() ?? 'Хадгалахад алдаа гарлаа');
    } catch (e) {
      return (ok: false, error: 'Алдаа: $e');
    }
  }
}
