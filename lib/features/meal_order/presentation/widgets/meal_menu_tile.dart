import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/status_text.dart';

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
    AppTheme.watch(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppTheme.tint,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.restaurant, color: AppTheme.accent),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.categoryName,
                  style: GoogleFonts.onest(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.muted,
                  ),
                ),
                Text(
                  item.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.onest(
                    fontSize: 17,
                    height: 23 / 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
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
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      height: 19 / 14,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
                if (canOrder) ...[
                  const SizedBox(height: 12),
                  // One per dish; the page has no other filled button.
                  MainButton(
                    label: 'Захиалах',
                    loading: ordering,
                    onPressed: ordering ? null : onOrder,
                  ),
                ] else ...[
                  const SizedBox(height: 8),
                  StatusText(
                    (orderWindowLabel ?? '').isEmpty
                        ? 'Одоо захиалах боломжгүй'
                        : 'Захиалгын цонх: $orderWindowLabel',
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
