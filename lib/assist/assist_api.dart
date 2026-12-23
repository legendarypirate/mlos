import 'dart:convert';

import '../config/app_config.dart';
import '../services/api_client.dart';

class AssistApiException implements Exception {
  AssistApiException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AssistApi {
  static String assetUrl(String? path) {
    if (path == null || path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '${AppConfig.apiBaseUrl}${path.startsWith('/') ? path : '/$path'}';
  }

  /// Nest TransformInterceptor wraps payloads as `{ success, data }`.
  static Map<String, dynamic> unwrap(Map<String, dynamic> map) {
    if (map['success'] == true && map.containsKey('data')) {
      final data = map['data'];
      if (data is Map<String, dynamic>) return data;
      return {'data': data};
    }
    return map;
  }

  static Map<String, dynamic> _decode(dynamic body, int status) {
    final map = jsonDecode(body is String && body.isNotEmpty ? body : '{}');
    if (map is! Map<String, dynamic>) {
      throw AssistApiException('Invalid response');
    }
    if (status >= 400) {
      final nested = map['data'];
      final message = map['message'] ??
          (nested is Map ? nested['message'] : null) ??
          'HTTP $status';
      throw AssistApiException(message.toString());
    }
    return unwrap(map);
  }

  static Future<Map<String, dynamic>> get(String path) async {
    final res = await ApiClient.get(path);
    return _decode(res.body, res.statusCode);
  }

  static Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final res = await ApiClient.post(path, body: body);
    return _decode(res.body, res.statusCode);
  }

  static Future<List<dynamic>> fetchCatalogServices() async {
    final res = await get('/api/v1/assist/catalog/services');
    final raw = res['data'] ?? res;
    if (raw is List) return raw;
    return const [];
  }

  static Future<Map<String, dynamic>> fetchSession() async {
    return get('/api/v1/assist/tenant/session');
  }

  static Future<Map<String, dynamic>> lookupEquipmentByPlate(String plate) async {
    final encoded = Uri.encodeQueryComponent(plate.trim());
    final res = await get(
      '/api/v1/assist/tenant/equipment-by-plate?plate=$encoded',
    );
    if (res['found'] != true || res['equipment'] == null) {
      throw AssistApiException(
        res['message']?.toString() ??
            'Энэ техник танай компанид бүртгэлгүй байна.',
      );
    }
    return Map<String, dynamic>.from(res['equipment'] as Map);
  }

  static Future<Map<String, dynamic>> createCall({
    required int serviceId,
    required double lat,
    required double lng,
    required int equipmentId,
    required int tenantId,
    String? plateNumber,
    String? note,
  }) async {
    final res = await post(
      '/api/v1/assist/tenant/calls',
      body: {
        'serviceId': serviceId,
        'lat': lat,
        'lng': lng,
        'equipmentId': equipmentId,
        'tenantId': tenantId,
        if (plateNumber != null && plateNumber.isNotEmpty)
          'plateNumber': plateNumber,
        'note': note,
      },
    );
    final raw = res['call'];
    if (raw is! Map) {
      throw AssistApiException('Дуудлага үүсгэж чадсангүй');
    }
    return Map<String, dynamic>.from(raw);
  }

  static Future<Map<String, dynamic>> cancelCall(int id) async {
    final res = await post('/api/v1/assist/tenant/calls/$id/cancel');
    final raw = res['call'];
    if (raw is! Map) {
      throw AssistApiException('Цуцлахад алдаа гарлаа');
    }
    return Map<String, dynamic>.from(raw);
  }

  static Future<Map<String, dynamic>> submitReview({
    required int callId,
    required int rating,
    String? review,
  }) async {
    final res = await post(
      '/api/v1/assist/tenant/calls/$callId/review',
      body: {
        'rating': rating,
        if (review != null && review.isNotEmpty) 'review': review,
      },
    );
    final raw = res['call'];
    if (raw is! Map) {
      throw AssistApiException('Үнэлгээ илгээхэд алдаа гарлаа');
    }
    return Map<String, dynamic>.from(raw);
  }

  static Future<Map<String, dynamic>> fetchCall(int id) async {
    final res = await get('/api/v1/assist/tenant/calls/$id');
    final raw = res['call'];
    if (raw is! Map) {
      throw AssistApiException('Дуудлага олдсонгүй');
    }
    return Map<String, dynamic>.from(raw);
  }

  static Future<List<Map<String, dynamic>>> fetchNearby({
    required double lat,
    required double lng,
    double radiusKm = 25,
    int? serviceId,
  }) async {
    final q = StringBuffer(
      '/api/v1/assist/tenant/nearby-service-men?lat=$lat&lng=$lng&radiusKm=$radiusKm',
    );
    if (serviceId != null) q.write('&serviceId=$serviceId');
    final res = await get(q.toString());
    return ((res['data'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<List<Map<String, dynamic>>> fetchHistory() async {
    final res = await get('/api/v1/assist/tenant/calls');
    return ((res['data'] as List?) ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}
