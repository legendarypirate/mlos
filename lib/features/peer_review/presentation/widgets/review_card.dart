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
    final canReply =
        showReplyButton && item.canReply && item.reply == null && onReply != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  counterpartName,
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
              ),
              Text(
                '${item.score}%',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w900,
                  color: AppTheme.neon,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            item.reviewDate,
            style: GoogleFonts.nunito(
              fontSize: 12,
              color: AppTheme.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            item.comment,
            style: GoogleFonts.nunito(color: AppTheme.darkText),
          ),
          if (item.reply != null) ...[
            const SizedBox(height: 10),
            if (showReplyButton)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.lightTeal,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Хариу: ${item.reply}',
                  style: GoogleFonts.nunito(
                    fontSize: 13,
                    color: AppTheme.darkText,
                  ),
                ),
              )
            else
              Text(
                'Хариу: ${item.reply}',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: AppTheme.mutedText,
                ),
              ),
          ] else if (canReply) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: onReply,
                child: Text(
                  'Хариу бичих',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
