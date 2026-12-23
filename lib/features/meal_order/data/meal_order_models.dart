import 'package:flutter/material.dart';
import 'package:skyradio/color/color.dart';

/// Kitchen meal slot (back-sk `MealType`).
enum KitchenMealType {
  breakfast('BREAKFAST', 'Өглөөний цай'),
  lunch('LUNCH', 'Өдрийн хоол'),
  dinner('DINNER', 'Оройн хоол');

  const KitchenMealType(this.apiValue, this.labelMn);
  final String apiValue;
  final String labelMn;

  static KitchenMealType fromApi(String? raw) {
    return fromLabelOrApi(raw, null);
  }

  static KitchenMealType fromLabelOrApi(String? apiRaw, String? labelRaw) {
    final v = (apiRaw ?? '').toUpperCase();
    for (final e in KitchenMealType.values) {
      if (e.apiValue == v) return e;
    }
    final label = (labelRaw ?? apiRaw ?? '').toLowerCase();
    if (label.contains('өглөө') || label.contains('breakfast')) {
      return KitchenMealType.breakfast;
    }
    if (label.contains('орой') || label.contains('dinner')) {
      return KitchenMealType.dinner;
    }
    if (label.contains('өдөр') || label.contains('lunch')) {
      return KitchenMealType.lunch;
    }
    return KitchenMealType.lunch;
  }
}

/// Active kitchen meal schedule (`GET meal-schedules/active`).
class KitchenMealSchedule {
  const KitchenMealSchedule({
    required this.mealType,
    required this.name,
    required this.startTime,
    required this.endTime,
    this.orderStart,
    this.orderEnd,
    this.isActive = true,
  });

  final KitchenMealType mealType;
  final String name;
  final String startTime;
  final String endTime;
  final String? orderStart;
  final String? orderEnd;
  final bool isActive;

  factory KitchenMealSchedule.fromJson(Map<String, dynamic> j) {
    return KitchenMealSchedule(
      mealType: KitchenMealType.fromLabelOrApi(
        j['mealType']?.toString() ?? j['kind']?.toString(),
        j['mealTypeName']?.toString(),
      ),
      name: j['name']?.toString() ?? '',
      startTime:
          _hhmm(j['startTime']?.toString() ?? j['opensAt']?.toString()) ?? '',
      endTime: _hhmm(j['endTime']?.toString() ?? j['closesAt']?.toString()) ?? '',
      orderStart: _hhmm(
        j['orderStart']?.toString() ?? j['opensAt']?.toString(),
      ),
      orderEnd: _hhmm(
        j['orderEnd']?.toString() ?? j['closesAt']?.toString(),
      ),
      isActive: j['isActive'] != false && j['isEnabled'] != false,
    );
  }

  bool get hasOrderWindow =>
      (orderStart ?? '').isNotEmpty && (orderEnd ?? '').isNotEmpty;

  String get orderWindowLabel {
    if (!hasOrderWindow) return '';
    return '${orderStart!} – ${orderEnd!}';
  }

  /// Inclusive of both ends. Overnight windows (`22:00`–`02:00`) wrap midnight.
  bool isOrderOpen([DateTime? now]) {
    if (!isActive || !hasOrderWindow) return false;
    final start = _minutes(orderStart);
    final end = _minutes(orderEnd);
    if (start == null || end == null) return false;
    final n = (now ?? DateTime.now()).toLocal();
    final t = n.hour * 60 + n.minute;
    if (end >= start) return t >= start && t <= end;
    return t >= start || t <= end;
  }

  static String? _hhmm(String? raw) {
    final v = raw?.trim() ?? '';
    if (v.length < 4) return null;
    return v.length >= 5 ? v.substring(0, 5) : v;
  }

  static int? _minutes(String? hhmm) {
    final v = _hhmm(hhmm);
    if (v == null) return null;
    final parts = v.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }
}

/// How the driver will receive the meal (`OrgMealFulfillmentType`).
enum MealFulfillmentType {
  camp('CAMP', 'Кэмп дээр'),
  delivery('DELIVERY', 'Хүргэлтээр');

  const MealFulfillmentType(this.apiValue, this.labelMn);
  final String apiValue;
  final String labelMn;

  static MealFulfillmentType? fromApi(String? raw) {
    final v = (raw ?? '').toUpperCase();
    for (final e in MealFulfillmentType.values) {
      if (e.apiValue == v) return e;
    }
    return null;
  }
}

