import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/notification_inbox_store.dart';
import '../widgets/empty_state.dart';
import '../widgets/main_button.dart';
import '../widgets/screen_header.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _InboxListState();
}

class _InboxListState extends State<NotificationsScreen> {
  List<InboxNotification> _items = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchNotifications();
  }

  Future<void> fetchNotifications() async {
    try {
      final items = await NotificationInboxStore.instance.fetchLast();
      await NotificationInboxStore.instance.markAllRead();
      if (!mounted) return;
      setState(() {
        _items = items;
        isLoading = false;
        errorMessage = null;
      });
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = 'Мэдэгдэл ачаалж чадсангүй';
      });
    }
  }

  void _retry() {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });
    fetchNotifications();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'Мэдэгдэлүүд', showBack: true),
            Expanded(
              child: isLoading
                  ? Center(
                      child: CircularProgressIndicator(color: AppTheme.accent),
                    )
                  : errorMessage != null
                      ? ErrorRetry(message: errorMessage!, onRetry: _retry)
                      : _items.isEmpty
                          ? const Center(
                              child: EmptyState(
                                icon: Icons.notifications_none_rounded,
                                title: 'Мэдэгдэл алга',
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                              itemCount: _items.length,
                              itemBuilder: (context, index) {
                                final item = _items[index];
                                final when = DateFormat('yyyy-MM-dd HH:mm')
                                    .format(item.createdAt.toLocal());
                                return _NotificationRow(
                                  title: item.title,
                                  body: item.body,
                                  when: when,
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotificationRow extends StatelessWidget {
  const _NotificationRow({
    required this.title,
    required this.body,
    required this.when,
  });

  final String title;
  final String body;
  final String when;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              Icons.notifications_outlined,
              color: AppTheme.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text,
                  ),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    body,
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      height: 21 / 15,
                      color: AppTheme.text,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  when,
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    height: 19 / 14,
                    color: AppTheme.muted,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
