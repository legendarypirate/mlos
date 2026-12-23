import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../color/color.dart';

Future<Map<String, dynamic>?> showCallReviewSheet({
  required BuildContext context,
  required Map<String, dynamic> call,
}) {
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    isDismissible: false,
    enableDrag: false,
    builder: (context) => _CallReviewSheet(call: call),
  );
}

class _CallReviewSheet extends StatefulWidget {
  const _CallReviewSheet({required this.call});
  final Map<String, dynamic> call;

  @override
  State<_CallReviewSheet> createState() => _CallReviewSheetState();
}

class _CallReviewSheetState extends State<_CallReviewSheet> {
  int _rating = 5;
  final _review = TextEditingController();

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    final man = widget.call['assignedServiceMan'] as Map<String, dynamic>?;
    final service = widget.call['service'] as Map<String, dynamic>?;
    final name = man?['full_name']?.toString() ?? 'Ажилтан';
    final serviceName =
        service?['name_mn']?.toString() ?? service?['name']?.toString() ?? '';

    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Үнэлгээ өгөх',
                style: GoogleFonts.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$name · $serviceName',
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  color: AppTheme.mutedText,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final star = i + 1;
                  final selected = star <= _rating;
                  return IconButton(
                    onPressed: () => setState(() => _rating = star),
                    iconSize: 36,
                    icon: Icon(
                      selected
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: selected
                          ? const Color(0xFFFFB800)
                          : AppTheme.mutedText,
                    ),
                  );
                }),
              ),
              TextField(
                controller: _review,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  hintText: 'Сэтгэгдэл бичих (заавал биш)',
                  filled: true,
                  fillColor: AppTheme.screenBg,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context, {
                    'rating': _rating,
                    'review': _review.text.trim(),
                  });
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.neon,
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(
                  'Илгээх',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
