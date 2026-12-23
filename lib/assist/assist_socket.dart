import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/app_config.dart';

typedef AssistWsHandler = void Function(Map<String, dynamic> message);

class AssistSocket extends ChangeNotifier {
  WebSocketChannel? _channel;
  Timer? _ping;
  bool connected = false;

  static String get wsBase {
    final uri = Uri.parse(AppConfig.apiBaseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '$scheme://${uri.host}$port/ws/assist';
  }

  void connect(String driverToken, {required AssistWsHandler onMessage}) {
    disconnect();
    final uri = Uri.parse('$wsBase?token=$driverToken');
    _channel = WebSocketChannel.connect(uri);
    connected = true;
    notifyListeners();

    _channel!.stream.listen(
      (event) {
        try {
          final map = jsonDecode(event as String) as Map<String, dynamic>;
          if (map['type'] == 'pong') return;
          onMessage(map);
        } catch (_) {}
      },
      onDone: () {
        connected = false;
        notifyListeners();
      },
      onError: (_) {
        connected = false;
        notifyListeners();
      },
    );

    _ping = Timer.periodic(const Duration(seconds: 20), (_) {
      send({'type': 'ping'});
    });
  }

  void send(Map<String, dynamic> data) {
    _channel?.sink.add(jsonEncode(data));
  }

  void disconnect() {
    _ping?.cancel();
    _channel?.sink.close();
    _channel = null;
    connected = false;
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}
