import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import '../../data/team_attendance_models.dart';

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
    final name = member.displayName;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: AppTheme.lightTeal,
            child: Text(
              name.isNotEmpty ? name[0] : '?',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w800,
                color: AppTheme.neon,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
                if (member.positionName != null && member.positionName!.isNotEmpty)
                  Text(
                    member.positionName!,
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: AppTheme.mutedText,
                    ),
                  ),
              ],
            ),
          ),
          Switch(
            value: member.present,
            activeThumbColor: AppTheme.neon,
            onChanged: enabled ? onPresentChanged : null,
          ),
        ],
      ),
    );
  }
}