class MealFulfillmentChoice {
  const MealFulfillmentChoice({
    required this.type,
    this.location,
  });

  final MealFulfillmentType type;
  final String? location;

  String get label {
    if (type == MealFulfillmentType.delivery) {
      final where = location?.trim() ?? '';
      return where.isEmpty ? type.labelMn : '${type.labelMn} · $where';
    }
    return type.labelMn;
  }
}

/// Logged-in MLOS employee used as kitchen `employeeCode` (no kiosk prompt).
class KitchenEmployeeIdentity {
  const KitchenEmployeeIdentity({
    required this.code,
    this.name,
    this.requiresVehiclePlate = false,
    this.claimedPlateNumber,
  });

  final String code;
  final String? name;
  /// Role Жолооч / driver position — must enter Улсын дугаар.
  final bool requiresVehiclePlate;
  final String? claimedPlateNumber;
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.dailyMenuId,
    required this.name,
    required this.desc,
    required this.price,
    required this.categoryId,
    required this.categoryName,
    required this.imageUrl,
    this.mealDate = '',
    this.mealType,
    this.orderStart,
    this.orderEnd,
    this.orderingAllowed = true,
  });

  /// Employee meal day id — sent as `mealDayId` when placing an order.
  final String id;
  final String dailyMenuId;
  final String name;
  final String desc;
  final int price;
  final String categoryId;
  final String categoryName;
  final String imageUrl;
  final String mealDate;
  final KitchenMealType? mealType;
  final String? orderStart;
  final String? orderEnd;
  final bool orderingAllowed;

  bool get hasOrderWindow =>
      (orderStart ?? '').isNotEmpty && (orderEnd ?? '').isNotEmpty;

  String get orderWindowLabel {
    if (!hasOrderWindow) return '';
    return '${orderStart!} – ${orderEnd!}';
  }

  bool isOrderOpen([DateTime? now]) {
    if (!orderingAllowed) return false;
    if (!hasOrderWindow) return true;
    return KitchenMealSchedule(
      mealType: mealType ?? KitchenMealType.lunch,
      name: name,
      startTime: '',
      endTime: '',
      orderStart: orderStart,
      orderEnd: orderEnd,
    ).isOrderOpen(now);
  }
}

class CartLine {
  CartLine({
    required this.itemId,
    required this.dailyMenuId,
    required this.itemName,
    required this.price,
    required this.imageUrl,
    required this.qty,
  });

  final String itemId;
  final String dailyMenuId;
  final String itemName;
  final int price;
  final String imageUrl;
  int qty;

  int get total => price * qty;
}

/// Admin-style row from `GET employee-meal-orders/board`.
class KitchenMealBoardOrder {
  const KitchenMealBoardOrder({
    required this.id,
    required this.serviceDate,
    required this.mealTypeName,
    required this.employeeName,
    required this.employeeCode,
    required this.status,
    this.plateNumber,
    this.fulfillmentType,
    this.deliveryLocation,
  });

  final String id;
  final String serviceDate;
  final String mealTypeName;
  final String employeeName;
  final String employeeCode;
  final String status;
  final String? plateNumber;
  final MealFulfillmentType? fulfillmentType;
  final String? deliveryLocation;

  String get fulfillmentLabel {
    final type = fulfillmentType;
    if (type == null) return '—';
    if (type == MealFulfillmentType.delivery) {
      final where = deliveryLocation?.trim() ?? '';
      return where.isEmpty ? type.labelMn : '${type.labelMn} · $where';
    }
    return type.labelMn;
  }

  String statusLabel() {
    switch (status.toUpperCase()) {
      case 'CANCELLED':
        return 'Цуцалсан';
      case 'CONSUMED':
        return 'Идсэн';
      case 'ORDERED':
        return 'Захиалсан';
      default:
        return status;
    }
  }

  Color statusColor() {
    switch (status.toUpperCase()) {
      case 'CANCELLED':
        return Colors.redAccent;
      case 'CONSUMED':
        return AppTheme.mutedText;
      case 'ORDERED':
        return AppTheme.neon;
      default:
        return AppTheme.mutedText;
    }
  }

