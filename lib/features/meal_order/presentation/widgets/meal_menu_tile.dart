import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import '../../data/meal_order_models.dart';

class MealMenuTile extends StatelessWidget {
  const MealMenuTile({
    super.key,
    required this.item,
    required this.onOrder,
    this.ordering = false,
    this.canOrder = true,
    this.orderWindowLabel,
  });

  final MenuItem item;
  final VoidCallback? onOrder;
  final bool ordering;
  final bool canOrder;
  final String? orderWindowLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.lightTeal,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.restaurant, color: AppTheme.neon),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.categoryName,
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.neon,
                  ),
                ),
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
                if (item.desc.isNotEmpty &&
                    item.desc != item.name &&
                    item.desc != item.categoryName) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.desc,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ],
                if (canOrder) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 40,
                    child: ElevatedButton(
                      style: AppTheme.primaryButtonStyle,
                      onPressed: ordering ? null : onOrder,
                      child: ordering
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'ЗАХИАЛАХ',
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                                color: AppTheme.onNeon,
                              ),
                            ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  Text(
                    (orderWindowLabel ?? '').isEmpty
                        ? 'Одоо захиалах боломжгүй'
                        : 'Захиалгын цонх: $orderWindowLabel',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
