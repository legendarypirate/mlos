import 'dart:convert';

import 'package:skyradio/services/api_client.dart';

import 'attendance_history_models.dart';

class AttendanceHistoryRepository {
  const AttendanceHistoryRepository();

  static const _path = '/api/v1/attendances/mobile/history';

  Future<List<AttendanceHistoryItem>> fetchRecent({int limit = 5}) {
    return _fetch('limit=$limit');
  }

  Future<List<AttendanceHistoryItem>> fetchMonth(String month) {
    return _fetch('month=$month');
  }

  Future<List<AttendanceHistoryItem>> _fetch(String query) async {
    try {
      final response = await ApiClient.get('$_path?$query');
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic> || decoded['success'] != true) {
        return const [];
      }
      final payload = unwrapApiPayload(decoded);
      final raw = payload['items'] ?? payload['data'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => AttendanceHistoryItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