  factory KitchenMealBoardOrder.fromJson(Map<String, dynamic> j) {
    final serviceDate = (j['serviceDate']?.toString() ?? '').trim();
    return KitchenMealBoardOrder(
      id: j['id']?.toString() ?? j['publicId']?.toString() ?? '',
      serviceDate: serviceDate.length >= 10
          ? serviceDate.substring(0, 10)
          : serviceDate,
      mealTypeName: (j['mealTypeName']?.toString() ?? '').trim(),
      employeeName: (j['employeeName']?.toString() ?? '').trim(),
      employeeCode: (j['employeeCode']?.toString() ?? '').trim(),
      status: (j['status']?.toString() ?? 'ORDERED').toUpperCase(),
      plateNumber: j['plateNumber']?.toString().trim().isEmpty == true
          ? null
          : j['plateNumber']?.toString().trim(),
      fulfillmentType: MealFulfillmentType.fromApi(
        j['fulfillmentType']?.toString(),
      ),
      deliveryLocation: j['deliveryLocation']?.toString().trim().isEmpty == true
          ? null
          : j['deliveryLocation']?.toString().trim(),
    );
  }
}

class MealOrder {
  MealOrder({
    required this.id,
    required this.orderNumber,
    required this.lines,
    required this.note,
    required this.createdAt,
    required this.status,
    this.mealType,
    this.mealDate = '',
    this.fulfillmentType,
    this.deliveryLocation,
  });

  final String id;
  final String orderNumber;
  final List<CartLine> lines;
  final String note;
  final DateTime createdAt;
  /// Raw kitchen status: PENDING | PREPARING | READY | PICKED_UP | CANCELLED | …
  final String status;
  final String? mealType;
  /// Service date (`mealDate` from org-meal-orders).
  final String mealDate;
  final MealFulfillmentType? fulfillmentType;
  final String? deliveryLocation;

  String get fulfillmentLabel {
    final type = fulfillmentType;
    if (type == null) return '';
    return MealFulfillmentChoice(
      type: type,
      location: deliveryLocation,
    ).label;
  }

  int get total => lines.fold(0, (s, l) => s + l.total);
  int get itemCount => lines.fold(0, (s, l) => s + l.qty);
  String get title {
    if (orderNumber.isNotEmpty) return orderNumber;
    if (lines.isEmpty) return 'Захиалга';
    return lines.map((l) => l.itemName).join(', ');
  }

