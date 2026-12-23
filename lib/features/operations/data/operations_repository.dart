import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/utils/api_error_message.dart';

import 'operations_models.dart';

class OperationsRepository {
  const OperationsRepository();

  static const _base = '/api/v1/operations/mobile';

  Future<OpsPage<OpsProject>> listProjects({
    int page = 1,
    int limit = 30,
    String? search,
    String? type,
    String? from,
    String? to,
  }) async {
    final json = await _get(
      '$_base/projects${_qs({
        'page': '$page',
        'limit': '$limit',
        'search': search,
        'type': type,
        'from': from,
        'to': to,
        'sortBy': from != null ? 'startDate' : 'createdAt',
        'sortOrder': from != null ? 'asc' : 'desc',
      })}',
      fallback: 'Төсөл уншихад алдаа гарлаа',
    );
    return OpsPage(
      items: _mapList(json['items'] ?? json['data'], OpsProject.fromJson),
      total: asInt(json['total']),
      page: asInt(json['page'], fallback: page),
      limit: asInt(json['limit'], fallback: limit),
      totalPages: asInt(json['totalPages'], fallback: 1),
    );
  }

  Future<OpsBoardResult> fetchBoard() async {
    final json = await _get(
      '$_base/projects/board',
      fallback: 'Самбар уншихад алдаа гарлаа',
    );
    return OpsBoardResult.fromJson(json);
  }

  Future<OpsProject> getProject(String id) async {
    final json = await _get(
      '$_base/projects/$id',
      fallback: 'Төсөл уншихад алдаа гарлаа',
    );
    return OpsProject.fromJson(json);
  }

  Future<List<OpsEquipment>> listEquipments(String projectId) async {
    final json = await _get(
      '$_base/projects/$projectId/equipments',
      fallback: 'Техник уншихад алдаа гарлаа',
    );
    return _mapList(json['data'] ?? json, OpsEquipment.fromJson);
  }

  Future<List<OpsEmployee>> listEmployees(String projectId) async {
    final json = await _get(
      '$_base/projects/$projectId/employees',
      fallback: 'Ажилтан уншихад алдаа гарлаа',
    );
    return _mapList(json['data'] ?? json, OpsEmployee.fromJson);
  }

  Future<List<OpsHaulSummary>> haulSummary(String projectId) async {
    final json = await _get(
      '$_base/projects/$projectId/hauls/summary',
      fallback: 'Тээвэр уншихад алдаа гарлаа',
    );
    return _mapList(json['data'] ?? json, OpsHaulSummary.fromJson);
  }

  Future<OpsPage<OpsHaul>> listHauls(
    String projectId, {
    int page = 1,
    int limit = 30,
  }) async {
    final json = await _get(
      '$_base/projects/$projectId/hauls${_qs({
        'page': '$page',
        'limit': '$limit',
        'sortBy': 'loadedAt',
        'sortOrder': 'desc',
      })}',
      fallback: 'Тээврийн түүх уншихад алдаа гарлаа',
    );
    return OpsPage(
      items: _mapList(json['items'] ?? json['data'], OpsHaul.fromJson),
      total: asInt(json['total']),
      page: asInt(json['page'], fallback: page),
      limit: asInt(json['limit'], fallback: limit),
      totalPages: asInt(json['totalPages'], fallback: 1),
    );
  }

  Future<void> emptyLoad(String projectId, Map<String, dynamic> body) {
    return _post(
      '$_base/projects/$projectId/hauls/empty',
      body,
      fallback: 'Хоосон чингэлэг ачихад алдаа гарлаа',
    );
  }

  Future<void> loadHaul(String projectId, Map<String, dynamic> body) {
    return _post(
      '$_base/projects/$projectId/hauls/load',
      body,
      fallback: 'Ачихад алдаа гарлаа',
    );
  }

  Future<void> unloadHaul(
    String projectId,
    String haulId,
    Map<String, dynamic> body,
  ) {
    return _post(
      '$_base/projects/$projectId/hauls/$haulId/unload',
      body,
      fallback: 'Буулгахад алдаа гарлаа',
    );
  }

  Future<OpsPage<OpsSchedule>> listSchedules(String projectId) async {
    final json = await _get(
      '$_base/schedules${_qs({
        'projectId': projectId,
        'limit': '100',
        'sortBy': 'startAt',
        'sortOrder': 'asc',
      })}',
      fallback: 'Хуваарь уншихад алдаа гарлаа',
    );
    return OpsPage(
      items: _mapList(json['items'] ?? json['data'], OpsSchedule.fromJson),
      total: asInt(json['total']),
    );
  }

  Future<OpsPage<OpsCompany>> listCompanies({
    int page = 1,
    int limit = 50,
    String? search,
  }) async {
    final json = await _get(
      '$_base/companies${_qs({
        'page': '$page',
        'limit': '$limit',
        'search': search,
        'sortBy': 'name',
        'sortOrder': 'asc',
      })}',
      fallback: 'Компани уншихад алдаа гарлаа',
    );
    return OpsPage(
      items: _mapList(json['items'] ?? json['data'], OpsCompany.fromJson),
      total: asInt(json['total']),
      page: asInt(json['page'], fallback: page),
      limit: asInt(json['limit'], fallback: limit),
      totalPages: asInt(json['totalPages'], fallback: 1),
    );
  }

  List<T> _mapList<T>(
    dynamic raw,
    T Function(Map<String, dynamic>) map,
  ) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((row) => map(Map<String, dynamic>.from(row)))
          .toList();
    }
    return const [];
  }

  String _qs(Map<String, String?> params) {
    final parts = <String>[];
    params.forEach((key, value) {
      if (value == null || value.trim().isEmpty) return;
      parts.add(
        '${Uri.encodeQueryComponent(key)}=${Uri.encodeQueryComponent(value)}',
      );
    });
    return parts.isEmpty ? '' : '?${parts.join('&')}';
  }

  Future<Map<String, dynamic>> _get(String path, {required String fallback}) async {
    final response = await ApiClient.get(path);
    return _decode(response, fallback: fallback);
  }

  Future<void> _post(
    String path,
    Map<String, dynamic> body, {
    required String fallback,
  }) async {
    final response = await ApiClient.post(path, body: body);
    _decode(response, fallback: fallback);
  }

  Map<String, dynamic> _decode(
    http.Response response, {
    required String fallback,
  }) {
    final decoded = jsonDecode(response.body.isNotEmpty ? response.body : '{}');
    if (decoded is! Map<String, dynamic>) {
      throw ApiException(fallback, status: response.statusCode);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        sanitizeApiMessage(
          decoded['message']?.toString(),
          fallback: fallback,
          statusCode: response.statusCode,
        ),
        status: response.statusCode,
        code: decoded['code']?.toString(),
      );
    }
    final payload = unwrapApiPayload(decoded);
    if (payload.containsKey('items')) return payload;
    final data =
        payload['data'] ??
        (decoded['success'] == true ? decoded['data'] : decoded);
    if (data is Map<String, dynamic>) return data;
    if (data is List) return {'data': data};
    return payload;
  }
}
