import 'dart:convert';

import 'api_client.dart';
import '../utils/api_error_message.dart';

class ShopService {
  static Map<String, dynamic> _decodeBody(String body) {
    final decoded = jsonDecode(body.isNotEmpty ? body : '{}');
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
    return const {};
  }

  static dynamic _unwrap(Map<String, dynamic> json) {
    if (json['success'] == true && json.containsKey('data')) return json['data'];
    return json;
  }

  static Never _fail(String fallback, Map<String, dynamic> json, int statusCode) {
    final nested = json['data'];
    final raw = json['message']?.toString() ??
        (nested is Map ? nested['message']?.toString() : null);
    throw ApiException(
      sanitizeApiMessage(raw, fallback: fallback, statusCode: statusCode),
      status: statusCode,
    );
  }

  static Future<Map<String, dynamic>> createSellerQr({
    required num amount,
    required String employeeCode,
  }) async {
    final res = await ApiClient.post(
      '/api/v1/shop/mobile/seller/qr',
      body: {
        'amount': amount,
        'employeeCode': employeeCode.trim(),
      },
    );
    final json = _decodeBody(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = _unwrap(json);
      if (data is Map) return Map<String, dynamic>.from(data);
    }
    _fail('QR үүсгэхэд алдаа гарлаа', json, res.statusCode);
  }

  static Future<Map<String, dynamic>> confirmPurchase(String token) async {
    final res = await ApiClient.post(
      '/api/v1/shop/mobile/buyer/confirm',
      body: {'token': token},
    );
    final json = _decodeBody(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = _unwrap(json);
      if (data is Map) return Map<String, dynamic>.from(data);
    }
    _fail('Төлбөр баталгаажуулахад алдаа гарлаа', json, res.statusCode);
  }

  static Future<List<Map<String, dynamic>>> buyerHistory() async {
    final res = await ApiClient.get('/api/v1/shop/mobile/buyer/history');
    final json = _decodeBody(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = _unwrap(json);
      if (data is List) {
        return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      return const [];
    }
    _fail('Түүх ачаалахад алдаа гарлаа', json, res.statusCode);
  }

  static Future<List<Map<String, dynamic>>> myHistory() async {
    final res = await ApiClient.get('/api/v1/shop/mobile/history');
    final json = _decodeBody(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = _unwrap(json);
      if (data is List) {
        return data.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
      }
      return const [];
    }
    _fail('Түүх ачаалахад алдаа гарлаа', json, res.statusCode);
  }
}
