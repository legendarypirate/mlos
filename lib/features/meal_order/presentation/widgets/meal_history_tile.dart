import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/status_text.dart';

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

  // Status in words, toned in the UI (the model's colours stay as they are).
  StatusTone _tone(String status) => switch (status) {
    'READY' => StatusTone.ok,
    'CANCELLED' => StatusTone.danger,
    'AWAITING_PAYMENT' || 'PENDING' || 'PREPARING' => StatusTone.warning,
    _ => StatusTone.muted,
  };

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final thumb = order.lines.isNotEmpty ? order.lines.first.imageUrl : '';
    final placeholder = ColoredBox(
      color: AppTheme.tint,
      child: Icon(Icons.restaurant, color: AppTheme.accent),
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 56,
              height: 56,
              child: thumb.isEmpty
                  ? placeholder
                  : Image.network(
                      thumb,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => placeholder,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        order.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.onest(
                          fontSize: 16,
                          height: 22 / 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusText(order.statusLabel(), tone: _tone(order.status)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  _historySubtitle(order, money),
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    height: 19 / 14,
                    color: AppTheme.muted,
                  ),
                ),
                if (order.fulfillmentLabel.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    order.fulfillmentLabel,
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.text,
                    ),
                  ),
                ],
                if (order.note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    order.note,
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      color: AppTheme.muted,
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
