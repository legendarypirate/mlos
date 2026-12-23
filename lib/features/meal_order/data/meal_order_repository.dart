import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/utils/api_error_message.dart';

import 'kitchen_api_client.dart';
import 'meal_order_models.dart';

class PublishedMenuBundle {
  const PublishedMenuBundle({
    required this.dailyMenuId,
    required this.mealType,
    required this.items,
    required this.categories,
  });

  final String dailyMenuId;
  final KitchenMealType mealType;
  final List<MenuItem> items;

  final List<String> categories;
}

/// Employee meal ordering — `food.khongorbeestrans.mn` public API.
///
/// - `GET /employee-meal-days` — published meal days
/// - `POST /employee-meal-orders/request` — `{ mealDayId, employeeCode, plateNumber?, fulfillmentType?, deliveryLocation? }`
class MealOrderRepository {
  MealOrderRepository({KitchenApiClient? api})
      : _api = api ?? const KitchenApiClient();

  final KitchenApiClient _api;

  Future<KitchenEmployeeIdentity?> resolveEmployee() async {
    try {
      final response = await ApiClient.get('/api/v1/profile/mobile/me');
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return null;
      final data = unwrapApiPayload(Map<String, dynamic>.from(decoded));
      final employee =
          (data['employee'] as Map?)?.cast<String, dynamic>() ?? {};
      final code = employee['code']?.toString().trim() ?? '';
      if (code.isEmpty) return null;
      final name = [
        employee['lastName']?.toString().trim() ?? '',
        employee['firstName']?.toString().trim() ?? '',
      ].where((e) => e.isNotEmpty).join(' ');

      final vehicle = await _loadVehicleContext(employee);
      return KitchenEmployeeIdentity(
        code: code,
        name: name.isEmpty ? null : name,
        requiresVehiclePlate: vehicle.required,
        claimedPlateNumber: vehicle.plate,
      );
    } catch (_) {
      return null;
    }
  }

