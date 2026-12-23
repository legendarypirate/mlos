import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/notification_inbox_store.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'МЭДЭГДЭЛҮҮД', showBack: true),
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: AppTheme.goldAccent),
                    )
                  : errorMessage != null
                      ? Center(
                          child: Text(
                            errorMessage!,
                            style: GoogleFonts.nunito(color: AppTheme.mutedText),
                          ),
                        )
                      : _items.isEmpty
                          ? Center(
                              child: Text(
                                'Мэдэгдэл алга',
                                style: GoogleFonts.nunito(color: AppTheme.mutedText),
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(20),
                              itemCount: _items.length,
                              itemBuilder: (context, index) {
                                final item = _items[index];
                                final when = DateFormat('yyyy-MM-dd HH:mm')
                                    .format(item.createdAt.toLocal());
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Container(
                                    decoration: AppTheme.cardDecoration(radius: 14),
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8,
                                      ),
                                      leading: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: AppTheme.lightTeal,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Icon(
                                          Icons.notifications_outlined,
                                          color: AppTheme.primaryTeal,
                                          size: 22,
                                        ),
                                      ),
                                      title: Text(
                                        item.title,
                                        style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.darkText,
                                        ),
                                      ),
                                      subtitle: Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          item.body.isEmpty ? when : '${item.body}\n$when',
                                          style: GoogleFonts.nunito(
                                            fontSize: 13,
                                            color: AppTheme.mutedText,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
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
