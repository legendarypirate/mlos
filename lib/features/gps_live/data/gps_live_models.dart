import 'package:latlong2/latlong.dart';

const gpsOverspeedLimitKmh = 60;
const _providerOnlineFallbackSec = 15 * 60;

enum GpsLiveStatus { moving, idle, alarm, offline }

class GpsLivePosition {
  const GpsLivePosition({
    required this.vehicleId,
    required this.lat,
    required this.lng,
    required this.at,
    this.heading = 0,
    this.speed = 0,
    this.moving = false,
    this.online,
    this.overspeed = false,
    this.address,
    this.driverName,
    this.plateNumber,
    this.name,
    this.fuelPercent,
    this.fuelVolume,
    this.accOn,
    this.alarmDescription,
  });

  final String vehicleId;
  final double lat;
  final double lng;
  final DateTime? at;
  final double heading;
  final double speed;
  final bool moving;
  final bool? online;
  final bool overspeed;
  final String? address;
  final String? driverName;
  final String? plateNumber;
  final String? name;
  final double? fuelPercent;
  final double? fuelVolume;
  final bool? accOn;
  final String? alarmDescription;

  bool get hasCoords => lat.isFinite && lng.isFinite && !(lat == 0 && lng == 0);

  factory GpsLivePosition.fromJson(Map<String, dynamic> json) {
    return GpsLivePosition(
      vehicleId: json['vehicleId']?.toString() ?? '',
      lat: _asDouble(json['lat']),
      lng: _asDouble(json['lng']),
      at: DateTime.tryParse(json['at']?.toString() ?? ''),
      heading: _asDouble(json['heading']),
      speed: _asDouble(json['speed']),
      moving: json['moving'] == true,
      online: json['online'] is bool ? json['online'] as bool : null,
      overspeed: json['overspeed'] == true,
      address: json['address']?.toString(),
      driverName: json['driverName']?.toString(),
      plateNumber: json['plateNumber']?.toString(),
      name: json['name']?.toString(),
      fuelPercent: _asNullableDouble(json['fuelPercent']),
      fuelVolume: _asNullableDouble(json['fuelVolume']),
      accOn: json['accOn'] is bool ? json['accOn'] as bool : null,
      alarmDescription: json['alarmDescription']?.toString(),
    );
  }
}

class GpsLiveVehicle {
  const GpsLiveVehicle({
    required this.equipmentId,
    required this.plateNumber,
    required this.name,
    required this.driverName,
    required this.groupName,
    required this.hasCamera,
    this.position,
  });

  final String equipmentId;
  final String plateNumber;
  final String name;
  final String driverName;
  final String groupName;
  final bool hasCamera;
  final GpsLivePosition? position;

  String get title => name.trim().isEmpty ? plateNumber : name;

  bool get hasPosition => position?.hasCoords == true;

  LatLng? get point =>
      hasPosition ? LatLng(position!.lat, position!.lng) : null;

  int get lastUpdateSec {
    final at = position?.at;
    if (at == null) return 9999;
    return DateTime.now().difference(at.toLocal()).inSeconds.abs();
  }

  bool get providerOnline {
    final pos = position;
    if (pos == null || !pos.hasCoords) return false;
    if (pos.online != null) return pos.online!;
    return lastUpdateSec <= _providerOnlineFallbackSec;
  }

  bool get isOverspeed {
    final speed = position?.speed ?? 0;
    return (position?.overspeed ?? false) || speed > gpsOverspeedLimitKmh;
  }

  GpsLiveStatus get status {
    final pos = position;
    if (pos == null || !pos.hasCoords) return GpsLiveStatus.offline;
    if (!providerOnline) return GpsLiveStatus.offline;
    if (isOverspeed) return GpsLiveStatus.alarm;
    if ((pos.speed) > 1 || pos.moving) return GpsLiveStatus.moving;
    return GpsLiveStatus.idle;
  }

  String get address {
    final raw = position?.address?.trim();
    if (raw != null && raw.isNotEmpty) return raw;
    if (hasPosition) {
      return '${position!.lat.toStringAsFixed(5)}, ${position!.lng.toStringAsFixed(5)}';
    }
    return 'Байршил хүлээж байна';
  }

  GpsLiveVehicle withPosition(GpsLivePosition? next) {
    return GpsLiveVehicle(
      equipmentId: equipmentId,
      plateNumber: plateNumber,
      name: name,
      driverName: driverName,
      groupName: groupName,
      hasCamera: hasCamera,
      position: next ?? position,
    );
  }

  factory GpsLiveVehicle.fromJson(Map<String, dynamic> json) {
    return GpsLiveVehicle(
      equipmentId:
          json['equipmentId']?.toString() ??
          json['vehicleId']?.toString() ??
          '',
      plateNumber: json['plateNumber']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      driverName: json['driverName']?.toString() ?? '—',
      groupName: json['groupName']?.toString() ?? 'GPS',
      hasCamera: json['hasCamera'] == true,
    );
  }
}

String gpsStatusLabel(GpsLiveStatus status) {
  switch (status) {
    case GpsLiveStatus.moving:
      return 'Хөдөлгөөнд';
    case GpsLiveStatus.idle:
      return 'Зогссон';
    case GpsLiveStatus.alarm:
      return 'Сануулга';
    case GpsLiveStatus.offline:
      return 'Унтарсан';
  }
}

String formatGpsAgo(int seconds) {
  if (seconds >= 9999) return '—';
  if (seconds < 60) return '$seconds сек өмнө';
  if (seconds < 3600) return '${(seconds / 60).round()} мин өмнө';
  return '${(seconds / 3600).round()} цаг өмнө';
}

double _asDouble(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

double? _asNullableDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}
