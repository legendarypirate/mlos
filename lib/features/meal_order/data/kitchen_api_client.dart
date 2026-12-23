import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:skyradio/config/app_config.dart';

import 'dart:convert';

/// Public HTTP client for smart_kitchen `back-sk` (no JWT).
class KitchenApiClient {
  const KitchenApiClient();

  static Uri uri(String path, [Map<String, String>? query]) {
    var base = AppConfig.kitchenApiBaseUrl;
    while (base.endsWith('/')) {
      base = base.substring(0, base.length - 1);
    }
    final p = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$p').replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? query,
  }) async {
    final res = await http.get(
      uri(path, query),
      headers: _headers(),
    );
    return _decode('GET', path, res);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final res = await http.post(
      uri(path),
      headers: _headers(json: true),
      body: body == null ? null : jsonEncode(body),
    );
    return _decode('POST', path, res);
  }

  Map<String, String> _headers({bool json = false}) {
    return {
      'Accept': 'application/json',
      'Accept-Language': 'mn',
      'x-locale': 'mn',
      if (json) 'Content-Type': 'application/json',
    };
  }

  Map<String, dynamic> _decode(String method, String path, http.Response res) {
    Map<String, dynamic> json;
    try {
      final raw = jsonDecode(res.body);
      json = raw is Map<String, dynamic>
          ? raw
          : <String, dynamic>{'data': raw};
    } catch (_) {
      throw KitchenApiException(
        res.statusCode == 502 || res.statusCode == 503 || res.statusCode == 504
            ? 'Хоолны сервер ажиллахгүй байна (${res.statusCode})'
            : 'Серверээс буруу хариу ирлээ (${res.statusCode})',
        statusCode: res.statusCode,
      );
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return json;
    }
    debugPrint(
      '[meal_order] $method $path → ${res.statusCode} '
      'code=${json['code']} message=${json['message']} body=$json',
    );
    throw KitchenApiException(
      kitchenApiErrorMessage(json, res.statusCode),
      statusCode: res.statusCode,
      body: json,
    );
  }
}

/// Nest `{ success, data }` or plain `{ items, meta }` (employee meal API).
dynamic unwrapKitchenPayload(Map<String, dynamic> json) {
  if (json['success'] == true && json.containsKey('data')) {
    return json['data'];
  }
  if (json.containsKey('items') ||
      (json.containsKey('id') &&
          (json.containsKey('mealDayId') || json.containsKey('employeeCode')))) {
    return json;
  }
  return json['data'] ?? json;
}

List<Map<String, dynamic>> kitchenApiListItems(dynamic data) {
  if (data is List) {
    return data
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
  if (data is Map) {
    final map = Map<String, dynamic>.from(data);
    final items = map['items'];
    if (items is List) {
      return items
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
  }
  return const [];
}

String kitchenApiErrorMessage(Map<String, dynamic> json, int statusCode) {
  final code = json['code']?.toString();
  if (code == 'CONFLICT') {
    return 'Та энэ хоолны захиалга аль хэдийн өгсөн байна';
  }
  if (code == 'MEAL_WINDOW_CLOSED') {
    return 'Энэ хоолны захиалгын цаг хаагдсан байна';
  }
  if (code == 'EMPLOYEE_DISABLED') {
    return 'Энэ ажилтан идэвхгүй тул хоол захиалах боломжгүй';
  }
  if (code == 'NOT_FOUND') {
    return 'Хоолны мэдээлэл олдсонгүй';
  }
  if (code == 'UNAUTHORIZED') {
    return 'Нэвтрэх эрхгүй';
  }
  if (statusCode == 502 || statusCode == 503 || statusCode == 504) {
    return 'Хоолны сервер ажиллахгүй байна';
  }
  if (code == 'INTERNAL_SERVER_ERROR' || statusCode >= 500) {
    return 'Серверийн алдаа гарлаа';
  }
  final raw = json['message'];
  if (raw is List) {
    final parts = raw.map((e) => e.toString()).where((s) => s.isNotEmpty);
    if (parts.isNotEmpty) return parts.join('\n');
  }
  if (raw != null && raw.toString().trim().isNotEmpty) {
    return raw.toString();
  }
  final err = json['error']?.toString();
  if (err != null && err.isNotEmpty) return err;
  return 'Алдаа ($statusCode)';
}

class KitchenApiException implements Exception {
  KitchenApiException(this.message, {this.statusCode, this.body});

  final String message;
  final int? statusCode;
  final Map<String, dynamic>? body;

  @override
  String toString() => message;
}
