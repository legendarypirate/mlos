import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/status_text.dart';

import '../../data/peer_review_models.dart';

class PeerTile extends StatelessWidget {
  const PeerTile({
    super.key,
    required this.peer,
    required this.reviewed,
    this.onTap,
  });

  final PeerEmployee peer;
  final bool reviewed;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final name = peer.displayName;
    return InkWell(
      onTap: reviewed ? null : onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(vertical: 10),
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
                  if ((peer.position ?? '').isNotEmpty)
                    Text(
                      peer.position!,
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        height: 19 / 14,
                        color: AppTheme.muted,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (reviewed)
              const StatusText('Өгсөн', tone: StatusTone.ok)
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Үнэлэх',
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.accent,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: AppTheme.accent),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
