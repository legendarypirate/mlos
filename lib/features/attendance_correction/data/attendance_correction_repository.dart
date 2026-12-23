import 'dart:convert';

import 'package:skyradio/services/api_client.dart';

import 'attendance_correction_models.dart';

class AttendanceCorrectionRepository {
  const AttendanceCorrectionRepository();

  static const _mePath = '/api/v1/attendance-corrections/mobile/me';
  static const _createPath = '/api/v1/attendance-corrections/mobile';

  Future<List<AttendanceCorrectionItem>> fetchMine() async {
    try {
      final response = await ApiClient.get(_mePath);
      if (response.statusCode != 200) return const [];
      final json = jsonDecode(response.body);
      if (json['success'] != true) return const [];
      final data = json['data'];
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map((e) => AttendanceCorrectionItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<AttendanceCorrectionSubmitResult> create(
    AttendanceCorrectionCreatePayload payload,
  ) async {
    try {
      final response = await ApiClient.post(
        _createPath,
        body: payload.toJson(),
      );
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        return AttendanceCorrectionSubmitResult(
          ok: true,
          message: json['message']?.toString() ?? 'Амжилттай илгээгдлээ',
        );
      }
      return AttendanceCorrectionSubmitResult(
        ok: false,
        message: json['message']?.toString() ?? 'Илгээхэд алдаа гарлаа',
      );
    } catch (e) {
      return AttendanceCorrectionSubmitResult(ok: false, message: 'Алдаа: $e');
    }
  }
}
