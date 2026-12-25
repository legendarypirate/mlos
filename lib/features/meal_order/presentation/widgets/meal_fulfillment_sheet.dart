import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/main_button.dart';

import '../../data/meal_order_models.dart';

/// Driver meal-order fulfillment: Кэмп дээр or Хүргэлтээр (+ Хаана).
Future<MealFulfillmentChoice?> showMealFulfillmentSheet(BuildContext context) {
  return showModalBottomSheet<MealFulfillmentChoice>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const MealFulfillmentSheet(),
  );
}

class MealFulfillmentSheet extends StatefulWidget {
  const MealFulfillmentSheet({super.key});

  @override
  State<MealFulfillmentSheet> createState() => _MealFulfillmentSheetState();
}

class _MealFulfillmentSheetState extends State<MealFulfillmentSheet> {
  MealFulfillmentType? _type;
  final _location = TextEditingController();

  @override
  void dispose() {
    _location.dispose();
    super.dispose();
  }

  bool get _canSubmit {
    if (_type == null) return false;
    if (_type == MealFulfillmentType.delivery) {
      return _location.text.trim().isNotEmpty;
    }
    return true;
  }

  void _submit() {
    final type = _type;
    if (type == null || !_canSubmit) return;
    Navigator.of(context).pop(
      MealFulfillmentChoice(
        type: type,
        location: type == MealFulfillmentType.delivery
            ? _location.text.trim()
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final bottom = MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.viewPaddingOf(context).bottom;
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.controlBorder,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Хоол авах хэлбэр',
                style: GoogleFonts.onest(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Кэмп дээр эсвэл хүргэлтээр сонгоно уу',
                textAlign: TextAlign.center,
                style: GoogleFonts.onest(
                  fontSize: 14,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _optionCard(
                      type: MealFulfillmentType.camp,
                      icon: Icons.holiday_village_outlined,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _optionCard(
                      type: MealFulfillmentType.delivery,
                      icon: Icons.delivery_dining_outlined,
                    ),
                  ),
                ],
              ),
              if (_type == MealFulfillmentType.delivery) ...[
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: const FieldLabel('Хаана'),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _location,
                  autofocus: true,
                  textInputAction: TextInputAction.done,
                  onChanged: (_) => setState(() {}),
                  onSubmitted: (_) => _submit(),
                  style: appInputTextStyle,
                  decoration: appInputDecoration(
                    hint: 'Хүргэлтийн байршил',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              MainButton(
                label: 'Батлах',
                onPressed: _canSubmit ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _optionCard({
    required MealFulfillmentType type,
    required IconData icon,
  }) {
    final selected = _type == type;
    return Material(
      color: selected ? AppTheme.tint : AppTheme.card,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => setState(() => _type = type),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 96),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppTheme.accent : AppTheme.controlBorder,
              width: selected ? 2 : 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 30,
                color: selected ? AppTheme.accent : AppTheme.muted,
              ),
              const SizedBox(height: 8),
              Text(
                type.labelMn,
                textAlign: TextAlign.center,
                style: GoogleFonts.onest(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
