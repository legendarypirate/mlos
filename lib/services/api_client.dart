import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../color/color.dart';
import '../config/app_config.dart';
import '../navigation/app_navigator.dart';
import '../screen/auth_gate.dart';
import '../utils/api_error_message.dart';
import 'device_service.dart';
import 'push_notification_service.dart';
import 'notification_inbox_store.dart';
import 'realtime_socket.dart';

Map<String, dynamic> unwrapApiPayload(Map<String, dynamic> map) {
  if (map['success'] == true && map.containsKey('data')) {
    final data = map['data'];
    if (data is Map<String, dynamic>) return data;
    return {'data': data};
  }
  return map;
}

class ApiClient {
  static const sessionDays = 30;
  static const _mustChangePasswordKey = 'must_change_password';

  /// True when the user must change password on mobile before using the app.
  static Future<bool> mustChangePasswordRequired() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_mustChangePasswordKey) ?? false;
  }

  static Future<void> setMustChangePasswordRequired(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_mustChangePasswordKey, value);
  }

  static bool readMustChangePasswordFlag(
    Map<String, dynamic> data, {
    Map<String, dynamic>? user,
  }) {
    if (data['must_change_password'] == true) return true;
    if (user?['must_change_password'] == true) return true;
    return false;
  }

  static Future<void> changeMobilePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await post(
      '/api/v1/auth/mobile_change_password',
      body: {
        'currentPassword': currentPassword.trim(),
        'newPassword': newPassword.trim(),
      },
    );

    final decoded = jsonDecode(response.body.isNotEmpty ? response.body : '{}');
    if (decoded is! Map<String, dynamic>) {
      throw ApiException('Серверийн алдаа гарлаа', status: response.statusCode);
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final payload = unwrapApiPayload(decoded);
      final stillRequired = payload['must_change_password'] == true;
      await setMustChangePasswordRequired(stillRequired);
      return;
    }

    final nested = decoded['data'];
    final raw =
        decoded['message']?.toString() ??
        (nested is Map ? nested['message']?.toString() : null);
    throw ApiException(
      sanitizeApiMessage(
        raw,
        fallback: 'Нууц үг солиход алдаа гарлаа',
        statusCode: response.statusCode,
      ),
      status: response.statusCode,
      code: decoded['code']?.toString(),
    );
  }

  static Future<Map<String, String>> authHeaders({
    bool json = true,
    bool includeDevice = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final deviceId =
        prefs.getString('device_id') ?? prefs.getString('stable_device_id');

    return Url.headers(
      json: json,
      token: token,
      deviceId: includeDevice ? deviceId : null,
    );
  }

  static Uri uri(String path) => Uri.parse('${AppConfig.apiBaseUrl}$path');

  static Future<http.Response> get(String path, {bool includeDevice = true}) {
    return _send('GET', path, includeDevice: includeDevice);
  }

  static Future<http.Response> post(
    String path, {
    Map<String, dynamic>? body,
    bool includeDevice = true,
  }) {
    return _send('POST', path, body: body, includeDevice: includeDevice);
  }

  static Future<http.Response> patch(
    String path, {
    Map<String, dynamic>? body,
    bool includeDevice = true,
  }) {
    return _send('PATCH', path, body: body, includeDevice: includeDevice);
  }

  static Future<http.Response> put(
    String path, {
    Map<String, dynamic>? body,
    bool includeDevice = true,
  }) {
    return _send('PUT', path, body: body, includeDevice: includeDevice);
  }

  static Future<http.Response> delete(
    String path, {
    Map<String, dynamic>? body,
    bool includeDevice = true,
  }) {
    return _send('DELETE', path, body: body, includeDevice: includeDevice);
  }

  static Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool includeDevice = true,
  }) async {
    try {
      final headers = await authHeaders(includeDevice: includeDevice);
      final uri = ApiClient.uri(path);

      http.Response response;
      switch (method) {
        case 'GET':
          response = await http.get(uri, headers: headers);
        case 'POST':
          response = await http.post(
            uri,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          );
        case 'PATCH':
          response = await http.patch(
            uri,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          );
        case 'PUT':
          response = await http.put(
            uri,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          );
        case 'DELETE':
          response = await http.delete(
            uri,
            headers: headers,
            body: body == null ? null : jsonEncode(body),
          );
        default:
          throw UnsupportedError('Unsupported method: $method');
      }

      if (response.statusCode == 401 && path != '/api/v1/auth/refresh') {
        final refreshed = await tryRefreshToken();
        if (refreshed) {
          return _send(method, path, body: body, includeDevice: includeDevice);
        }
      }

      return response;
    } on ApiException {
      rethrow;
    } on SocketException catch (e) {
      rethrowAsApiException(e);
    } on http.ClientException catch (e) {
      rethrowAsApiException(e);
    } on FormatException catch (e) {
      rethrowAsApiException(e);
    } catch (e) {
      rethrowAsApiException(e);
    }
  }

  static Future<void> saveSession({
    required int userId,
    required String token,
    required String deviceId,
    String? userName,
    String? userPhone,
    String? deviceStatus,
    bool? deviceCanAccess,
    int? expiresInSeconds,
    List<String>? permissions,
    String? roleName,
    bool? mustChangePasswordRequired,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final days =
        expiresInSeconds != null
            ? (expiresInSeconds / 86400).ceil().clamp(1, sessionDays)
            : sessionDays;
    final expiresAt = DateTime.now().add(Duration(days: days));

    await prefs.setInt('user_id', userId);
    await prefs.setString('auth_token', token);
    await prefs.setString('device_id', deviceId);
    await prefs.setString('stable_device_id', deviceId);
    await prefs.setString('auth_expires_at', expiresAt.toIso8601String());
    await prefs.setBool('remember_me', true);
    if (userName != null) await prefs.setString('user_name', userName);
    if (userPhone != null) await prefs.setString('user_phone', userPhone);

    final access = deviceCanAccess ?? false;
    await prefs.setBool('device_can_access', access);
    final status = deviceStatus?.trim();
    if (status != null && status.isNotEmpty) {
      await prefs.setString('device_status', status);
    } else {
      await prefs.setString('device_status', access ? 'approved' : 'pending');
    }
    if (permissions != null) {
      await prefs.setStringList('user_permissions', permissions);
    }
    if (roleName != null) await prefs.setString('user_role', roleName);
    await prefs.setBool(
      _mustChangePasswordKey,
      mustChangePasswordRequired ?? false,
    );
    // Fire-and-forget realtime socket for in-app WS notifications.
    // ignore: unawaited_futures
    RealtimeSocket.instance.reconnectWithFreshToken();
    // ignore: unawaited_futures
    PushNotificationService.instance.init();
    NotificationInboxStore.instance.start();
  }

  /// Permission keys granted to the current user (e.g. `fuel.issues:create`).
  static Future<List<String>> getPermissions() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList('user_permissions') ?? const [];
  }

  /// True when the user has the given permission key. Admin roles (`*`) pass all.
  static Future<bool> hasPermission(String key) async {
    final perms = await getPermissions();
    if (perms.contains('*') || perms.contains(key)) return true;
    // A module-level grant (e.g. "fuel:module" or "fuel:*") implies its menus.
    final module = key.split(RegExp(r'[.:]')).first;
    return perms.any((p) => p == '$module:*' || p == '$module:module');
  }

  /// Exact catalog key only — does not treat `fuel:module` as every fuel tab.
  static Future<bool> hasExactPermission(String key) async {
    final perms = await getPermissions();
    return perms.contains('*') || perms.contains(key);
  }

  static Future<bool> hasAnyExactPermission(List<String> keys) async {
    final perms = await getPermissions();
    if (perms.contains('*')) return true;
    return keys.any(perms.contains);
  }

  /// True when a stored token exists and the local session window has not expired.
  static Future<bool> hasValidSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null || token.isEmpty) return false;

    final expiresRaw = prefs.getString('auth_expires_at');
    if (expiresRaw == null || expiresRaw.isEmpty) {
      // Legacy sessions without expiry — treat as valid and refresh on next API call.
      return true;
    }

    final expiresAt = DateTime.tryParse(expiresRaw);
    if (expiresAt == null) return true;

    if (DateTime.now().isBefore(expiresAt)) return true;

    return tryRefreshToken();
  }

  static Future<bool> tryRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null || token.isEmpty) return false;

    try {
      final deviceId =
          prefs.getString('device_id') ?? prefs.getString('stable_device_id');
      final headers = Url.headers(json: true, token: token, deviceId: deviceId);
      final response = await http.post(
        uri('/api/v1/auth/refresh'),
        headers: headers,
      );
      if (response.statusCode < 200 || response.statusCode >= 300) return false;

      final json = jsonDecode(response.body);
      if (json is! Map<String, dynamic>) return false;
      final payload = unwrapApiPayload(json);
      if (payload['token'] == null) return false;

      final newToken = payload['token'].toString();
      final expiresIn =
          payload['expiresIn'] is num
              ? (payload['expiresIn'] as num).toInt()
              : null;
      await prefs.setString('auth_token', newToken);
      final days =
          expiresIn != null
              ? (expiresIn / 86400).ceil().clamp(1, sessionDays)
              : sessionDays;
      await prefs.setString(
        'auth_expires_at',
        DateTime.now().add(Duration(days: days)).toIso8601String(),
      );
      await prefs.setBool(
        _mustChangePasswordKey,
        readMustChangePasswordFlag(payload),
      );
      final refreshedPerms = payload['permissions'];
      if (refreshedPerms is List) {
        await prefs.setStringList(
          'user_permissions',
          refreshedPerms.map((e) => e.toString()).toList(),
        );
      }
      // ignore: unawaited_futures
      RealtimeSocket.instance.reconnectWithFreshToken();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    final stableDeviceId = prefs.getString('stable_device_id');
    final deviceId = prefs.getString('device_id');

    await prefs.remove('user_id');
    await prefs.remove('auth_token');
    await prefs.remove('auth_expires_at');
    await prefs.remove('user_name');
    await prefs.remove('user_phone');
    await prefs.remove('device_status');
    await prefs.remove('device_can_access');
    await prefs.remove('user_permissions');
    await prefs.remove('user_role');
    await prefs.remove(_mustChangePasswordKey);
    await prefs.setBool('remember_me', false);

    // Keep device fingerprint so re-login does not register as a new device.
    final preserved = stableDeviceId ?? deviceId;
    if (preserved != null && preserved.isNotEmpty) {
      await prefs.setString('stable_device_id', preserved);
      await prefs.setString('device_id', preserved);
    }
    RealtimeSocket.instance.disconnect();
  }

  /// Server sign-out + wipe local session + reset app to login gate.
  static Future<void> logout() async {
    try {
      await post('/api/v1/auth/mobile_logout');
    } catch (_) {
      // Still clear locally even if offline.
    }
    await clearSession();
    rootNavigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const CheckAuth()),
      (_) => false,
    );
  }

  static Future<bool> canAccessMobileFeatures() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('device_can_access') ?? false;
  }

  static const devicePendingMessage =
      'Шинэ төхөөрөмж илэрлээ. Админ баталгаажуулах хүртэл хүлээнэ үү. '
      'Баталгаажсаны дараа ирц болон бусад функц ашиглах боломжтой.';

  static String deviceMessageForStatus(String? status, {required bool canAccess}) {
    switch (status) {
      case 'pending':
        return devicePendingMessage;
      case 'rejected':
        return 'Энэ төхөөрөмжийг админ татгалзсан байна';
      case 'revoked':
        return 'Энэ төхөөрөмжийн эрх цуцлагдсан байна';
      case 'approved':
        if (!canAccess) {
          return 'Өөр төхөөрөмж зөвшөөрөгдсөн тул энэ төхөөрөмж идэвхгүй байна';
        }
        return '';
      default:
        return canAccess ? '' : devicePendingMessage;
    }
  }

  static Future<String?> deviceStatusMessage() async {
    final prefs = await SharedPreferences.getInstance();
    final status = prefs.getString('device_status');
    final canAccess = prefs.getBool('device_can_access') ?? false;
    final message = deviceMessageForStatus(status, canAccess: canAccess);
    return message.isEmpty ? null : message;
  }

  static Future<bool> refreshDeviceStatus() async {
    final stableId = await DeviceService.getStableDeviceId();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('device_id', stableId);

    final response = await get('/api/v1/devices/mobile/me');
    if (response.statusCode < 200 || response.statusCode >= 300) {
      return prefs.getBool('device_can_access') ?? false;
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return prefs.getBool('device_can_access') ?? false;
    }

    final data = unwrapApiPayload(decoded);
    Map<String, dynamic> device =
        data['device'] is Map<String, dynamic>
            ? Map<String, dynamic>.from(data['device'] as Map<String, dynamic>)
            : Map<String, dynamic>.from(data);

    if (device['status'] == null && data['status'] != null) {
      device = Map<String, dynamic>.from(data);
    }

    if (device['status'] == null) {
      await prefs.setString('device_status', 'pending');
      await prefs.setBool('device_can_access', false);
      return false;
    }

    final serverDeviceId = device['device_id']?.toString().trim();
    if (serverDeviceId != null &&
        serverDeviceId.isNotEmpty &&
        serverDeviceId != stableId) {
      // Never inherit approval from another device fingerprint.
      await prefs.setString('device_status', 'pending');
      await prefs.setBool('device_can_access', false);
      return false;
    }

    await prefs.setString('device_status', device['status'].toString());
    await prefs.setBool('device_can_access', device['can_access'] == true);
    return device['can_access'] == true;
  }

  static String resolveDeviceMessage(Map<String, dynamic>? deviceInfo) {
    if (deviceInfo == null) return devicePendingMessage;
    final fromServer = deviceInfo['message']?.toString();
    if (fromServer != null && fromServer.trim().isNotEmpty) return fromServer.trim();
    return deviceMessageForStatus(
      deviceInfo['status']?.toString(),
      canAccess: deviceInfo['can_access'] == true,
    );
  }
}
