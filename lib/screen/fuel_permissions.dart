import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_client.dart';

/// Mobile fuel tabs: catalog keys, web fuel RBAC, or нярав/admin role.
///
/// `hasExactPermission('fuel.issue')` hid the hub from fuel clerks / admins
/// who only have web `fuel:module` / `fuel.issues:create`. Drivers keep
/// using the mobile catalog keys assigned on the role.
abstract final class FuelPermissions {
  static const mobileIssue = 'fuel.issue';
  static const mobileReceive = 'fuel.receive';
  static const mobileTransfer = 'fuel.transfer';
  static const mobileIntake = 'fuel.intake';

  static const webIssueCreate = 'fuel.issues:create';
  static const webIntakeCreate = 'fuel.intakes:create';

  static Future<bool> canIssue() async =>
      await ApiClient.hasPermission(mobileIssue) ||
      await ApiClient.hasPermission(webIssueCreate) ||
      await _isFuelClerkOrAdmin();

  static Future<bool> canReceive() async =>
      await ApiClient.hasPermission(mobileReceive) ||
      await ApiClient.hasPermission(mobileIssue) ||
      await ApiClient.hasPermission(webIssueCreate) ||
      await _isFuelClerkOrAdmin();

  static Future<bool> canTransfer() async =>
      await ApiClient.hasPermission(mobileTransfer) ||
      await ApiClient.hasPermission(webIssueCreate) ||
      await _isFuelClerkOrAdmin();

  static Future<bool> canIntake() async =>
      await ApiClient.hasPermission(mobileIntake) ||
      await ApiClient.hasPermission(webIntakeCreate) ||
      await _isFuelClerkOrAdmin();

  static Future<bool> canAny() async =>
      await canIssue() ||
      await canReceive() ||
      await canTransfer() ||
      await canIntake();

  static Future<bool> _isFuelClerkOrAdmin() async {
    final prefs = await SharedPreferences.getInstance();
    final role = (prefs.getString('user_role') ?? '').trim().toLowerCase();
    if (role.isEmpty) return false;
    if (role.contains('жолооч') || role.contains('driver')) return false;
    return role.contains('нярав') ||
        role.contains('түлш') ||
        role.contains('tvlsh') ||
        role.contains('admin') ||
        role.contains('админ') ||
        role.contains('superadmin') ||
        role.contains('механик') ||
        role.contains('mechanic') ||
        role.contains('mehanic');
  }
}
