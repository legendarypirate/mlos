import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import '../../data/peer_review_models.dart';

class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.item,
    required this.counterpartName,
    this.showReplyButton = false,
    this.onReply,
  });

  final PeerReviewItem item;
  final String counterpartName;
  final bool showReplyButton;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final canReply =
        showReplyButton && item.canReply && item.reply == null && onReply != null;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  counterpartName,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${item.score}%',
                style: GoogleFonts.onest(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                  fontSize: 18,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            item.reviewDate,
            style: GoogleFonts.onest(
              fontSize: 14,
              color: AppTheme.muted,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.comment,
            style: GoogleFonts.onest(
              fontSize: 16,
              height: 23 / 16,
              color: AppTheme.text,
            ),
          ),
          if (item.reply != null) ...[
            const SizedBox(height: 10),
            if (showReplyButton)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.segmentBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Хариу: ${item.reply}',
                  style: GoogleFonts.onest(
                    fontSize: 15,
                    height: 21 / 15,
                    color: AppTheme.text,
                  ),
                ),
              )
            else
              Text(
                'Хариу: ${item.reply}',
                style: GoogleFonts.onest(
                  fontSize: 15,
                  height: 21 / 15,
                  color: AppTheme.muted,
                ),
              ),
          ] else if (canReply) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onReply,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.accent,
                  minimumSize: const Size(0, 44),
                ),
                icon: const Icon(Icons.reply_rounded, size: 20),
                label: Text(
                  'Хариу бичих',
                  style: GoogleFonts.onest(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
