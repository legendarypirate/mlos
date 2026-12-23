import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DeviceService {
  static final DeviceInfoPlugin _plugin = DeviceInfoPlugin();
  static const _stableIdKey = 'stable_device_id';

  /// Stable ID persisted on first launch — survives logout/relogin.
  static Future<String> getStableDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_stableIdKey);
    if (stored != null && stored.isNotEmpty) {
      return stored;
    }

    String hardwareId = '';
    try {
      if (Platform.isAndroid) {
        final info = await _plugin.androidInfo;
        if (info.id.isNotEmpty) {
          hardwareId = 'android-${info.id}';
        }
      } else if (Platform.isIOS) {
        final info = await _plugin.iosInfo;
        final vendorId = info.identifierForVendor;
        if (vendorId != null && vendorId.isNotEmpty) {
          hardwareId = 'ios-$vendorId';
        }
      }
    } catch (e) {
      debugPrint('Device info error: $e');
    }

    final stableId = hardwareId.isNotEmpty
        ? hardwareId
        : 'app-${DateTime.now().microsecondsSinceEpoch}';

    await prefs.setString(_stableIdKey, stableId);
    return stableId;
  }

  static Future<Map<String, String>> getDevicePayload() async {
    final deviceId = await getStableDeviceId();

    try {
      if (Platform.isAndroid) {
        final info = await _plugin.androidInfo;
        return {
          'device_id': deviceId,
          'device_name': '${info.brand} ${info.model}'.trim(),
          'platform': 'android',
          'model': info.model,
        };
      }

      if (Platform.isIOS) {
        final info = await _plugin.iosInfo;
        return {
          'device_id': deviceId,
          'device_name': info.name.isNotEmpty ? info.name : info.model,
          'platform': 'ios',
          'model': info.model,
        };
      }
    } catch (e) {
      debugPrint('Device info error: $e');
    }

    return {
      'device_id': deviceId,
      'device_name': 'Unknown device',
      'platform': Platform.operatingSystem,
      'model': 'unknown',
    };
  }
}
