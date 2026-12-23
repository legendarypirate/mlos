import 'dart:io';

import 'package:android_intent_plus/android_intent.dart';
import 'package:geolocator/geolocator.dart';

class DeviceSettingsService {
  static Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  static Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }

  static Future<void> openBiometricSettings() async {
    if (Platform.isAndroid) {
      try {
        await const AndroidIntent(
          action: 'android.settings.SECURITY_SETTINGS',
        ).launch();
        return;
      } catch (_) {
        // Fall back to app settings below.
      }
    }

    await openAppSettings();
  }
}
