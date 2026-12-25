import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/main_button.dart';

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

  // A good score is neutral ok (red never means good), then late, danger.
  Color get _scoreColor {
    if (_score >= 80) return AppTheme.ok;
    if (_score >= 60) return AppTheme.late;
    return AppTheme.danger;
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
        showAppSnack(context, result.message ?? 'Энэ ажилтанд өнөөдөр аль хэдийн үнэлгээ өгсөн');
        Navigator.pop(context, true);
        return;
      }
      showAppSnack(context, result.message ?? 'Илгээхэд алдаа гарлаа', error: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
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
                        color: AppTheme.controlBorder,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Text(
                    widget.peerName,
                    style: GoogleFonts.onest(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.peerPosition,
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    peerReviewTodayLabel(),
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.muted,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const FieldLabel('Үнэлгээ'),
                      const Spacer(),
                      Text(
                        '${_score.round()}%',
                        style: GoogleFonts.onest(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: _scoreColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: _scoreColor,
                      thumbColor: _scoreColor,
                      inactiveTrackColor: AppTheme.line,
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
                        style: GoogleFonts.onest(
                          fontSize: 13,
                          color: AppTheme.muted,
                        ),
                      ),
                      Text(
                        '100%',
                        style: GoogleFonts.onest(
                          fontSize: 13,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [50, 70, 80, 90, 100].map((n) {
                      final selected = _score.round() == n;
                      return ChoiceChip(
                        label: Text('$n%'),
                        selected: selected,
                        showCheckmark: false,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        onSelected: _submitting
                            ? null
                            : (_) => setState(() => _score = n.toDouble()),
                        backgroundColor: AppTheme.card,
                        selectedColor: AppTheme.tint,
                        side: BorderSide(
                          color: selected ? AppTheme.accent : AppTheme.controlBorder,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        labelStyle: GoogleFonts.onest(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: selected ? AppTheme.accent : AppTheme.text,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  const FieldLabel('Сэтгэгдэл'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _commentCtrl,
                    maxLines: 4,
                    maxLength: 2000,
                    enabled: !_submitting,
                    style: appInputTextStyle,
                    decoration: appInputDecoration(hint: 'Тайлбар бичнэ үү…'),
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) {
                        return 'Сэтгэгдэл шаардлагатай';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  MainButton(
                    label: 'Илгээх',
                    loading: _submitting,
                    onPressed: _submitting ? null : _submit,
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
