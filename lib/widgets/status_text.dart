import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

enum StatusTone { ok, defect, warning, danger, muted }

/// Tone of a request status string: approved / rejected / pending.
StatusTone requestStatusTone(String status) => switch (status) {
  'approved' || 'done' || 'completed' || 'delivered' => StatusTone.ok,
  'rejected' || 'cancelled' || 'canceled' => StatusTone.danger,
  'pending' || 'new' => StatusTone.warning,
  _ => StatusTone.muted,
};

/// A status always written out in words, coloured by its tone
/// (never colour only).
class StatusText extends StatelessWidget {
  const StatusText(this.text, {super.key, this.tone = StatusTone.muted});

  final String text;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final color = switch (tone) {
      StatusTone.ok => AppTheme.ok,
      StatusTone.defect => AppTheme.defect,
      StatusTone.warning => AppTheme.late,
      StatusTone.danger => AppTheme.danger,
      StatusTone.muted => AppTheme.muted,
    };
    return Text(
      text,
      style: GoogleFonts.onest(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w700,
        color: color,
      ),
    );
  }
}
