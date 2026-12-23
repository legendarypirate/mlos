import 'models/inspection_models.dart';

InspectionSession sessionFromHandoverSummary(Map<String, dynamic> row) {
  final equipment = row['equipment'];
  String plate = '';
  if (equipment is Map) {
    plate = equipment['plateNumber']?.toString() ?? '';
  }

  final kindRaw = row['kind']?.toString() ?? 'startShift';
  final kind = HandoverKind.values.firstWhere(
    (e) => e.name == kindRaw,
    orElse: () => HandoverKind.startShift,
  );

  final completedAt = DateTime.tryParse(row['completedAt']?.toString() ?? '');
  final createdAt = DateTime.tryParse(row['createdAt']?.toString() ?? '');

  final involvementRaw = row['involvement']?.toString() ?? 'given';
  final involvement = HandoverInvolvement.values.firstWhere(
    (e) => e.name == involvementRaw,
    orElse: () => HandoverInvolvement.given,
  );

  return InspectionSession(
    id: row['id']?.toString() ?? '',
    kind: kind,
    tractorEquipmentId: row['equipmentId']?.toString() ?? '',
    tractorPlate: plate,
    driverName: row['driverName']?.toString() ?? '',
    receiverName: row['receiverName']?.toString() ?? '',
    route: row['route']?.toString() ?? '',
    comment: row['comment']?.toString() ?? '',
    startedAt: createdAt ?? completedAt ?? DateTime.now(),
    completedAt: completedAt,
    involvement: involvement,
  );
}

InspectionSession? sessionFromHandoverDetail(Map<String, dynamic> row) {
  final payload = row['payload'];
  if (payload is! Map) return sessionFromHandoverSummary(row);
  final map = Map<String, dynamic>.from(payload);
  final serverId = row['id']?.toString();
  if (serverId != null && serverId.isNotEmpty) {
    map['id'] = serverId;
  }
  final session = InspectionSession.fromJson(map);
  final completedAt = DateTime.tryParse(row['completedAt']?.toString() ?? '');
  if (completedAt != null) {
    session.completedAt = completedAt;
  }
  final comment = row['comment']?.toString();
  if (comment != null && comment.trim().isNotEmpty) {
    session.comment = comment.trim();
  }
  final involvementRaw = row['involvement']?.toString();
  if (involvementRaw != null) {
    session.involvement = HandoverInvolvement.values.firstWhere(
      (e) => e.name == involvementRaw,
      orElse: () => session.involvement,
    );
  }
  return session;
}