  factory MealOrder.fromKitchenJson(Map<String, dynamic> j) {
    final rawItems = j['items'];
    final lines = <CartLine>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is! Map) continue;
        final m = Map<String, dynamic>.from(raw);
        lines.add(
          CartLine(
            itemId: m['dailyMenuItemId']?.toString() ?? m['id']?.toString() ?? '',
            dailyMenuId: j['dailyMenuId']?.toString() ?? '',
            itemName: m['name']?.toString() ?? '',
            price: _toInt(m['unitPrice'] ?? m['lineTotal']),
            imageUrl: '',
            qty: (m['quantity'] as num?)?.toInt() ?? 1,
          ),
        );
      }
    }

    final placed = j['placedAt']?.toString() ??
        j['createdAt']?.toString() ??
        '';
    return MealOrder(
      id: j['id']?.toString() ?? '',
      orderNumber: j['orderNumber']?.toString() ?? '',
      lines: lines,
      note: j['note']?.toString() ?? '',
      createdAt: DateTime.tryParse(placed)?.toLocal() ?? DateTime.now(),
      status: (j['status']?.toString() ?? 'PENDING').toUpperCase(),
      mealType: j['mealType']?.toString(),
      fulfillmentType: MealFulfillmentType.fromApi(
        j['fulfillmentType']?.toString(),
      ),
      deliveryLocation: j['deliveryLocation']?.toString(),
    );
  }

  /// Org-canteen order from `GET/POST org-meal-orders`.
  factory MealOrder.fromOrgKitchenJson(Map<String, dynamic> j) {
    final menu = _jsonMap(j['menu']);
    final mealSnap = _jsonMap(j['meal']);
    final mealType = KitchenMealType.fromApi(
      menu?['mealType']?.toString() ??
          mealSnap?['mealType']?.toString() ??
          j['mealType']?.toString(),
    );
    final name = (menu?['name'] ?? mealSnap?['name'] ?? '').toString().trim();
    final desc =
        (menu?['description'] ?? mealSnap?['description'] ?? '')
            .toString()
            .trim();
    final qty = (j['quantity'] as num?)?.toInt() ?? 1;
    final mealDateRaw = (j['mealDate']?.toString() ?? '').trim();
    final mealDate = mealDateRaw.length >= 10
        ? mealDateRaw.substring(0, 10)
        : mealDateRaw;
    final created = j['createdAt']?.toString() ?? mealDateRaw;
    final menuId =
        j['menuId']?.toString() ??
        menu?['id']?.toString() ??
        mealSnap?['id']?.toString() ??
        '';
    return MealOrder(
      id: j['id']?.toString() ?? '',
      orderNumber: name.isNotEmpty ? name : mealType.labelMn,
      lines: [
        CartLine(
          itemId: menuId,
          dailyMenuId: menuId,
          itemName: name.isNotEmpty ? name : mealType.labelMn,
          price: 0,
          imageUrl: '',
          qty: qty,
        ),
      ],
      note: desc,
      createdAt: DateTime.tryParse(created)?.toLocal() ?? DateTime.now(),
      status: 'PLACED',
      mealType: mealType.apiValue,
      mealDate: mealDate,
      fulfillmentType: MealFulfillmentType.fromApi(
        j['fulfillmentType']?.toString(),
      ),
      deliveryLocation: j['deliveryLocation']?.toString(),
    );
  }

  String get mealTypeLabel {
    if (mealType == null || mealType!.isEmpty) return '';
    return KitchenMealType.fromApi(mealType).labelMn;
  }

  /// `POST employee-meal-orders/request` response.
  factory MealOrder.fromEmployeeMealOrderJson(Map<String, dynamic> j) {
    final mealTypeName = j['mealTypeName']?.toString();
    final mealType = KitchenMealType.fromLabelOrApi(
      j['mealType']?.toString(),
      mealTypeName,
    );
    final serviceDate = (j['serviceDate']?.toString() ?? '').trim();
    final mealDate = serviceDate.length >= 10
        ? serviceDate.substring(0, 10)
        : serviceDate;
    final title = (mealTypeName ?? '').trim().isNotEmpty
        ? mealTypeName!.trim()
        : mealType.labelMn;
    final created =
        j['orderedAt']?.toString() ??
        j['createdAt']?.toString() ??
        serviceDate;
    return MealOrder(
      id: j['id']?.toString() ?? j['publicId']?.toString() ?? '',
      orderNumber: title,
      lines: [
        CartLine(
          itemId: j['mealDayId']?.toString() ?? '',
          dailyMenuId: j['mealDayId']?.toString() ?? '',
          itemName: title,
          price: 0,
          imageUrl: '',
          qty: 1,
        ),
      ],
      note: j['employeeName']?.toString() ?? '',
      createdAt: DateTime.tryParse(created)?.toLocal() ?? DateTime.now(),
      status: (j['status']?.toString() ?? 'ORDERED').toUpperCase(),
      mealType: mealType.apiValue,
      mealDate: mealDate,
      fulfillmentType: MealFulfillmentType.fromApi(
        j['fulfillmentType']?.toString(),
      ),
      deliveryLocation: j['deliveryLocation']?.toString(),
    );
  }

  String statusLabel() {
    switch (status) {
      case 'AWAITING_PAYMENT':
        return 'Төлбөр хүлээгдэж буй';
      case 'PENDING':
        return 'Хүлээгдэж буй';
      case 'PREPARING':
        return 'Бэлтгэж байна';
      case 'READY':
        return 'Бэлэн';
      case 'PICKED_UP':
        return 'Авсан';
      case 'CANCELLED':
        return 'Цуцлагдсан';
      case 'CONSUMED':
        return 'Идсэн';
      case 'PLACED':
      case 'ORDERED':
        return 'Захиалсан';
      default:
        return status;
    }
  }

  Color statusColor() {
    switch (status) {
      case 'AWAITING_PAYMENT':
      case 'PENDING':
        return Colors.amber.shade700;
      case 'PREPARING':
        return Colors.orange.shade700;
      case 'READY':
        return AppTheme.neon;
      case 'PICKED_UP':
        return AppTheme.mutedText;
      case 'CANCELLED':
        return Colors.redAccent;
      case 'CONSUMED':
        return AppTheme.mutedText;
      case 'PLACED':
      case 'ORDERED':
        return AppTheme.neon;
      default:
        return AppTheme.mutedText;
    }
  }
}

int _toInt(dynamic v) {
  if (v is num) return v.round();
  if (v is String) return double.tryParse(v)?.round() ?? 0;
  return 0;
}

Map<String, dynamic>? _jsonMap(dynamic value) {
  if (value is Map) return Map<String, dynamic>.from(value);
  return null;
}
