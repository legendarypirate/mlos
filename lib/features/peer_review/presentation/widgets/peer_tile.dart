import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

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
    final name = peer.displayName;
    return InkWell(
      onTap: reviewed ? null : onTap,
      borderRadius: BorderRadius.circular(14),
      child: Opacity(
        opacity: reviewed ? 0.72 : 1,
        child: Container(
          padding: const EdgeInsets.all(14),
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
                    Text(
                      peer.position ?? '',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: reviewed
                      ? AppTheme.lightTeal
                      : AppTheme.neon.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  reviewed ? 'Өгсөн' : 'Үнэлэх',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: reviewed ? AppTheme.neon : AppTheme.neonDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
