import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/utils/api_error_message.dart';

import 'gps_live_models.dart';

class GpsLiveRepository {
  const GpsLiveRepository();

  static const _fleetPath = '/api/v1/gps/mobile/live/fleet';
  static const _positionsPath = '/api/v1/gps/mobile/live/positions';

  Future<List<GpsLiveVehicle>> fetchFleet() async {
    final response = await ApiClient.get(_fleetPath);
    final rows = _decodeList(
      response,
      fallback: 'GPS флот уншихад алдаа гарлаа',
    );
    return rows
        .map(GpsLiveVehicle.fromJson)
        .where((row) => row.equipmentId.isNotEmpty)
        .toList();
  }

  Future<List<GpsLivePosition>> fetchPositions() async {
    final response = await ApiClient.get(_positionsPath);
    final rows = _decodeList(
      response,
      fallback: 'GPS байршил уншихад алдаа гарлаа',
    );
    return rows
        .map(GpsLivePosition.fromJson)
        .where((row) => row.vehicleId.isNotEmpty)
        .toList();
  }

  Future<List<GpsLiveVehicle>> fetchLiveFleet() async {
    final fleet = await fetchFleet();
    if (fleet.isEmpty) return fleet;
    try {
      final positions = await fetchPositions();
      return mergeFleetPositions(fleet, positions);
    } catch (_) {
      return fleet;
    }
  }

  static List<GpsLiveVehicle> mergeFleetPositions(
    List<GpsLiveVehicle> fleet,
    Iterable<GpsLivePosition> positions,
  ) {
    final byId = <String, GpsLivePosition>{
      for (final pos in positions) pos.vehicleId: pos,
    };
    return [for (final row in fleet) row.withPosition(byId[row.equipmentId])];
  }

  List<Map<String, dynamic>> _decodeList(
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
    final data =
        payload['data'] ??
        (decoded['success'] == true ? decoded['data'] : decoded);
    if (data is List) {
      return data
          .whereType<Map>()
          .map((row) => Map<String, dynamic>.from(row))
          .toList();
    }
    if (data is Map) {
      final nested = data['items'] ?? data['data'];
      if (nested is List) {
        return nested
            .whereType<Map>()
            .map((row) => Map<String, dynamic>.from(row))
            .toList();
      }
    }
    return const [];
  }
}
