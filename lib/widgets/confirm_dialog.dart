import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

/// The app's dialog: radius 20, card background, title 19, text 16, buttons
/// 48 high. [confirm] is the filled button (accent, or danger when [danger]);
/// [cancel] is outlined. Short labels sit side by side, long ones stack with
/// the filled button on top.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.icon,
    this.text,
    this.content,
    this.cancel,
    this.onCancel,
    required this.confirm,
    required this.onConfirm,
    this.danger = false,
  });

  final String title;
  final IconData? icon;
  final String? text;

  /// Used instead of [text] when the body is not plain text.
  final Widget? content;
  final String? cancel;
  final VoidCallback? onCancel;
  final String confirm;
  final VoidCallback onConfirm;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final t = text;
    final cancelLabel = cancel;
    final filledBg = danger ? AppTheme.danger : AppTheme.accent;
    final filledFg = danger
        ? (AppTheme.isDark ? AppTheme.onAccent : Colors.white)
        : AppTheme.onAccent;

    Widget button(String label, VoidCallback? onTap, {required bool filled}) {
      final style = GoogleFonts.onest(fontSize: 16, fontWeight: FontWeight.w700);
      final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
      final child = Text(label, textAlign: TextAlign.center, style: style);
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: filled
            ? FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  backgroundColor: filledBg,
                  foregroundColor: filledFg,
                  shape: shape,
                ),
                child: child,
              )
            : OutlinedButton(
                onPressed: onTap,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.text,
                  side: BorderSide(color: AppTheme.controlBorder, width: 1.5),
                  shape: shape,
                ),
                child: child,
              ),
      );
    }

    final confirmButton = button(confirm, onConfirm, filled: true);
    final cancelButton = cancelLabel == null
        ? null
        : button(cancelLabel, onCancel ?? () => Navigator.pop(context), filled: false);
    final sideBySide = cancelButton != null &&
        confirm.length <= 12 &&
        cancelLabel!.length <= 12;

    return AlertDialog(
      backgroundColor: AppTheme.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(icon, color: danger ? AppTheme.danger : AppTheme.accent, size: 26),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.onest(
                fontSize: 19,
                height: 25 / 19,
                fontWeight: FontWeight.w800,
                color: AppTheme.text,
              ),
            ),
          ),
        ],
      ),
      content: content ??
          (t == null
              ? null
              : Text(
                  t,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 23 / 16,
                    color: AppTheme.text,
                  ),
                )),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        if (cancelButton == null)
          SizedBox(width: double.infinity, child: confirmButton)
        else if (sideBySide)
          Row(
            children: [
              Expanded(child: cancelButton),
              const SizedBox(width: 12),
              Expanded(child: confirmButton),
            ],
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [confirmButton, const SizedBox(height: 8), cancelButton],
          ),
      ],
    );
  }
}

/// Asks before a danger action (delete, remove…). Radius 20, the confirm
/// button in [AppTheme.danger]. Returns true only when confirmed.
Future<bool> confirmDanger(
  BuildContext context, {
  required String title,
  String? text,
  required String confirm,
  String cancel = 'Болих',
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AppDialog(
      title: title,
      text: text,
      cancel: cancel,
      onCancel: () => Navigator.pop(ctx, false),
      confirm: confirm,
      onConfirm: () => Navigator.pop(ctx, true),
      danger: true,
    ),
  );
  return ok == true;
}