  Future<({bool required, String? plate})> _loadVehicleContext(
    Map<String, dynamic> employee,
  ) async {
    try {
      final res = await ApiClient.get('/api/v1/meal-orders/mobile/vehicle');
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map) {
          final data = unwrapApiPayload(Map<String, dynamic>.from(decoded));
          return (
            required: data['requiresVehiclePlate'] == true,
            plate: data['claimedPlateNumber']?.toString().trim().isEmpty == true
                ? null
                : data['claimedPlateNumber']?.toString().trim(),
          );
        }
      }
    } catch (_) {}

    final position = (employee['position'] as Map?)?.cast<String, dynamic>();
    final prefs = await SharedPreferences.getInstance();
    final role = (prefs.getString('user_role') ?? '').toLowerCase();
    final positionName = (position?['name'] ?? '').toString().toLowerCase();
    // Admin / office roles order directly. Driver role (Жолооч) enters a plate.
    if (role.contains('админ') ||
        role.contains('admin') ||
        role.contains('superadmin')) {
      return (required: false, plate: null);
    }
    final required = role.contains('жолооч') ||
        role.contains('driver') ||
        position?['isDriver'] == true ||
        positionName.contains('жолооч');
    return (required: required, plate: null);
  }

  Future<String> claimVehiclePlate(String plateNumber) async {
    final res = await ApiClient.post(
      '/api/v1/meal-orders/mobile/vehicle',
      body: {'plateNumber': plateNumber.trim()},
    );
    final decoded = jsonDecode(res.body.isNotEmpty ? res.body : '{}');
    final json = decoded is Map
        ? Map<String, dynamic>.from(decoded)
        : <String, dynamic>{};
    if (res.statusCode >= 200 && res.statusCode < 300) {
      final data = unwrapApiPayload(json);
      final plate = data['plateNumber']?.toString().trim() ?? plateNumber.trim();
      if (plate.isNotEmpty) return plate;
      return plateNumber.trim();
    }
    final nested = json['data'];
    final raw = json['message']?.toString() ??
        (nested is Map ? nested['message']?.toString() : null);
    throw ApiException(
      sanitizeApiMessage(
        raw,
        fallback: 'Улсын дугаар баталгаажуулахад алдаа гарлаа',
        statusCode: res.statusCode,
      ),
      status: res.statusCode,
      code: json['code']?.toString(),
    );
  }

  /// rest_sk `employee-order-schedules`; falls back to legacy `meal-schedules/active`.
  Future<List<KitchenMealSchedule>> loadSchedules() async {
    try {
      final json = await _api.get(
        'employee-order-schedules',
        query: {
          'page': '1',
          'limit': '50',
          'isEnabled': 'true',
        },
      );
      final rows = kitchenApiListItems(unwrapKitchenPayload(json));
      if (rows.isNotEmpty) {
        return rows
            .map((e) => KitchenMealSchedule.fromJson(e))
            .where((s) => s.isActive)
            .toList();
      }
    } on KitchenApiException catch (e) {
      if (e.statusCode != 404) rethrow;
    }

    try {
      final json = await _api.get('meal-schedules/active');
      final rows = kitchenApiListItems(unwrapKitchenPayload(json));
      return rows
          .map((e) => KitchenMealSchedule.fromJson(e))
          .where((s) => s.isActive)
          .toList();
    } on KitchenApiException catch (e) {
      if (e.statusCode == 404) return const [];
      rethrow;
    }
  }

  Future<PublishedMenuBundle> loadPublishedMenu({
    KitchenMealType? mealType,
    DateTime? date,
  }) async {
    final dateStr = _ymd(date ?? DateTime.now());

    final json = await _api.get(
      'employee-meal-days',
      query: {
        'page': '1',
        'limit': '50',
      },
    );
    final rows = kitchenApiListItems(unwrapKitchenPayload(json));

    final out = <MenuItem>[];
    for (final raw in rows) {
      final item = _mealDayToMenuItem(raw, dateStr);
      if (item == null) continue;
      if (item.mealDate.isNotEmpty && item.mealDate != dateStr) continue;
      if (mealType != null && item.mealType != mealType) continue;
      out.add(item);
    }

    return PublishedMenuBundle(
      dailyMenuId: out.isEmpty ? '' : out.first.dailyMenuId,
      mealType: mealType ??
          (out.isEmpty
              ? KitchenMealType.lunch
              : out.first.mealType ?? KitchenMealType.lunch),
      items: out,
      categories: out.map((e) => e.categoryName).toSet().toList(),
    );
  }

  /// No public history endpoint yet — returns empty (app keeps session orders).
  Future<List<MealOrder>> loadHistory(String employeeCode) async {
    employeeCode;
    return const [];
  }

  /// Kitchen board — same list as rest_sk Хоолны захиалга, filtered by date.
  Future<List<KitchenMealBoardOrder>> loadBoardOrders({
    required DateTime day,
    String? search,
  }) async {
    final ymd = _ymd(day);
    final json = await _api.get(
      'employee-meal-orders/board',
      query: {
        'page': '1',
        'limit': '*',
        'from': ymd,
        'to': ymd,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    final rows = kitchenApiListItems(unwrapKitchenPayload(json));
    return rows.map(KitchenMealBoardOrder.fromJson).toList();
  }

  Future<MealOrder> createOrder({
    required String employeeCode,
    required String dailyMenuId,
    String? mealDate,
    String? plateNumber,
    MealFulfillmentType? fulfillmentType,
    String? deliveryLocation,
  }) async {
    mealDate;
    final mealDayId = dailyMenuId.trim();
    if (mealDayId.isEmpty) {
      throw KitchenApiException('Цэс бэлэн биш');
    }
    final body = <String, dynamic>{
      'mealDayId': mealDayId,
      'employeeCode': employeeCode.trim(),
    };
    final plate = plateNumber?.trim() ?? '';
    if (plate.isNotEmpty) body['plateNumber'] = plate;
    if (fulfillmentType != null) {
      body['fulfillmentType'] = fulfillmentType.apiValue;
    }
    final location = deliveryLocation?.trim() ?? '';
    if (fulfillmentType == MealFulfillmentType.delivery && location.isNotEmpty) {
      body['deliveryLocation'] = location;
    }
    final json = await _api.post(
      'employee-meal-orders/request',
      body: body,
    );
    final data = unwrapKitchenPayload(json);
    if (data is! Map) {
      throw KitchenApiException('Захиалга үүсгэж чадсангүй');
    }
    return MealOrder.fromEmployeeMealOrderJson(
      Map<String, dynamic>.from(data),
    );
  }

  MenuItem? _mealDayToMenuItem(Map<String, dynamic> d, String fallbackDate) {
    final id = d['id']?.toString() ?? '';
    if (id.isEmpty) return null;

    final mealType = KitchenMealType.fromLabelOrApi(
      d['mealType']?.toString() ??
          d['kind']?.toString() ??
          d['mealTypeKind']?.toString(),
      d['mealTypeName']?.toString(),
    );
    final mealDate = _ymdFromApi(d['serviceDate']?.toString()) ??
        _ymdFromApi(d['mealDate']?.toString()) ??
        fallbackDate;

    final name = (d['name'] ??
            d['title'] ??
            d['menuName'] ??
            d['mealTypeName'] ??
            mealType.labelMn)
        .toString()
        .trim();
    final desc = (d['description'] ?? d['note'] ?? '').toString().trim();

    final orderStart = _pickTime(d, const [
      'orderStart',
      'orderStartTime',
      'orderOpensAt',
      'orderWindowStart',
    ]);
    final orderEnd = _pickTime(d, const [
      'orderEnd',
      'orderEndTime',
      'orderClosesAt',
      'orderWindowEnd',
    ]);

    final status = d['status']?.toString().toUpperCase() ?? '';
    final orderingAllowed =
        d['canOrder'] != false &&
        d['isOrderable'] != false &&
        d['isActive'] != false &&
        status != 'CLOSED' &&
        status != 'CANCELLED';

    return MenuItem(
      id: id,
      dailyMenuId: id,
      name: name.isNotEmpty ? name : mealType.labelMn,
      desc: desc,
      price: 0,
      categoryId: mealType.apiValue,
      categoryName: mealType.labelMn,
      imageUrl: '',
      mealDate: mealDate,
      mealType: mealType,
      orderStart: orderStart,
      orderEnd: orderEnd,
      orderingAllowed: orderingAllowed,
    );
  }

  static String? _pickTime(Map<String, dynamic> d, List<String> keys) {
    for (final key in keys) {
      final v = d[key]?.toString().trim();
      if (v != null && v.length >= 4) {
        return v.length >= 5 ? v.substring(0, 5) : v;
      }
    }
    return null;
  }

  static String _ymd(DateTime day) {
    final local = day.toLocal();
    return '${local.year.toString().padLeft(4, '0')}-'
        '${local.month.toString().padLeft(2, '0')}-'
        '${local.day.toString().padLeft(2, '0')}';
  }

  static String? _ymdFromApi(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    if (raw.length >= 10) return raw.substring(0, 10);
    return raw;
  }
}
