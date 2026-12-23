import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'realtime_socket.dart';

class InboxNotification {
  final String id;
  final String title;
  final String body;
  final String type;
  final DateTime createdAt;
  final DateTime? readAt;

  InboxNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    required this.createdAt,
    this.readAt,
  });

  factory InboxNotification.fromJson(Map<String, dynamic> json) {
    final body = (json['body'] ?? json['description'] ?? '').toString();
    return InboxNotification(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      body: body,
      type: json['type']?.toString() ?? '',
      createdAt: DateTime.tryParse(
            json['created_at']?.toString() ?? json['createdAt']?.toString() ?? '',
          ) ??
          DateTime.now(),
      readAt: DateTime.tryParse(
        json['read_at']?.toString() ?? json['readAt']?.toString() ?? '',
      ),
    );
  }

  bool get isUnread => readAt == null;
}

/// Last-5 inbox + unread badge for the mobile bell.
class NotificationInboxStore {
  NotificationInboxStore._();
  static final instance = NotificationInboxStore._();

  static const defaultLimit = 5;

  final unreadCount = ValueNotifier<int>(0);
  bool _realtimeBound = false;

  void start() {
    _bindRealtime();
    unawaitedRefresh();
  }

  void unawaitedRefresh() {
    refreshUnread();
  }

  void _bindRealtime() {
    if (_realtimeBound) return;
    _realtimeBound = true;
    RealtimeSocket.instance.addNotificationListener(_onRealtime);
  }

  void _onRealtime(Map<String, dynamic> notification) {
    final type = notification['type']?.toString() ?? '';
    if (type != 'mass_notification' &&
        type != 'meal_order_reminder' &&
        type != 'personal_note_deadline') {
      return;
    }
    unreadCount.value += 1;
  }

  Future<void> refreshUnread() async {
    try {
      final response = await ApiClient.get(
        '/api/v1/notifications/mobile/unread-count',
      );
      if (response.statusCode < 200 || response.statusCode >= 300) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return;
      final payload = unwrapApiPayload(decoded);
      final count = payload['unreadCount'] ?? payload['unread_count'];
      unreadCount.value = (count as num?)?.toInt() ?? 0;
    } catch (e) {
      debugPrint('[Inbox] unread failed: $e');
    }
  }

  Future<List<InboxNotification>> fetchLast({int limit = defaultLimit}) async {
    final response = await ApiClient.get(
      '/api/v1/notifications/mobile?limit=$limit',
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Server error: ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body.isNotEmpty ? response.body : '{}');
    if (decoded is! Map<String, dynamic>) return [];
    final payload = unwrapApiPayload(decoded);
    final raw = payload['items'] ?? payload['data'];
    final unread = payload['unreadCount'] ?? payload['unread_count'];
    if (unread is num) unreadCount.value = unread.toInt();
    if (raw is! List) return [];
    return raw
        .whereType<Map>()
        .map((row) => InboxNotification.fromJson(Map<String, dynamic>.from(row)))
        .toList();
  }

  Future<void> markAllRead() async {
    try {
      await ApiClient.post('/api/v1/notifications/mobile/read-all');
      unreadCount.value = 0;
    } catch (e) {
      debugPrint('[Inbox] mark read failed: $e');
    }
  }
}
