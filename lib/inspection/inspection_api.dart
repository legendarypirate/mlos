import 'dart:convert';

import '../services/api_client.dart';

class ChecklistReferenceMeta {
  final Map<String, String> images;
  final Map<String, String> comments;

  const ChecklistReferenceMeta({
    this.images = const {},
    this.comments = const {},
  });
}

class InspectionApi {
  static Future<List<Map<String, dynamic>>> equipmentOptions() async {
    final res = await ApiClient.get('/api/v1/equipment/mobile/options');
    if (res.statusCode < 200 || res.statusCode >= 300) return const [];
    final json = jsonDecode(res.body);
    if (json is Map<String, dynamic> && json['success'] == true) {
      final data = json['data'];
      if (data is List) {
        return data.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }

  static Future<List<Map<String, dynamic>>> drivers() async {
    final res = await ApiClient.get('/api/v1/equipment/mobile/drivers');
    if (res.statusCode < 200 || res.statusCode >= 300) return const [];
    final json = jsonDecode(res.body);
    if (json is Map<String, dynamic> && json['success'] == true) {
      final data = json['data'];
      if (data is List) {
        return data.whereType<Map<String, dynamic>>().toList();
      }
    }
    return const [];
  }

  /// Returns `null` when the request failed so callers can keep a local fallback.
  /// An empty list means the admin catalog is empty on purpose.
  static Future<List<String>?> routes() async {
    final res = await ApiClient.get('/api/v1/equipment/mobile/routes');
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    final json = jsonDecode(res.body);
    if (json is! Map<String, dynamic> || json['success'] != true) return null;
    final data = json['data'];
    if (data is! List) return null;
    final names = <String>[];
    for (final row in data) {
      if (row is String) {
        final name = row.trim();
        if (name.isNotEmpty) names.add(name);
        continue;
      }
      if (row is Map) {
        final name = (row['name'] ?? '').toString().trim();
        if (name.isNotEmpty) names.add(name);
      }
    }
    return names;
  }

  static Future<ChecklistReferenceMeta> checklistReferenceMeta(
    String equipmentId,
  ) async {
    final res = await ApiClient.get(
      '/api/v1/equipment/mobile/$equipmentId/checklist-images',
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      return const ChecklistReferenceMeta();
    }
    final json = jsonDecode(res.body);
    if (json is! Map<String, dynamic> || json['success'] != true) {
      return const ChecklistReferenceMeta();
    }
    final data = json['data'];
    if (data is! List) return const ChecklistReferenceMeta();

    final images = <String, String>{};
    final comments = <String, String>{};
    for (final row in data.whereType<Map>()) {
      final key =
          row['itemKey']?.toString() ?? row['item_key']?.toString() ?? '';
      if (key.isEmpty) continue;
      final image =
          row['imageUrl']?.toString() ?? row['image_url']?.toString() ?? '';
      final comment = row['comment']?.toString() ?? '';
      if (image.isNotEmpty) images[key] = image;
      if (comment.trim().isNotEmpty) comments[key] = comment.trim();
    }
    return ChecklistReferenceMeta(images: images, comments: comments);
  }

  static Future<List<Map<String, dynamic>>> listHandovers({
    int page = 1,
    int limit = 30,
  }) async {
    final res = await ApiClient.get(
      '/api/v1/equipment/mobile/handovers?page=$page&limit=$limit',
    );
    if (res.statusCode < 200 || res.statusCode >= 300) return const [];
    final json = jsonDecode(res.body);
    if (json is! Map<String, dynamic> || json['success'] != true) return const [];
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      final items = data['items'];
      if (items is List) {
        return items.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
    }
    return const [];
  }

  static Future<Map<String, dynamic>?> getHandover(String id) async {
    if (id.isEmpty) return null;
    final res = await ApiClient.get('/api/v1/equipment/mobile/handovers/$id');
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    final json = jsonDecode(res.body);
    if (json is! Map<String, dynamic> || json['success'] != true) return null;
    final data = json['data'];
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return null;
  }

  /// Persists a completed handover (`equipment_handovers`). Returns server row id.
  static Future<String?> submitHandover({
    required String equipmentId,
    required String kind,
    String? comment,
    String? completedAtIso,
    Map<String, dynamic>? payload,
  }) async {
    if (equipmentId.isEmpty) return null;
    final body = <String, dynamic>{
      'equipmentId': equipmentId,
      'kind': kind,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      if (completedAtIso != null && completedAtIso.isNotEmpty)
        'completedAt': completedAtIso,
      if (payload != null) 'payload': payload,
    };
    final res = await ApiClient.post(
      '/api/v1/equipment/mobile/handovers',
      body: body,
    );
    if (res.statusCode < 200 || res.statusCode >= 300) return null;
    final json = jsonDecode(res.body.isNotEmpty ? res.body : '{}');
    if (json is! Map<String, dynamic> || json['success'] != true) return null;
    final data = json['data'];
    if (data is Map<String, dynamic>) {
      return data['id']?.toString();
    }
    if (data is Map) {
      return data['id']?.toString();
    }
    return null;
  }
}
