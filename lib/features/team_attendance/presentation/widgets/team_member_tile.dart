import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import '../../data/team_attendance_models.dart';

/// One person: one tap on the row or the switch marks present / not.
class TeamMemberTile extends StatelessWidget {
  const TeamMemberTile({
    super.key,
    required this.member,
    required this.enabled,
    required this.onPresentChanged,
  });

  final TeamAttendanceMember member;
  final bool enabled;
  final ValueChanged<bool> onPresentChanged;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final name = member.displayName;
    final position = member.positionName;
    return MergeSemantics(
      child: InkWell(
        onTap: enabled ? () => onPresentChanged(!member.present) : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: AppTheme.line)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppTheme.tint,
                child: Text(
                  name.isNotEmpty ? name[0] : '?',
                  style: GoogleFonts.onest(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.accent,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        height: 22 / 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.text,
                      ),
                    ),
                    if (position != null && position.isNotEmpty)
                      Text(
                        position,
                        style: GoogleFonts.onest(
                          fontSize: 14,
                          height: 19 / 14,
                          color: AppTheme.muted,
                        ),
                      ),
                  ],
                ),
              ),
              Switch(
                value: member.present,
                activeThumbColor: AppTheme.onAccent,
                activeTrackColor: AppTheme.accentFill,
                onChanged: enabled ? onPresentChanged : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
