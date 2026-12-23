import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import '../../data/peer_review_models.dart';
import '../../data/peer_review_repository.dart';
import 'peer_review_format.dart';

class GivePeerReviewSheet extends StatefulWidget {
  const GivePeerReviewSheet({
    super.key,
    required this.peerName,
    required this.peerPosition,
    required this.peerId,
    this.repository = const PeerReviewRepository(),
  });

  final String peerName;
  final String peerPosition;
  final String peerId;
  final PeerReviewRepository repository;

  @override
  State<GivePeerReviewSheet> createState() => _GivePeerReviewSheetState();
}

class _GivePeerReviewSheetState extends State<GivePeerReviewSheet> {
  final _formKey = GlobalKey<FormState>();
  final _commentCtrl = TextEditingController();
  double _score = 80;
  bool _submitting = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Color get _scoreColor {
    if (_score >= 80) return AppTheme.neon;
    if (_score >= 60) return Colors.orange;
    return Colors.redAccent;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final result = await widget.repository.createReview(
        revieweeEmployeeId: widget.peerId,
        score: _score.round(),
        comment: _commentCtrl.text.trim(),
      );
      if (!mounted) return;
      if (result.status == PeerReviewSubmitStatus.success) {
        Navigator.pop(context, true);
        return;
      }
      if (result.status == PeerReviewSubmitStatus.conflict) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message ?? 'Энэ ажилтанд өнөөдөр аль хэдийн үнэлгээ өгсөн'),
            backgroundColor: Colors.orange,
          ),
        );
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
                    widget.peerName,
                    style: GoogleFonts.nunito(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.peerPosition,
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      color: AppTheme.mutedText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    peerReviewTodayLabel(),
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.neon,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Text(
                        'Үнэлгээ',
                        style: GoogleFonts.nunito(
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkText,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${_score.round()}%',
                        style: GoogleFonts.nunito(
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          color: _scoreColor,
                        ),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: _scoreColor,
                      thumbColor: _scoreColor,
                      inactiveTrackColor: _scoreColor.withValues(alpha: 0.2),
                      overlayColor: _scoreColor.withValues(alpha: 0.12),
                      trackHeight: 6,
                    ),
                    child: Slider(
                      value: _score,
                      min: 0,
                      max: 100,
                      divisions: 100,
                      label: '${_score.round()}%',
                      onChanged:
                          _submitting ? null : (v) => setState(() => _score = v),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '0%',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AppTheme.mutedText,
                        ),
                      ),
                      Text(
                        '100%',
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [50, 70, 80, 90, 100].map((n) {
                      final selected = _score.round() == n;
                      return ChoiceChip(
                        label: Text('$n%'),
                        selected: selected,
                        onSelected: _submitting
                            ? null
                            : (_) => setState(() => _score = n.toDouble()),
                        selectedColor: AppTheme.neon.withValues(alpha: 0.2),
                        labelStyle: GoogleFonts.nunito(
                          fontWeight: FontWeight.w700,
                          color: selected ? AppTheme.neon : AppTheme.darkText,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Сэтгэгдэл',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.darkText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _commentCtrl,
                    maxLines: 4,
                    maxLength: 2000,
                    enabled: !_submitting,
                    decoration: InputDecoration(
                      hintText: 'Тайлбар бичнэ үү…',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Сэтгэгдэл шаардлагатай';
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
                              'Илгээх',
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
