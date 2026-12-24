import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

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
    builder: (ctx) => AlertDialog(
      backgroundColor: AppTheme.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        title,
        style: GoogleFonts.onest(
          fontSize: 19,
          fontWeight: FontWeight.w800,
          color: AppTheme.text,
        ),
      ),
      content: text == null
          ? null
          : Text(
              text,
              style: GoogleFonts.onest(
                fontSize: 16,
                height: 23 / 16,
                color: AppTheme.text,
              ),
            ),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.text,
                    side: BorderSide(color: AppTheme.controlBorder, width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    cancel,
                    style: GoogleFonts.onest(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.danger,
                    foregroundColor: AppTheme.isDark ? AppTheme.onAccent : Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    confirm,
                    style: GoogleFonts.onest(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  return ok == true;
}
