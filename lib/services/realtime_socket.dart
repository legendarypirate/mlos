import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/app_config.dart';
import '../navigation/app_navigator.dart';
import '../widgets/top_alert.dart';

typedef RealtimeNotificationHandler =
    void Function(Map<String, dynamic> notification);

/// Socket.IO client for Nest `/realtime` namespace.
///
/// Uses the mobile JWT (`type: mobile`) so peer-review pushes arrive while
/// both apps are open.
class RealtimeSocket {
  RealtimeSocket._();

  static final RealtimeSocket instance = RealtimeSocket._();

  io.Socket? _socket;
  bool _connecting = false;
  final _handlers = <RealtimeNotificationHandler>[];

  bool get isConnected => _socket?.connected == true;

  void addNotificationListener(RealtimeNotificationHandler handler) {
    _handlers.add(handler);
  }

  void removeNotificationListener(RealtimeNotificationHandler handler) {
    _handlers.remove(handler);
  }

  /// Join the tenant GPS live room and receive `vehicle:location` patches.
  VoidCallback subscribeGpsLive(
    void Function(Map<String, dynamic> payload) onLocation,
  ) {
    var cancelled = false;
    io.Socket? bound;

    void handler(dynamic raw) {
      final map = _asMap(raw);
      if (map != null) onLocation(map);
    }

    void attach(io.Socket socket) {
      bound = socket;
      socket.on('vehicle:location', handler);
      socket.on('connect', (_) {
        if (!cancelled) socket.emit('gps:live:subscribe');
      });
      if (socket.connected) socket.emit('gps:live:subscribe');
    }

    if (_socket != null) {
      attach(_socket!);
    } else {
      unawaited(
        connect().then((_) {
          if (!cancelled && _socket != null) attach(_socket!);
        }),
      );
    }

    return () {
      cancelled = true;
      bound?.off('vehicle:location', handler);
      if (bound?.connected == true) {
        bound?.emit('gps:live:unsubscribe');
      }
    };
  }

  static String get socketUrl {
    final uri = Uri.parse(AppConfig.apiBaseUrl);
    final scheme = uri.scheme == 'https' ? 'https' : 'http';
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '$scheme://${uri.host}$port/realtime';
  }

  Future<void> connect() async {
    if (_socket?.connected == true || _connecting) return;

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token')?.trim();
    if (token == null || token.isEmpty) return;

    _connecting = true;
    try {
      _socket?.dispose();
      final socket = io.io(
        socketUrl,
        io.OptionBuilder()
            .setTransports(['websocket', 'polling'])
            .enableReconnection()
            .setReconnectionAttempts(999999)
            .setAuth({'token': token})
            .enableForceNew()
            .build(),
      );

      socket.onConnect((_) {
        debugPrint('[Realtime] connected ${socket.id}');
      });
      socket.onDisconnect((reason) {
        debugPrint('[Realtime] disconnected: $reason');
      });
      socket.onConnectError((err) {
        debugPrint('[Realtime] connect_error: $err');
      });
      socket.on('connected', (data) {
        debugPrint('[Realtime] handshake ok: $data');
      });
      socket.on('notification', (raw) {
        final map = _asMap(raw);
        if (map == null) return;
        _onNotification(map);
      });

      _socket = socket;
      socket.connect();
    } finally {
      _connecting = false;
    }
  }

  Future<void> reconnectWithFreshToken() async {
    disconnect();
    await connect();
  }

  void disconnect() {
    _socket?.dispose();
    _socket = null;
    _connecting = false;
  }

  void _onNotification(Map<String, dynamic> notification) {
    for (final handler in List<RealtimeNotificationHandler>.from(_handlers)) {
      try {
        handler(notification);
      } catch (e) {
        debugPrint('[Realtime] handler error: $e');
      }
    }

    final title = notification['title']?.toString() ?? 'Мэдэгдэл';
    final body = notification['body']?.toString() ?? '';
    final message = body.isEmpty ? title : '$title\n$body';

    final ctx = rootNavigatorKey.currentContext;
    if (ctx == null || !ctx.mounted) return;

    final type = notification['type']?.toString() ?? '';
    if (type == 'mass_notification' ||
        type == 'meal_order_reminder' ||
        type == 'personal_note_deadline') {
      return;
    }

    final alertType = switch (type) {
      'peer_review_created' || 'peer_review_replied' => TopAlertType.info,
      _ => TopAlertType.info,
    };

    showTopAlert(ctx, message, type: alertType);
  }

  static Map<String, dynamic>? _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) {
      return raw.map((key, value) => MapEntry(key.toString(), value));
    }
    return null;
  }
}
