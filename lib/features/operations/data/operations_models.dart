double? asDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

int asInt(dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

String? asString(dynamic value) {
  if (value == null) return null;
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

String projectTypeLabel(String type) {
  if (type == 'long') return 'Урт';
  if (type == 'short') return 'Богино';
  if (type == 'combined') return 'Хосолсон';
  return type;
}

String equipmentKindLabel(String kind) {
  return kind == 'short' ? 'Богино' : 'Урт';
}

/// Empty-container step exists only on combined projects' long vehicles.
bool usesEmptyContainerStep(String? projectType, String kind) {
  return projectType == 'combined' && kind == 'long';
}

String equipmentTypeLabel(String? type) {
  switch (type) {
    case 'SUBC':
      return 'Туслан гүйцэтгэгч';
    case 'TUNJ':
      return 'Түншлэл';
    case 'JCON':
      return 'Хамтран гүйцэтгэгч';
    case 'MAIN':
    case null:
      return 'Үндсэн';
    default:
      return type;
  }
}

String scheduleStatusLabel(String status) {
  switch (status) {
    case 'scheduled':
      return 'Төлөвлөсөн';
    case 'in_progress':
      return 'Явагдаж байна';
    case 'done':
      return 'Дууссан';
    case 'cancelled':
      return 'Цуцлагдсан';
    default:
      return status;
  }
}

String haulStatusLabel(String status) {
  if (status == 'empty') return 'Хоосон чингэлэг';
  if (status == 'loaded') return 'Ачсан';
  if (status == 'unloaded') return 'Буулгасан';
  return status;
}

String formatMoney(num? value) {
  if (value == null) return '—';
  final n = value.toDouble();
  final text = n.toStringAsFixed(n == n.roundToDouble() ? 0 : 2);
  return '$text ₮';
}

String formatKm(num? value) {
  if (value == null) return '—';
  final n = value.toDouble();
  final text = n.toStringAsFixed(n == n.roundToDouble() ? 0 : 1);
  return '$text км';
}

String formatTonnes(num? value) {
  if (value == null) return '—';
  final n = value.toDouble();
  final text = n
      .toStringAsFixed(n.abs() >= 100 || n == n.roundToDouble() ? 0 : 3)
      .replaceAll(RegExp(r'\.?0+$'), '');
  return '$text тн';
}

String formatYmd(String? iso) {
  if (iso == null || iso.length < 10) return '—';
  final y = iso.substring(0, 4);
  final m = iso.substring(5, 7);
  final d = iso.substring(8, 10);
  return '$y.$m.$d';
}

bool isOverdue(String? endDate) {
  if (endDate == null || endDate.length < 10) return false;
  final parsed = DateTime.tryParse(endDate.substring(0, 10));
  if (parsed == null) return false;
  final today = DateTime.now();
  final startToday = DateTime(today.year, today.month, today.day);
  return parsed.isBefore(startToday);
}

class OpsCount {
  const OpsCount({
    this.equipmentPool = 0,
    this.employees = 0,
    this.schedules = 0,
  });

  final int equipmentPool;
  final int employees;
  final int schedules;

  factory OpsCount.fromJson(Map<String, dynamic>? json) {
    return OpsCount(
      equipmentPool: asInt(json?['equipmentPool']),
      employees: asInt(json?['employees']),
      schedules: asInt(json?['schedules']),
    );
  }
}

class OpsProject {
  const OpsProject({
    required this.id,
    required this.contractNo,
    required this.name,
    required this.type,
    this.description,
    this.contractedVolume,
    this.averageTripVolume,
    this.totalBudget,
    this.totalKm,
    this.tenderNo,
    this.startDate,
    this.endDate,
    this.count = const OpsCount(),
  });

  final String id;
  final String contractNo;
  final String name;
  final String type;
  final String? description;
  final double? contractedVolume;
  final double? averageTripVolume;
  final double? totalBudget;
  final double? totalKm;
  final String? tenderNo;
  final String? startDate;
  final String? endDate;
  final OpsCount count;

  factory OpsProject.fromJson(Map<String, dynamic> json) {
    return OpsProject(
      id: json['id']?.toString() ?? '',
      contractNo: json['contractNo']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? 'long',
      description: asString(json['description']),
      contractedVolume: asDouble(json['contractedVolume']),
      averageTripVolume: asDouble(json['averageTripVolume']),
      totalBudget: asDouble(json['totalBudget']),
      totalKm: asDouble(json['totalKm']),
      tenderNo: asString(json['tenderNo']),
      startDate: asString(json['startDate']),
      endDate: asString(json['endDate']),
      count: OpsCount.fromJson(
        json['_count'] is Map
            ? Map<String, dynamic>.from(json['_count'] as Map)
            : null,
      ),
    );
  }
}

class OpsBoardKind {
  const OpsBoardKind({this.loadedVolume = 0, this.unloadedVolume = 0});

  final double loadedVolume;
  final double unloadedVolume;

  factory OpsBoardKind.fromJson(Map<String, dynamic>? json) {
    return OpsBoardKind(
      loadedVolume: asDouble(json?['loadedVolume']) ?? 0,
      unloadedVolume: asDouble(json?['unloadedVolume']) ?? 0,
    );
  }
}

class OpsBoardItem {
  const OpsBoardItem({
    required this.id,
    required this.contractNo,
    required this.name,
    required this.type,
    this.contractedVolume,
    this.tenderNo,
    this.startDate,
    this.endDate,
    this.equipmentCount = 0,
    this.employeeCount = 0,
    this.loadedVolume = 0,
    this.unloadedVolume = 0,
    this.measuredVolume = 0,
    this.progressPercent = 0,
    this.tripCount = 0,
    this.openHaulCount = 0,
    this.longKind = const OpsBoardKind(),
    this.shortKind = const OpsBoardKind(),
  });

  final String id;
  final String contractNo;
  final String name;
  final String type;
  final double? contractedVolume;
  final String? tenderNo;
  final String? startDate;
  final String? endDate;
  final int equipmentCount;
  final int employeeCount;
  final double loadedVolume;
  final double unloadedVolume;
  final double measuredVolume;
  final double progressPercent;
  final int tripCount;
  final int openHaulCount;
  final OpsBoardKind longKind;
  final OpsBoardKind shortKind;

  factory OpsBoardItem.fromJson(Map<String, dynamic> json) {
    return OpsBoardItem(
      id: json['id']?.toString() ?? '',
      contractNo: json['contractNo']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? 'long',
      contractedVolume: asDouble(json['contractedVolume']),
      tenderNo: asString(json['tenderNo']),
      startDate: asString(json['startDate']),
      endDate: asString(json['endDate']),
      equipmentCount: asInt(json['equipmentCount']),
      employeeCount: asInt(json['employeeCount']),
      loadedVolume: asDouble(json['loadedVolume']) ?? 0,
      unloadedVolume: asDouble(json['unloadedVolume']) ?? 0,
      measuredVolume: asDouble(json['measuredVolume']) ?? 0,
      progressPercent: asDouble(json['progressPercent']) ?? 0,
      tripCount: asInt(json['tripCount']),
      openHaulCount: asInt(json['openHaulCount']),
      longKind: OpsBoardKind.fromJson(
        json['long'] is Map ? Map<String, dynamic>.from(json['long'] as Map) : null,
      ),
      shortKind: OpsBoardKind.fromJson(
        json['short'] is Map ? Map<String, dynamic>.from(json['short'] as Map) : null,
      ),
    );
  }
}

class OpsBoardTotals {
  const OpsBoardTotals({
    this.projectCount = 0,
    this.overdueCount = 0,
    this.longCount = 0,
    this.shortCount = 0,
    this.combinedCount = 0,
    this.contractedVolume = 0,
    this.measuredVolume = 0,
    this.loadedVolume = 0,
    this.unloadedVolume = 0,
    this.tripCount = 0,
    this.openHaulCount = 0,
    this.equipmentCount = 0,
    this.employeeCount = 0,
    this.progressPercent = 0,
  });

  final int projectCount;
  final int overdueCount;
  final int longCount;
  final int shortCount;
  final int combinedCount;
  final double contractedVolume;
  final double measuredVolume;
  final double loadedVolume;
  final double unloadedVolume;
  final int tripCount;
  final int openHaulCount;
  final int equipmentCount;
  final int employeeCount;
  final double progressPercent;

  factory OpsBoardTotals.fromJson(Map<String, dynamic>? json) {
    return OpsBoardTotals(
      projectCount: asInt(json?['projectCount']),
      overdueCount: asInt(json?['overdueCount']),
      longCount: asInt(json?['longCount']),
      shortCount: asInt(json?['shortCount']),
      combinedCount: asInt(json?['combinedCount']),
      contractedVolume: asDouble(json?['contractedVolume']) ?? 0,
      measuredVolume: asDouble(json?['measuredVolume']) ?? 0,
      loadedVolume: asDouble(json?['loadedVolume']) ?? 0,
      unloadedVolume: asDouble(json?['unloadedVolume']) ?? 0,
      tripCount: asInt(json?['tripCount']),
      openHaulCount: asInt(json?['openHaulCount']),
      equipmentCount: asInt(json?['equipmentCount']),
      employeeCount: asInt(json?['employeeCount']),
      progressPercent: asDouble(json?['progressPercent']) ?? 0,
    );
  }
}

class OpsBoardResult {
  const OpsBoardResult({
    this.totals = const OpsBoardTotals(),
    this.projects = const [],
  });

  final OpsBoardTotals totals;
  final List<OpsBoardItem> projects;

  factory OpsBoardResult.fromJson(Map<String, dynamic> json) {
    final items = json['projects'];
    return OpsBoardResult(
      totals: OpsBoardTotals.fromJson(
        json['totals'] is Map
            ? Map<String, dynamic>.from(json['totals'] as Map)
            : null,
      ),
      projects:
          items is List
              ? items
                  .whereType<Map>()
                  .map((row) => OpsBoardItem.fromJson(Map<String, dynamic>.from(row)))
                  .toList()
              : const [],
    );
  }
}

class OpsEquipment {
  const OpsEquipment({
    required this.id,
    required this.projectEquipmentId,
    required this.kind,
    required this.role,
    required this.plateNumber,
    this.make,
    this.model,
    this.equipmentType,
    this.isTrailer,
    this.trailerOne,
    this.trailerTwo,
    this.notes,
  });

  final String id;
  final String projectEquipmentId;
  final String kind;
  final String role;
  final String plateNumber;
  final String? make;
  final String? model;
  final String? equipmentType;
  final String? isTrailer;
  final String? trailerOne;
  final String? trailerTwo;
  final String? notes;

  String get trailerLabel {
    if (isTrailer == 'one') return trailerOne ?? '—';
    if (isTrailer == 'two') {
      final plates = [trailerOne, trailerTwo].whereType<String>().join('-');
      return plates.isEmpty ? '—' : plates;
    }
    return 'Дан';
  }

  factory OpsEquipment.fromJson(Map<String, dynamic> json) {
    final equipment =
        json['equipment'] is Map
            ? Map<String, dynamic>.from(json['equipment'] as Map)
            : const <String, dynamic>{};
    String? trailerPlate(dynamic raw) {
      if (raw is! Map) return null;
      return asString(raw['plateNumber']);
    }

    return OpsEquipment(
      id: json['equipmentId']?.toString() ?? equipment['id']?.toString() ?? '',
      projectEquipmentId: json['id']?.toString() ?? json['projectEquipmentId']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'long',
      role: json['role']?.toString() ?? 'primary',
      plateNumber: equipment['plateNumber']?.toString() ?? '',
      make: asString(equipment['make']),
      model: asString(equipment['model']),
      equipmentType: asString(equipment['equipmentType']),
      isTrailer: asString(equipment['isTrailer']),
      trailerOne: trailerPlate(equipment['trailerOne']),
      trailerTwo: trailerPlate(equipment['trailerTwo']),
      notes: asString(json['notes']),
    );
  }
}

class OpsEmployee {
  const OpsEmployee({
    required this.id,
    required this.employeeId,
    required this.name,
    this.code,
    this.duty,
    this.position,
    this.department,
  });

  final String id;
  final String employeeId;
  final String name;
  final String? code;
  final String? duty;
  final String? position;
  final String? department;

  factory OpsEmployee.fromJson(Map<String, dynamic> json) {
    final employee =
        json['employee'] is Map
            ? Map<String, dynamic>.from(json['employee'] as Map)
            : const <String, dynamic>{};
    final last = asString(employee['lastName']) ?? '';
    final first = asString(employee['firstName']) ?? '';
    final full = '$last $first'.trim();
    String? nestedName(dynamic raw) {
      if (raw is! Map) return null;
      return asString(raw['name']);
    }

    return OpsEmployee(
      id: json['id']?.toString() ?? '',
      employeeId: json['employeeId']?.toString() ?? employee['id']?.toString() ?? '',
      name: full.isEmpty ? (asString(employee['code']) ?? '—') : full,
      code: asString(employee['code']),
      duty: asString(json['duty']),
      position: nestedName(employee['position']),
      department: nestedName(employee['department']),
    );
  }
}

class OpsHaul {
  const OpsHaul({
    required this.id,
    required this.projectEquipmentId,
    required this.kind,
    required this.status,
    required this.loadedAt,
    required this.loadedVolume,
    this.loadDriverId,
    this.loadDriverName,
    this.unloadedAt,
    this.unloadedVolume,
    this.unloadDriverName,
    this.emptyInbound = false,
    this.tareWeightKg,
    this.containerWeightKg,
    this.containerNo,
    this.contractNo,
    this.notes,
    this.plateNumber,
  });

  final String id;
  final String projectEquipmentId;
  final String kind;
  final String status;
  final String loadedAt;
  final double loadedVolume;
  final String? loadDriverId;
  final String? loadDriverName;
  final String? unloadedAt;
  final double? unloadedVolume;
  final String? unloadDriverName;
  final bool emptyInbound;
  final double? tareWeightKg;
  final double? containerWeightKg;
  final String? containerNo;
  final String? contractNo;
  final String? notes;
  final String? plateNumber;

  factory OpsHaul.fromJson(Map<String, dynamic> json) {
    final equipment =
        json['equipment'] is Map
            ? Map<String, dynamic>.from(json['equipment'] as Map)
            : null;
    return OpsHaul(
      id: json['id']?.toString() ?? '',
      projectEquipmentId: json['projectEquipmentId']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'long',
      status: json['status']?.toString() ?? '',
      loadedAt: json['loadedAt']?.toString() ?? '',
      loadedVolume: asDouble(json['loadedVolume']) ?? 0,
      loadDriverId: asString(json['loadDriverId']),
      loadDriverName: asString(json['loadDriverName']),
      unloadedAt: asString(json['unloadedAt']),
      unloadedVolume: asDouble(json['unloadedVolume']),
      unloadDriverName: asString(json['unloadDriverName']),
      emptyInbound: json['emptyInbound'] == true,
      tareWeightKg: asDouble(json['tareWeightKg']),
      containerWeightKg: asDouble(json['containerWeightKg']),
      containerNo: asString(json['containerNo']),
      contractNo: asString(json['contractNo']),
      notes: asString(json['notes']),
      plateNumber: asString(equipment?['plateNumber']),
    );
  }
}

class OpsHaulSummary {
  const OpsHaulSummary({
    required this.projectEquipmentId,
    required this.kind,
    required this.plateNumber,
    required this.tripCount,
    required this.loadedVolumeTotal,
    required this.unloadedVolumeTotal,
    this.equipmentType,
    this.openHaul,
    this.lastHaul,
    this.emptyInboundCount = 0,
  });

  final String projectEquipmentId;
  final String kind;
  final String plateNumber;
  final String? equipmentType;
  final int tripCount;
  final double loadedVolumeTotal;
  final double unloadedVolumeTotal;
  final OpsHaul? openHaul;
  final OpsHaul? lastHaul;
  final int emptyInboundCount;

  factory OpsHaulSummary.fromJson(Map<String, dynamic> json) {
    final equipment =
        json['equipment'] is Map
            ? Map<String, dynamic>.from(json['equipment'] as Map)
            : const <String, dynamic>{};
    return OpsHaulSummary(
      projectEquipmentId: json['projectEquipmentId']?.toString() ?? '',
      kind: json['kind']?.toString() ?? 'long',
      plateNumber: equipment['plateNumber']?.toString() ?? '',
      equipmentType: asString(equipment['equipmentType']),
      tripCount: asInt(json['tripCount']),
      loadedVolumeTotal: asDouble(json['loadedVolumeTotal']) ?? 0,
      unloadedVolumeTotal: asDouble(json['unloadedVolumeTotal']) ?? 0,
      openHaul:
          json['openHaul'] is Map
              ? OpsHaul.fromJson(Map<String, dynamic>.from(json['openHaul'] as Map))
              : null,
      lastHaul:
          json['lastHaul'] is Map
              ? OpsHaul.fromJson(Map<String, dynamic>.from(json['lastHaul'] as Map))
              : null,
      emptyInboundCount: asInt(json['emptyInboundCount']),
    );
  }
}

class OpsSchedule {
  const OpsSchedule({
    required this.id,
    required this.startAt,
    required this.endAt,
    this.title,
    this.status = 'scheduled',
    this.allDay = false,
  });

  final String id;
  final String startAt;
  final String endAt;
  final String? title;
  final String status;
  final bool allDay;

  factory OpsSchedule.fromJson(Map<String, dynamic> json) {
    return OpsSchedule(
      id: json['id']?.toString() ?? '',
      startAt: json['startAt']?.toString() ?? '',
      endAt: json['endAt']?.toString() ?? '',
      title: asString(json['title']),
      status: json['status']?.toString() ?? 'scheduled',
      allDay: json['allDay'] == true,
    );
  }
}

class OpsCompany {
  const OpsCompany({
    required this.id,
    required this.name,
    required this.registrationNumber,
  });

  final String id;
  final String name;
  final String registrationNumber;

  factory OpsCompany.fromJson(Map<String, dynamic> json) {
    return OpsCompany(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      registrationNumber: json['registrationNumber']?.toString() ?? '',
    );
  }
}

class OpsPage<T> {
  const OpsPage({
    required this.items,
    this.total = 0,
    this.page = 1,
    this.limit = 30,
    this.totalPages = 1,
  });

  final List<T> items;
  final int total;
  final int page;
  final int limit;
  final int totalPages;
}
