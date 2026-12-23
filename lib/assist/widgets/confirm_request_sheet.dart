import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../color/color.dart';

class ConfirmRequestResult {
  const ConfirmRequestResult({required this.note});
  final String note;
}

Future<ConfirmRequestResult?> showConfirmRequestSheet({
  required BuildContext context,
  required String serviceTitle,
  required LatLng location,
}) {
  return showModalBottomSheet<ConfirmRequestResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _ConfirmRequestSheet(
      serviceTitle: serviceTitle,
      location: location,
    ),
  );
}

class _ConfirmRequestSheet extends StatefulWidget {
  const _ConfirmRequestSheet({
    required this.serviceTitle,
    required this.location,
  });

  final String serviceTitle;
  final LatLng location;

  @override
  State<_ConfirmRequestSheet> createState() => _ConfirmRequestSheetState();
}

class _ConfirmRequestSheetState extends State<_ConfirmRequestSheet> {
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Дуудлага баталгаажуулах',
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.screenBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderColor),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.handyman_rounded,
                          color: AppTheme.neon, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.serviceTitle,
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: AppTheme.darkText,
                              ),
                            ),
                            Text(
                              '${widget.location.latitude.toStringAsFixed(5)}, '
                              '${widget.location.longitude.toStringAsFixed(5)}',
                              style: GoogleFonts.nunito(
                                color: AppTheme.mutedText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _noteController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Нэмэлт мэдээлэл (замын нэр...)',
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
                    Navigator.of(context).pop(
                      ConfirmRequestResult(note: _noteController.text),
                    );
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.neon,
                    minimumSize: const Size.fromHeight(48),
                  ),
                  child: const Text('Дуудлага өгөх'),
                ),
                const SizedBox(height: 6),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Буцах'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
