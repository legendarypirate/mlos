import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';
import '../screen/notification.dart';
import '../services/notification_inbox_store.dart';

class NotificationBellButton extends StatelessWidget {
  const NotificationBellButton({
    super.key,
    this.color,
    this.size = 24,
    this.onHero = false,
  });

  final Color? color;
  final double size;

  /// Redesign look for the brand hero headers: 48 circle in heroDeep, white
  /// icon, yellow count badge.
  final bool onHero;

  Future<void> _open(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
    await NotificationInboxStore.instance.refreshUnread();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final iconColor = color ?? AppTheme.text;
    return ValueListenableBuilder<int>(
      valueListenable: NotificationInboxStore.instance.unreadCount,
      builder: (context, unread, _) {
        final label = unread > 99 ? '99+' : '$unread';
        if (onHero) return _heroBell(context, unread, label);
        return IconButton(
          tooltip: 'Мэдэгдэл',
          onPressed: () => _open(context),
          icon: Badge(
            isLabelVisible: unread > 0,
            backgroundColor: Colors.redAccent,
            label: Text(
              label,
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

  Widget _heroBell(BuildContext context, int unread, String label) {
    return Tooltip(
      message: 'Мэдэгдэл',
      child: SizedBox(
        width: 48,
        height: 48,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: AppTheme.heroDeep,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => _open(context),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: AppTheme.heroInk,
                    size: 24,
                  ),
                ),
              ),
            ),
            if (unread > 0)
              Positioned(
                top: 2,
                right: 0,
                child: IgnorePointer(
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 20),
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppTheme.action,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      label,
                      textScaler: TextScaler.noScaling,
                      style: GoogleFonts.onest(
                        fontSize: 12,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.onAction,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
