import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/notification_bell_button.dart';

class ScreenHeader extends StatelessWidget {
  final String title;
  final bool showBack;
  final Widget? trailing;
  final VoidCallback? onBack;
  final VoidCallback? onLeading;

  const ScreenHeader({
    super.key,
    required this.title,
    this.showBack = false,
    this.trailing,
    this.onBack,
    this.onLeading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              onPressed: onBack ?? () => Navigator.pop(context),
              icon: Icon(
                Icons.arrow_back_ios_new,
                color: AppTheme.darkText,
                size: 18,
              ),
            )
          else
            onLeading != null
                ? IconButton(
                    onPressed: onLeading,
                    icon: Icon(
                      Icons.notifications_outlined,
                      color: AppTheme.darkText,
                    ),
                  )
                : const NotificationBellButton(),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppTheme.neon,
                letterSpacing: 0.4,
              ),
            ),
          ),
          trailing ??
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppTheme.neon.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.person_outline,
                    color: AppTheme.neon,
                    size: 18,
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
