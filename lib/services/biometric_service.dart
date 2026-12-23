import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum BiometricAvailability {
  available,
  noHardware,
  noEnrollment,
  unavailable,
}

class BiometricService {
  static const _enabledKey = 'biometric_enabled';
  static const _promptedKey = 'biometric_prompted';

  static final LocalAuthentication _auth = LocalAuthentication();

  static bool get isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static String get loginLabel =>
      isIOS ? 'Face ID-ээр нэвтрэх' : 'Хурууны хээгээр нэвтрэх';

  static String get setupPromptTitle =>
      isIOS ? 'Face ID нэвтрэх' : 'Биометрик нэвтрэх';

  static String get setupPromptMessage =>
      isIOS
          ? 'Цаашид Face ID-ээр нэвтрэх үү?'
          : 'Цаашид хурууны хээгээр нэвтрэх үү?';

  static String get enablePromptReason =>
      isIOS
          ? 'Face ID-ээр нэвтрэхийг идэвхжүүлнэ үү'
          : 'Хурууны хээгээр нэвтрэхийг идэвхжүүлнэ үү';

  static String get authenticateReason =>
      isIOS
          ? 'Нэвтрэхийн тулд Face ID ашиглана уу'
          : 'Нэвтрэхийн тулд хурууны хээ ашиглана уу';

  static String get appUnlockReason =>
      isIOS
          ? 'Апп руу нэвтрэхийн тулд Face ID ашиглана уу'
          : 'Апп руу нэвтрэхийн тулд хурууны хээ ашиглана уу';

  static String get sessionRequiredMessage =>
      isIOS
          ? 'Эхлээд энгийнээр нэвтэрч Face ID идэвхжүүлнэ үү'
          : 'Эхлээд энгийнээр нэвтэрч хурууны хээг идэвхжүүлнэ үү';

  static String get disabledDialogTitle =>
      isIOS ? 'Face ID идэвхгүй байна' : 'Биометрик нэвтрэх идэвхгүй байна';

  static String get disabledDialogMessage =>
      isIOS
          ? 'Профайл дотроос Face ID нэвтрэхийг идэвхжүүлнэ үү.'
          : 'Профайл дотроос биометрик нэвтрэхийг идэвхжүүлнэ үү.';

  static String get noEnrollmentMessage =>
      isIOS
          ? 'Face ID тохируулаагүй байна. Тохиргооноос Face ID идэвхжүүлнэ үү.'
          : 'Хурууны хээ эсвэл дэлгэцийн түгжээ Android дээр тохируулаагүй байна.';

  static String get unavailableMessage =>
      isIOS
          ? 'Face ID тохиргоогоо шалгаад дахин оролдоно уу.'
          : 'Android биометрик тохиргоогоо шалгаад дахин оролдоно уу.';

  static String get unavailableDialogTitle =>
      isIOS ? 'Face ID боломжгүй байна' : 'Биометрик боломжгүй байна';

  static IconData get icon =>
      isIOS ? Icons.face_rounded : Icons.fingerprint;

  static Future<bool> isEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_enabledKey) ?? false;
  }

  static Future<void> setEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, value);
  }

  static Future<bool> hasPrompted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_promptedKey) ?? false;
  }

  static Future<void> markPrompted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_promptedKey, true);
  }

  static Future<bool> isAvailable() async {
    return (await getAvailability()) == BiometricAvailability.available;
  }

  static bool _hasPlatformBiometric(List<BiometricType> biometrics) {
    if (isIOS) {
      return biometrics.contains(BiometricType.face) ||
          biometrics.contains(BiometricType.fingerprint);
    }
    if (isAndroid) {
      return biometrics.contains(BiometricType.fingerprint) ||
          biometrics.contains(BiometricType.strong) ||
          biometrics.contains(BiometricType.weak);
    }
    return biometrics.isNotEmpty;
  }

  static Future<BiometricAvailability> getAvailability() async {
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return BiometricAvailability.noHardware;

      final canCheck = await _auth.canCheckBiometrics;
      final biometrics = await _auth.getAvailableBiometrics();
      if (canCheck && _hasPlatformBiometric(biometrics)) {
        return BiometricAvailability.available;
      }
      return BiometricAvailability.noEnrollment;
    } catch (_) {
      return BiometricAvailability.unavailable;
    }
  }

  static Future<bool> authenticate({String? reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason ?? authenticateReason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
