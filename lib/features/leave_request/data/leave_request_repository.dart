import 'dart:convert';

import 'package:skyradio/services/api_client.dart';

import 'leave_request_models.dart';

class LeaveRequestRepository {
  const LeaveRequestRepository();

  static const _mePath = '/api/v1/leave-requests/mobile/me';
  static const _createPath = '/api/v1/leave-requests/mobile';

  Future<List<LeaveRequestItem>> fetchMine() async {
    try {
      final response = await ApiClient.get(_mePath);
      if (response.statusCode != 200) return const [];
      final json = jsonDecode(response.body);
      if (json['success'] != true) return const [];
      final data = json['data'];
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map((e) => LeaveRequestItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<LeaveSubmitResult> create(LeaveCreatePayload payload) async {
    try {
      final response = await ApiClient.post(
        _createPath,
        body: payload.toJson(),
      );
      final json = jsonDecode(response.body);
      if (response.statusCode == 200 && json['success'] == true) {
        return LeaveSubmitResult(
          ok: true,
          message: json['message']?.toString() ?? 'Амжилттай илгээгдлээ',
        );
      }
      return LeaveSubmitResult(
        ok: false,
        message: json['message']?.toString() ?? 'Илгээхэд алдаа гарлаа',
      );
    } catch (e) {
      return LeaveSubmitResult(ok: false, message: 'Алдаа: $e');
    }
  }
}
