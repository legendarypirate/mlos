import 'package:skyradio/services/api_client.dart';

/// Mobile catalog keys (Roles → Mobile permissions) with web RBAC fallback.
abstract final class OperationsPermissions {
  static const mobileProject = 'operations.project';
  static const mobileBoard = 'operations.board';
  static const mobileCalendar = 'operations.calendar';
  static const mobileCompany = 'operations.company';

  static const mobileOverview = 'operations.project.overview';
  static const mobileEmployee = 'operations.project.employee';
  static const mobileSchedule = 'operations.project.schedule';
  static const mobileEquipment = 'operations.project.equipment';
  static const mobileHaul = 'operations.project.haul';

  static const webProject = 'operations.project:read';
  static const webBoard = 'operations.project_board:read';
  static const webCalendar = 'operations.calendar:read';
  static const webCompany = 'operations.company:read';

  static const projectTabKeys = [
    mobileOverview,
    mobileEmployee,
    mobileSchedule,
    mobileEquipment,
    mobileHaul,
  ];

  static Future<bool> canProject() async =>
      await ApiClient.hasExactPermission(mobileProject) ||
      await ApiClient.hasPermission(webProject);

  static Future<bool> canBoard() async =>
      await ApiClient.hasExactPermission(mobileBoard) ||
      await ApiClient.hasPermission(webBoard);

  static Future<bool> canCalendar() async =>
      await ApiClient.hasExactPermission(mobileCalendar) ||
      await ApiClient.hasPermission(webCalendar);

  static Future<bool> canCompany() async =>
      await ApiClient.hasExactPermission(mobileCompany) ||
      await ApiClient.hasPermission(webCompany);

  static Future<bool> canAnyModule() async =>
      await canProject() ||
      await canBoard() ||
      await canCalendar() ||
      await canCompany();

  static Future<int> enabledMenuCount() async {
    var count = 0;
    if (await canProject()) count++;
    if (await canBoard()) count++;
    if (await canCalendar()) count++;
    if (await canCompany()) count++;
    return count;
  }

  /// Project-detail tabs the current user may open.
  ///
  /// No tab keys assigned → Тээвэр only (typical driver / field role).
  static Future<Set<String>> grantedProjectTabs() async {
    final perms = await ApiClient.getPermissions();
    if (perms.contains('*')) return {...projectTabKeys};
    final granted = projectTabKeys.where(perms.contains).toSet();
    if (granted.isNotEmpty) return granted;
    if (await canProject()) return {mobileHaul};
    return {};
  }
}
