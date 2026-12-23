import 'dart:convert';

import 'api_client.dart';
import '../utils/api_error_message.dart';

/// Fuel API for the tenant road app (mobile JWT).
///
/// Web routes like `/api/v1/fuel/tanks` require a web session JWT and return
/// 401 for `mobile_login` tokens — use `/api/v1/fuel/mobile/*` instead.
class FuelService {
  static List<Map<String, dynamic>> _asList(dynamic data) {
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    if (data is Map) {
      final map = Map<String, dynamic>.from(data);
      for (final key in ['items', 'rows', 'data', 'equipment', 'tanks']) {
        final nested = map[key];
        if (nested is List) {
          return nested
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      }
    }
    return const [];
  }

  static Map<String, dynamic> _decodeBody(String body) {
    final decoded = jsonDecode(body.isNotEmpty ? body : '{}');
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return const {};
  }

  static Never _fail(String fallback, Map<String, dynamic> json, int statusCode) {
    final nested = json['data'];
    final raw = json['message']?.toString() ??
        (nested is Map ? nested['message']?.toString() : null);
    throw ApiException(
      sanitizeApiMessage(raw, fallback: fallback, statusCode: statusCode),
      status: statusCode,
      code: json['code']?.toString(),
    );
  }

  /// One call: equipment + tanks + drivers + projects.
  static Future<Map<String, List<Map<String, dynamic>>>> loadOptions() async {
    final res = await ApiClient.get('/api/v1/fuel/mobile/options');
    if (res.statusCode < 200 || res.statusCode >= 300) {
      _fail('Мэдээлэл ачаалахад алдаа гарлаа', _decodeBody(res.body), res.statusCode);
    }
    final json = _decodeBody(res.body);
    final data = json['success'] == true ? json['data'] : json;
    if (data is! Map) {
      throw ApiException('Серверийн алдаа гарлаа');
    }
    final map = Map<String, dynamic>.from(data);
    return {
      'equipment': _asList(map['equipment']),
      'tanks': _asList(map['tanks']),
      'employees': _asList(map['employees']),
      'projects': _asList(map['projects']),
    };
  }

  static Future<List<Map<String, dynamic>>> activeTanks() async {
    final opts = await loadOptions();
    return opts['tanks'] ?? const [];
  }

  static Future<List<Map<String, dynamic>>> equipment() async {
    final opts = await loadOptions();
    return opts['equipment'] ?? const [];
  }

  static Future<List<Map<String, dynamic>>> users() async {
    final opts = await loadOptions();
    return opts['employees'] ?? const [];
  }

  static Future<List<Map<String, dynamic>>> projects() async {
    final opts = await loadOptions();
    return opts['projects'] ?? const [];
  }

  static Future<Map<String, dynamic>> createIssue(
    Map<String, dynamic> body,
  ) async {
    final res = await ApiClient.post('/api/v1/fuel/mobile/issues', body: body);
    final json = _decodeBody(res.body);
    if (res.statusCode >= 200 &&
        res.statusCode < 300 &&
        json['success'] == true &&
        json['data'] is Map) {
      return Map<String, dynamic>.from(json['data'] as Map);
    }
    _fail('Олголт үүсгэхэд алдаа гарлаа', json, res.statusCode);
  }

  static Future<Map<String, dynamic>> createTransfer(
    Map<String, dynamic> body,
  ) async {
    final res =
        await ApiClient.post('/api/v1/fuel/mobile/transfers', body: body);
    final json = _decodeBody(res.body);
    if (res.statusCode >= 200 &&
        res.statusCode < 300 &&
        json['success'] == true &&
        json['data'] is Map) {
      return Map<String, dynamic>.from(json['data'] as Map);
    }
    _fail('Шилжүүлэлт бүртгэхэд алдаа гарлаа', json, res.statusCode);
  }

  static Future<Map<String, dynamic>> createIntake(
    Map<String, dynamic> body,
  ) async {
    final res =
        await ApiClient.post('/api/v1/fuel/mobile/intakes', body: body);
    final json = _decodeBody(res.body);
    if (res.statusCode >= 200 &&
        res.statusCode < 300 &&
        json['success'] == true &&
        json['data'] is Map) {
      return Map<String, dynamic>.from(json['data'] as Map);
    }
    _fail('Авалт бүртгэхэд алдаа гарлаа', json, res.statusCode);
  }

  /// Recent tank → vehicle issues (newest first) for padan entry.
  static Future<List<Map<String, dynamic>>> listIssues({
    int page = 1,
    int limit = 30,
    String? search,
  }) async {
    final params = <String, String>{
      'page': '$page',
      'limit': '$limit',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
    };
    final query = Uri(queryParameters: params).query;
    final res = await ApiClient.get('/api/v1/fuel/mobile/issues?$query');
    final json = _decodeBody(res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      _fail('Олголтын жагсаалт ачаалахад алдаа гарлаа', json, res.statusCode);
    }
    final data = json['success'] == true ? json['data'] : json;
    return _asList(data);
  }

  static Future<Map<String, dynamic>> updateIssuePadan(
    String id, {
    required String padanDate,
    String? padanReceivedById,
  }) async {
    final res = await ApiClient.patch(
      '/api/v1/fuel/mobile/issues/$id/padan',
      body: {
        'padanDate': padanDate,
        'padanReceivedById': padanReceivedById,
      },
    );
    final json = _decodeBody(res.body);
    if (res.statusCode >= 200 &&
        res.statusCode < 300 &&
        json['success'] == true &&
        json['data'] is Map) {
      return Map<String, dynamic>.from(json['data'] as Map);
    }
    _fail('Падааны мэдээлэл хадгалахад алдаа гарлаа', json, res.statusCode);
  }

  static Future<Map<String, dynamic>?> getIssue(String id) async {
    final res = await ApiClient.get('/api/v1/fuel/mobile/issues/$id');
    if (res.statusCode != 200) return null;
    final json = _decodeBody(res.body);
    if (json['success'] == true && json['data'] != null) {
      return Map<String, dynamic>.from(json['data'] as Map);
    }
    return null;
  }

  static Future<Map<String, dynamic>> verify(String token) async {
    final res = await ApiClient.post('/api/v1/fuel/issues/verify', body: {
      'token': token,
    });
    final json = _decodeBody(res.body);
    if (res.statusCode == 200 && json['success'] == true && json['data'] is Map) {
      return Map<String, dynamic>.from(json['data'] as Map);
    }
    _fail('Баталгаажуулахад алдаа гарлаа', json, res.statusCode);
  }
}
