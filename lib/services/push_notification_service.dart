import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../firebase_options.dart';
import 'api_client.dart';
import 'realtime_socket.dart';

const _notesChannelId = 'mlos_notes';
const _notesChannelName = 'Тэмдэглэлийн сануулга';
const _mealsChannelId = 'mlos_meals';
const _mealsChannelName = 'Хоол захиалга';
const _apnsChannel = MethodChannel('mlos/apns');

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  } catch (_) {}
  debugPrint('[FCM] background: ${message.messageId} ${message.data}');
}

/// FCM registration for personal-note and meal-order pushes (Android + iOS).
class PushNotificationService {
  PushNotificationService._();
  static final instance = PushNotificationService._();

  final _local = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  bool _tapHandlersBound = false;
  bool _realtimeBound = false;
  StreamSubscription<String>? _tokenSub;
  int _apnsRetries = 0;
  String? _lastBannerKey;
  DateTime? _lastBannerAt;

  /// Set from [main] so tap handling does not import screens from this service.
  void Function()? onMealReminderTap;

  Future<void> init() async {
    if (_ready) return;
    if (kIsWeb) return;
    if (!pushSupportedOnPlatform) return;

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      }
    } catch (e) {
      debugPrint('[FCM] Firebase init skipped: $e');
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _local.initialize(
      const InitializationSettings(
        android: androidInit,
        iOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        _openFromPayload(response.payload);
      },
    );

    final androidPlugin = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _notesChannelId,
        _notesChannelName,
        description: 'Хувийн тэмдэглэлийн хугацааны мэдэгдэл',
        importance: Importance.max,
      ),
    );
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        _mealsChannelId,
        _mealsChannelName,
        description: 'Өдрийн хоол захиалах сануулга',
        importance: Importance.max,
      ),
    );
    await androidPlugin?.requestNotificationsPermission();

    final iosPlugin = _local.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await iosPlugin?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );

    _bindRealtimeFallback();

    if (Firebase.apps.isEmpty) {
      _ready = true;
      debugPrint('[FCM] Local notifications ready without Firebase');
      return;
    }

    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint('[FCM] permission=${settings.authorizationStatus}');
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    await messaging.setAutoInitEnabled(true);

    if (!_tapHandlersBound) {
      _tapHandlersBound = true;
      FirebaseMessaging.onMessage.listen(_onForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(_openFromRemote);
      final initial = await messaging.getInitialMessage();
      if (initial != null) {
        _openFromRemote(initial);
      }
    }

    _tokenSub?.cancel();
    _tokenSub = messaging.onTokenRefresh.listen((token) {
      unawaited(_uploadToken(token));
    });

    _ready = true;
    debugPrint('[FCM] Initialized (${Platform.operatingSystem})');

    final isSimulator = !kIsWeb &&
        Platform.isIOS &&
        !(await DeviceInfoPlugin().iosInfo).isPhysicalDevice;

    if (isSimulator) {
      debugPrint(
        '[FCM] Simulator: foreground banners use the in-app socket; '
        'trying FCM token anyway.',
      );
      try {
        final token = await FirebaseMessaging.instance
            .getToken()
            .timeout(const Duration(seconds: 3));
        if (token != null && token.isNotEmpty) {
          await _uploadToken(token);
        }
      } catch (e) {
        debugPrint('[FCM] Simulator has no FCM token ($e)');
      }
      return;
    }

    if (!kIsWeb && Platform.isIOS) {
      try {
        await _requestApnsRegistration();
      } catch (e) {
        debugPrint('[FCM] native APNs register failed: $e');
      }
      final existing = await FirebaseMessaging.instance.getAPNSToken();
      debugPrint(
        '[FCM] APNs after register: ${existing == null ? 'missing' : 'ready'}',
      );
    }

    await registerTokenWithBackend();
  }

  void _bindRealtimeFallback() {
    if (_realtimeBound) return;
    _realtimeBound = true;
    RealtimeSocket.instance.addNotificationListener(_onRealtimeNotification);
  }

  void _onRealtimeNotification(Map<String, dynamic> notification) {
    final type = notification['type']?.toString() ?? '';
    if (type != 'mass_notification' &&
        type != 'meal_order_reminder' &&
        type != 'personal_note_deadline') {
      return;
    }
    final title = notification['title']?.toString() ?? 'Мэдэгдэл';
    final body = notification['body']?.toString() ?? '';
    debugPrint('[FCM] Realtime banner type=$type title=$title');
    unawaited(_showBanner(title, body, type));
  }

  Future<void> registerTokenWithBackend() async {
    if (!_ready) return;
    try {
      if (!kIsWeb && Platform.isIOS) {
        final apns = await _waitForApnsToken();
        if (apns == null) {
          var nativeError = '';
          try {
            nativeError =
                (await _apnsChannel.invokeMethod<String>('lastError')) ?? '';
          } catch (_) {}
          if (_apnsRetries < 5) {
            _apnsRetries += 1;
            debugPrint(
              '[FCM] APNs token not ready yet (retry $_apnsRetries)'
              '${nativeError.isNotEmpty ? ' native=$nativeError' : ''}',
            );
            try {
              await _requestApnsRegistration();
            } catch (e) {
              debugPrint('[FCM] APNs register retry failed: $e');
            }
            Future<void>.delayed(const Duration(seconds: 2), () {
              unawaited(registerTokenWithBackend());
            });
          } else {
            debugPrint(
              '[FCM] APNs token missing'
              '${nativeError.isNotEmpty ? ': $nativeError' : ''}. '
              'Use a real iPhone (not Simulator), allow notifications, '
              'and confirm the Debug provisioning profile includes Push Notifications for com.chuchu.driverpack.',
            );
          }
          return;
        }
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      _apnsRetries = 0;
      await _uploadToken(token);
    } catch (e) {
      debugPrint('[FCM] getToken failed: $e');
      if (!kIsWeb && Platform.isIOS && _apnsRetries < 5) {
        _apnsRetries += 1;
        Future<void>.delayed(const Duration(seconds: 2), () {
          unawaited(registerTokenWithBackend());
        });
      }
    }
  }

  Future<String?> _requestApnsRegistration() async {
    Object? lastError;
    for (var i = 0; i < 20; i++) {
      try {
        final hex = await _apnsChannel
            .invokeMethod<String>('register')
            .timeout(const Duration(seconds: 20));
        return hex;
      } on MissingPluginException catch (e) {
        lastError = e;
        await Future<void>.delayed(const Duration(milliseconds: 150));
      } on TimeoutException {
        throw TimeoutException(
          'Apple did not return an APNs token. Real iPhone + Push-enabled profile required.',
        );
      }
    }
    throw lastError ??
        StateError('APNs method channel was not ready after waiting.');
  }

  Future<String?> _waitForApnsToken() async {
    for (var i = 0; i < 10; i++) {
      final apns = await FirebaseMessaging.instance.getAPNSToken();
      if (apns != null && apns.isNotEmpty) return apns;
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    return null;
  }

  Future<void> _uploadToken(String token) async {
    try {
      final response = await ApiClient.put(
        '/api/v1/devices/mobile/fcm-token',
        body: {'token': token},
      );
      debugPrint('[FCM] upload status=${response.statusCode}');
    } catch (e) {
      debugPrint('[FCM] upload failed: $e');
    }
  }

  Future<void> _onForeground(RemoteMessage message) async {
    debugPrint(
      '[FCM] Foreground message: notification=${message.notification?.title} '
      'data=${message.data}',
    );
    try {
      await _showLocalNotification(message);
    } catch (e, st) {
      debugPrint('[FCM] Failed to show foreground notification: $e\n$st');
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final type = message.data['type']?.toString();
    final title = (message.notification?.title ??
            message.data['title']?.toString() ??
            'Мэдэгдэл')
        .trim();
    final body = (message.notification?.body ??
            message.data['body']?.toString() ??
            '')
        .trim();
    await _showBanner(title, body, type);
  }

  Future<void> _showBanner(String title, String body, String? type) async {
    final key = '$type|$title|$body';
    final now = DateTime.now();
    if (_lastBannerKey == key &&
        _lastBannerAt != null &&
        now.difference(_lastBannerAt!) < const Duration(seconds: 4)) {
      return;
    }
    _lastBannerKey = key;
    _lastBannerAt = now;

    final channelId =
        type == 'meal_order_reminder' ? _mealsChannelId : _notesChannelId;
    final channelName =
        type == 'meal_order_reminder' ? _mealsChannelName : _notesChannelName;

    await _local.show(
      now.millisecondsSinceEpoch.remainder(100000),
      title.isNotEmpty ? title : 'Мэдэгдэл',
      body.isNotEmpty ? body : 'Шинэ мэдэгдэл',
      NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: type == 'meal_order_reminder'
              ? 'Өдрийн хоол захиалах сануулга'
              : 'Хувийн тэмдэглэлийн хугацааны мэдэгдэл',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: type,
    );
    debugPrint('[FCM] Local notification shown: $title');
  }

  void _openFromRemote(RemoteMessage message) {
    _openFromPayload(
      message.data['type']?.toString() ?? message.data['screen']?.toString(),
    );
  }

  void _openFromPayload(String? payload) {
    if (payload != 'meal_order_reminder' && payload != 'meal_order') return;
    onMealReminderTap?.call();
  }

  Future<void> dispose() async {
    await _tokenSub?.cancel();
    _tokenSub = null;
  }
}

/// True when this platform can use FCM with current firebase_options.
bool get pushSupportedOnPlatform {
  if (kIsWeb) return false;
  return Platform.isAndroid || Platform.isIOS;
}
