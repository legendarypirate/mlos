import 'package:flutter/material.dart';

import '../color/color.dart';
import '../screen/notification.dart';
import '../services/notification_inbox_store.dart';

class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({
    super.key,
    this.color,
    this.size = 24,
  });

  final Color? color;
  final double size;

  Future<void> _open(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
    await NotificationInboxStore.instance.refreshUnread();
  }

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? AppTheme.darkText;
    return ValueListenableBuilder<int>(
      valueListenable: NotificationInboxStore.instance.unreadCount,
      builder: (context, unread, _) {
        return IconButton(
          tooltip: 'Мэдэгдэл',
          onPressed: () => _open(context),
          icon: Badge(
            isLabelVisible: unread > 0,
            backgroundColor: Colors.redAccent,
            label: Text(
              unread > 99 ? '99+' : '$unread',
              style: const TextStyle(fontSize: 10, color: Colors.white),
            ),
            child: Icon(
              Icons.notifications_outlined,
              color: iconColor,
              size: size,
            ),
          ),
        );
      },
    );
  }
}
