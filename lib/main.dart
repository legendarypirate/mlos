import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:skyradio/color/color.dart';
import 'package:skyradio/config/app_config.dart';
import 'package:skyradio/firebase_options.dart';
import 'package:skyradio/navigation/app_navigator.dart';
import 'package:skyradio/screen/auth_gate.dart';
import 'package:skyradio/services/push_notification_service.dart';
import 'package:skyradio/theme/theme_provider.dart';

/// In debug builds only, trust the configured API host even if its TLS
/// certificate can't be verified (self-signed / incomplete chain on a
/// dev/staging server). Release builds keep full certificate verification.
class _DevHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    final apiHost = Uri.parse(AppConfig.apiBaseUrl).host;
    client.badCertificateCallback = (cert, host, port) => host == apiHost;
    return client;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kDebugMode) {
    HttpOverrides.global = _DevHttpOverrides();
  }
  if (pushSupportedOnPlatform) {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (e) {
      debugPrint('[FCM] early init skipped: $e');
    }
  }
  GoogleFonts.config.allowRuntimeFetching = true;
  await themeProvider.init();
  // Default dark for road tenant apps (Brigad look).
  if (themeProvider.mode == ThemeMode.system) {
    await themeProvider.setMode(ThemeMode.dark);
  }
  PushNotificationService.instance.onMealReminderTap = () {
    unawaited(openMealOrderFromPush());
  };
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    themeProvider.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    themeProvider.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: rootNavigatorKey,
      title: 'Road',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.materialLight,
      darkTheme: AppTheme.materialDark,
      themeMode: themeProvider.mode,
      builder: (context, child) {
        final theme = Theme.of(context);
        return AnimatedTheme(
          data: theme,
          duration: const Duration(milliseconds: 220),
          child: ColoredBox(
            color: theme.scaffoldBackgroundColor,
            child: DefaultTextStyle(
              style: GoogleFonts.nunito(color: theme.colorScheme.onSurface),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        );
      },
      home: const CheckAuth(),
    );
  }
}
