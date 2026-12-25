import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

/// Sizes from design2/html: trailer 20, list 22, picked truck 26, report 34.
enum PlateSize { small, medium, large, xlarge }

/// License plate: white plate, 2px dark border, bold tabular figures. Looks
/// the same in light and dark mode. Shrinks to fit when space is short.
class LicensePlate extends StatelessWidget {
  const LicensePlate(this.text, {super.key, this.size = PlateSize.medium});

  final String text;
  final PlateSize size;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final (font, line, h, v, r) = switch (size) {
      PlateSize.small => (20.0, 24.0, 10.0, 4.0, 7.0),
      PlateSize.medium => (22.0, 26.0, 11.0, 4.0, 8.0),
      PlateSize.large => (26.0, 31.0, 13.0, 5.0, 9.0),
      PlateSize.xlarge => (34.0, 41.0, 17.0, 7.0, 12.0),
    };
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: h, vertical: v),
        decoration: BoxDecoration(
          color: AppTheme.plateBg,
          border: Border.all(color: AppTheme.plateInk, width: 2),
          borderRadius: BorderRadius.circular(r),
        ),
        child: Text(
          text,
          maxLines: 1,
          softWrap: false,
          style: GoogleFonts.onest(
            fontSize: font,
            height: line / font,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            color: AppTheme.plateInk,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
