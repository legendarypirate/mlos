import 'dart:convert';
import 'dart:io';

import 'package:package_info_plus/package_info_plus.dart';

import '../config/app_config.dart';
import 'api_client.dart';

class MobileAppConfig {
  const MobileAppConfig({
    required this.forceUpdateEnabled,
    required this.newVersion,
    required this.installedVersion,
    required this.playStoreUrl,
    required this.appStoreUrl,
    this.androidForceUpdateEnabled,
    this.androidNewVersion,
    this.iosForceUpdateEnabled,
    this.iosNewVersion,
  });

  /// Shared toggle. Used when the current store has no override.
  final bool forceUpdateEnabled;
  final String newVersion;
  final String installedVersion;
  final String playStoreUrl;
  final String appStoreUrl;
  final bool? androidForceUpdateEnabled;
  final String? androidNewVersion;
  final bool? iosForceUpdateEnabled;
  final String? iosNewVersion;

  bool get _isIos => Platform.isIOS;

  bool get effectiveForceUpdateEnabled {
    final override = _isIos ? iosForceUpdateEnabled : androidForceUpdateEnabled;
    return override ?? forceUpdateEnabled;
  }

  String get effectiveNewVersion {
    final override = _isIos ? iosNewVersion : androidNewVersion;
    if (override != null && override.isNotEmpty) return override;
    return newVersion;
  }

  /// Block on launch when force-update is on and this install is older than
  /// the configured new version for this store.
  bool get requiresUpdate {
    if (!effectiveForceUpdateEnabled) return false;
    final required = effectiveNewVersion;
    if (required.isEmpty || installedVersion.isEmpty) return false;
    return compareAppVersions(installedVersion, required) < 0;
  }

  static const disabled = MobileAppConfig(
    forceUpdateEnabled: false,
    newVersion: '',
    installedVersion: '',
    playStoreUrl: AppConfig.playStoreUrl,
    appStoreUrl: AppConfig.appStoreUrl,
  );
}

/// Numeric compare for `1.0.135` vs `1.0.136`. Missing segments count as 0.
int compareAppVersions(String a, String b) {
  List<int> parts(String raw) => raw.split('.').map(_versionSegment).toList();
  final pa = parts(a);
  final pb = parts(b);
  final n = pa.length > pb.length ? pa.length : pb.length;
  for (var i = 0; i < n; i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

int _versionSegment(String raw) {
  var n = 0;
  for (var i = 0; i < raw.length; i++) {
    final d = int.tryParse(raw[i]);
    if (d == null) break;
    n = n * 10 + d;
  }
  return n;
}

class MobileAppConfigService {
  static Future<MobileAppConfig> fetch() async {
    var installed = '';
    try {
      installed = (await PackageInfo.fromPlatform()).version.trim();
    } catch (_) {}

    try {
      final response = await ApiClient.get('/api/v1/mobile/app-config');
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return MobileAppConfig.disabled;
      }

      final decoded = jsonDecode(response.body.isNotEmpty ? response.body : '{}');
      if (decoded is! Map<String, dynamic>) return MobileAppConfig.disabled;

      final data = unwrapApiPayload(decoded);
      final android = _map(data['android']);
      final ios = _map(data['ios']);
      return MobileAppConfig(
        forceUpdateEnabled:
            data['force_update_enabled'] == true || data['forceUpdateEnabled'] == true,
        newVersion: _ver(data['new_version'] ?? data['newVersion']),
        installedVersion: installed,
        playStoreUrl: _url(
          data['play_store_url'] ?? data['playStoreUrl'],
          AppConfig.playStoreUrl,
        ),
        appStoreUrl: _url(
          data['app_store_url'] ?? data['appStoreUrl'],
          AppConfig.appStoreUrl,
        ),
        androidForceUpdateEnabled: _boolOrNull(
          android?['force_update_enabled'] ?? android?['forceUpdateEnabled'],
        ),
        androidNewVersion: _optionalVer(android?['new_version'] ?? android?['newVersion']),
        iosForceUpdateEnabled: _boolOrNull(
          ios?['force_update_enabled'] ?? ios?['forceUpdateEnabled'],
        ),
        iosNewVersion: _optionalVer(ios?['new_version'] ?? ios?['newVersion']),
      );
    } catch (_) {
      return MobileAppConfig.disabled;
    }
  }

  static Map<String, dynamic>? _map(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  static bool? _boolOrNull(Object? raw) {
    if (raw == true) return true;
    if (raw == false) return false;
    return null;
  }

  static String _ver(Object? raw) {
    final value = raw?.toString().trim() ?? '';
    if (value.isEmpty || value.toLowerCase() == 'null') return '';
    return value;
  }

  static String? _optionalVer(Object? raw) {
    final value = _ver(raw);
    return value.isEmpty ? null : value;
  }

  static String _url(Object? raw, String fallback) {
    final value = raw?.toString().trim();
    if (value == null || value.isEmpty) return fallback;
    return value;
  }
}
