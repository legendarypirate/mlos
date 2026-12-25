import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../color/color.dart';
import '../home/home.dart';
import '../screen/force_update.dart';
import '../screen/login.dart';
import '../screen/mobile_change_password.dart';
import '../services/api_client.dart';
import '../services/biometric_service.dart';
import '../services/device_service.dart';
import '../services/mobile_app_config.dart';
import '../services/mobile_session_store.dart';
import '../services/notification_inbox_store.dart';
import '../services/push_notification_service.dart';
import '../services/realtime_socket.dart';

enum _AuthRoute { loading, login, changePassword, home, forceUpdate }

/// App entry gate — restores session or shows login.
class CheckAuth extends StatefulWidget {
  const CheckAuth({super.key});

  @override
  State<CheckAuth> createState() => _CheckAuthState();
}

class _CheckAuthState extends State<CheckAuth> {
  _AuthRoute _route = _AuthRoute.loading;
  MobileAppConfig _appConfig = MobileAppConfig.disabled;

  @override
  void initState() {
    super.initState();
    _checkIfLoggedIn();
  }

  Future<void> _checkIfLoggedIn() async {
    final appConfig = await MobileAppConfigService.fetch();
    if (appConfig.requiresUpdate) {
      if (!mounted) return;
      setState(() {
        _appConfig = appConfig;
        _route = _AuthRoute.forceUpdate;
      });
      return;
    }

    final hasSession = await ApiClient.hasValidSession();
    var allowEntry = hasSession;

    if (hasSession) {
      final stableId = await DeviceService.getStableDeviceId();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('device_id', stableId);
      await ApiClient.refreshDeviceStatus();
      await mobileSessionStore.hydrateFromPrefs();
      await mobileSessionStore.refreshDeviceStatus(force: true);
      mobileSessionStore.refreshProfile();
      unawaited(RealtimeSocket.instance.connect());
      NotificationInboxStore.instance.start();
      if (pushSupportedOnPlatform) {
        unawaited(PushNotificationService.instance.init());
      }

      if (await ApiClient.mustChangePasswordRequired()) {
        if (!mounted) return;
        setState(() => _route = _AuthRoute.changePassword);
        return;
      }

      final biometricEnabled = await BiometricService.isEnabled();
      if (biometricEnabled) {
        allowEntry = await BiometricService.authenticate(
          reason: BiometricService.appUnlockReason,
        );
      }
    } else {
      RealtimeSocket.instance.disconnect();
    }

    if (!mounted) return;
    setState(() {
      _route = allowEntry ? _AuthRoute.home : _AuthRoute.login;
    });
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    switch (_route) {
      case _AuthRoute.loading:
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: Center(
            child: CircularProgressIndicator(color: AppTheme.accent),
          ),
        );
      case _AuthRoute.home:
        return Home();
      case _AuthRoute.changePassword:
        return const MobileChangePasswordScreen();
      case _AuthRoute.forceUpdate:
        return ForceUpdateScreen(config: _appConfig);
      case _AuthRoute.login:
        return Scaffold(body: Login());
    }
  }
}
