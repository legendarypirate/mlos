import 'dart:async';

import 'package:flutter/material.dart';

import '../color/color.dart';

enum TopAlertType { success, error, warning, info }

OverlayEntry? _activeAlert;
Timer? _dismissTimer;

/// Floating alert rendered independently from Scaffold layout.
///
/// [headerHeight] keeps the alert below the fixed application header.
void showTopAlert(
  BuildContext context,
  String message, {
  TopAlertType type = TopAlertType.info,
  Duration duration = const Duration(seconds: 3),
  double headerHeight = 60,
}) {
  if (!context.mounted) return;

  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;

  final color = switch (type) {
    TopAlertType.success => AppTheme.snackSuccess,
    TopAlertType.error => AppTheme.dangerSnack,
    TopAlertType.warning => AppTheme.warningSnack,
    TopAlertType.info => AppTheme.snackSuccess,
  };

  final icon = switch (type) {
    TopAlertType.success => Icons.check_circle_outline,
    TopAlertType.error => Icons.error_outline,
    TopAlertType.warning => Icons.warning_amber_rounded,
    TopAlertType.info => Icons.info_outline,
  };

  final media = MediaQuery.of(context);
  final top = media.padding.top + headerHeight + 10;

  _dismissTimer?.cancel();
  _activeAlert?.remove();
  _activeAlert = null;

  late final OverlayEntry entry;
  void dismiss() {
    if (_activeAlert != entry) return;
    _dismissTimer?.cancel();
    _dismissTimer = null;
    entry.remove();
    _activeAlert = null;
  }

  entry = OverlayEntry(
    builder: (_) => Positioned(
      top: top,
      left: 16,
      right: 16,
      child: _TopAlertCard(
        message: message,
        color: color,
        icon: icon,
        onDismiss: dismiss,
      ),
    ),
  );
  _activeAlert = entry;
  overlay.insert(entry);
  _dismissTimer = Timer(duration, dismiss);
}

class _TopAlertCard extends StatelessWidget {
  const _TopAlertCard({
    required this.message,
    required this.color,
    required this.icon,
    required this.onDismiss,
  });

  final String message;
  final Color color;
  final IconData icon;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Transform.translate(
        offset: Offset(0, -12 * (1 - value)),
        child: Opacity(opacity: value, child: child),
      ),
      child: Dismissible(
        key: ValueKey(message),
        direction: DismissDirection.up,
        onDismissed: (_) => onDismiss(),
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(16),
              // Flat: a thin light edge keeps it apart from dark pages.
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
                // 44px tap area for closing.
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onDismiss,
                  child: const SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.close, color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
