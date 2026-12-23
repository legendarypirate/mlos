import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';

import '../../data/meal_order_models.dart';

class MealHistoryTile extends StatelessWidget {
  const MealHistoryTile({
    super.key,
    required this.order,
    required this.money,
  });

  final MealOrder order;
  final NumberFormat money;

  String _historySubtitle(MealOrder order, NumberFormat money) {
    final when = order.mealDate.isNotEmpty
        ? order.mealDate
        : DateFormat('yyyy-MM-dd').format(order.createdAt);
    final slot = order.mealTypeLabel;
    final slotPart = slot.isEmpty ? '' : ' · $slot';
    final qtyPart = '${order.itemCount} ш';
    if (order.total > 0) {
      return '$when$slotPart · $qtyPart · ${money.format(order.total)} ₮';
    }
    return '$when$slotPart · $qtyPart';
  }

  @override
  Widget build(BuildContext context) {
    final thumb = order.lines.isNotEmpty ? order.lines.first.imageUrl : '';
    final statusColor = order.statusColor();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: thumb.isEmpty
                      ? ColoredBox(
                          color: AppTheme.lightTeal,
                          child: Icon(Icons.restaurant, color: AppTheme.neon),
                        )
                      : Image.network(
                          thumb,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => ColoredBox(
                            color: AppTheme.lightTeal,
                            child: Icon(
                              Icons.restaurant,
                              color: AppTheme.neon,
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkText,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            order.statusLabel(),
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _historySubtitle(order, money),
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppTheme.mutedText,
                      ),
                    ),
                    if (order.fulfillmentLabel.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        order.fulfillmentLabel,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkText,
                        ),
                      ),
                    ],
                    if (order.note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        order.note,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
