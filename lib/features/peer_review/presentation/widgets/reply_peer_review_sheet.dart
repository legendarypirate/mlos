import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import '../../data/peer_review_models.dart';
import '../../data/peer_review_repository.dart';

class ReplyPeerReviewSheet extends StatefulWidget {
  const ReplyPeerReviewSheet({
    super.key,
    required this.reviewId,
    required this.reviewerName,
    required this.score,
    required this.reviewDate,
    required this.comment,
    this.repository = const PeerReviewRepository(),
  });

  final String reviewId;
  final String reviewerName;
  final int score;
  final String reviewDate;
  final String comment;
  final PeerReviewRepository repository;

  @override
  State<ReplyPeerReviewSheet> createState() => _ReplyPeerReviewSheetState();
}

class _ReplyPeerReviewSheetState extends State<ReplyPeerReviewSheet> {
  final _formKey = GlobalKey<FormState>();
  final _replyCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final result = await widget.repository.reply(
        reviewId: widget.reviewId,
        reply: _replyCtrl.text.trim(),
      );
      if (!mounted) return;
      if (result.status == PeerReviewSubmitStatus.success) {
        Navigator.pop(context, true);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message ?? 'Илгээхэд алдаа гарлаа'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    final maxH = MediaQuery.of(context).size.height * 0.88;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppTheme.mutedText.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Text(
                    'Хариу бичих',
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${widget.reviewerName} · ${widget.score}% · ${widget.reviewDate}',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: AppTheme.mutedText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.comment,
                    style: GoogleFonts.nunito(color: AppTheme.darkText),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _replyCtrl,
                    maxLines: 4,
                    maxLength: 2000,
                    enabled: !_submitting,
                    decoration: InputDecoration(
                      hintText: 'Таны хариу (нэг удаа)…',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Хариу шаардлагатай';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: _submitting ? null : _submit,
                      child: _submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              'Хариу илгээх',
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
