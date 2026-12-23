class TeamAttendanceMember {
  const TeamAttendanceMember({
    required this.id,
    required this.firstName,
    required this.lastName,
    this.code,
    this.positionName,
    this.departmentId,
    this.departmentName,
    required this.present,
  });

  final String id;
  final String firstName;
  final String lastName;
  final String? code;
  final String? positionName;
  final String? departmentId;
  final String? departmentName;
  final bool present;

  String get displayName => '$lastName $firstName'.trim();

  factory TeamAttendanceMember.fromJson(Map<String, dynamic> json) {
    return TeamAttendanceMember(
      id: json['id']?.toString() ?? '',
      firstName: json['first_name']?.toString() ?? '',
      lastName: json['last_name']?.toString() ?? '',
      code: json['code']?.toString(),
      positionName: json['position_name']?.toString(),
      departmentId: json['department_id']?.toString(),
      departmentName: json['department_name']?.toString(),
      present: json['present'] == true,
    );
  }
}

class TeamAttendanceDay {
  const TeamAttendanceDay({
    required this.workDate,
    required this.canManage,
    required this.members,
  });

  final String workDate;
  final bool canManage;
  final List<TeamAttendanceMember> members;

  factory TeamAttendanceDay.fromJson(Map<String, dynamic> json) {
    final raw = json['members'];
    final list = raw is List ? raw : const <dynamic>[];
    return TeamAttendanceDay(
      workDate: json['work_date']?.toString() ?? '',
      canManage: json['can_manage'] == true,
      members: list
          .whereType<Map>()
          .map((e) => TeamAttendanceMember.fromJson(Map<String, dynamic>.from(e)))
          .where((m) => m.id.isNotEmpty)
          .toList(),
    );
  }
}
