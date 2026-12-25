import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';
import 'package:skyradio/widgets/status_text.dart';

import '../data/kitchen_api_client.dart';
import '../data/meal_order_models.dart';
import '../data/meal_order_repository.dart';

/// Kitchen board — rest_sk Хоолны захиалга list, filtered by date.
class MealOrdersBoardScreen extends StatefulWidget {
  const MealOrdersBoardScreen({super.key, this.repository});

  final MealOrderRepository? repository;

  @override
  State<MealOrdersBoardScreen> createState() => _MealOrdersBoardScreenState();
}

class _MealOrdersBoardScreenState extends State<MealOrdersBoardScreen> {
  late final MealOrderRepository _repo;
  DateTime _day = DateTime.now();
  List<KitchenMealBoardOrder> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? MealOrderRepository();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _repo.loadBoardOrders(day: _day);
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on KitchenApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Захиалга ачааллахад алдаа гарлаа';
        _loading = false;
      });
    }
  }

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 14)),
      helpText: 'Огноо',
      cancelText: 'Болих',
      confirmText: 'Сонгох',
    );
    if (picked == null || !mounted) return;
    setState(() => _day = picked);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const ScreenHeader(title: 'Хоолны захиалга', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: PickerField(
                      value: DateFormat('yyyy-MM-dd').format(_day),
                      hint: '',
                      icon: Icons.calendar_today_outlined,
                      onTap: _pickDay,
                    ),
                  ),
                  const SizedBox(width: 16),
                  // The count, big enough to read from across the kitchen.
                  Text(
                    _loading ? 'Ачааллаж байна…' : '${_items.length} захиалга',
                    style: GoogleFonts.onest(
                      fontSize: _loading ? 16 : 24,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.accent,
                onRefresh: _load,
                child: _buildBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading && _items.isEmpty) {
      return Center(
        child: CircularProgressIndicator(color: AppTheme.accent),
      );
    }
    if (_error != null && _items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
        children: [ErrorRetry(message: _error!, onRetry: _load)],
      );
    }
    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
        children: const [
          EmptyState(
            icon: Icons.restaurant_outlined,
            title: 'Захиалга олдсонгүй.',
          ),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: _items.length,
      itemBuilder: (_, i) => _BoardTile(order: _items[i]),
    );
  }
}

class _BoardTile extends StatelessWidget {
  const _BoardTile({required this.order});

  final KitchenMealBoardOrder order;

  // Status in words, toned in the UI (the model's colours stay as they are).
  StatusTone get _tone => switch (order.status.toUpperCase()) {
    'CANCELLED' => StatusTone.danger,
    'CONSUMED' => StatusTone.muted,
    'ORDERED' => StatusTone.ok,
    _ => StatusTone.muted,
  };

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final details = [
      order.serviceDate,
      if (order.mealTypeName.isNotEmpty) order.mealTypeName,
      if (order.employeeCode.isNotEmpty) order.employeeCode,
    ].join(' · ');
    final delivery = [
      if ((order.plateNumber ?? '').isNotEmpty) order.plateNumber!,
      order.fulfillmentLabel,
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line, width: 1.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  order.employeeName.isEmpty ? '—' : order.employeeName,
                  style: GoogleFonts.onest(
                    fontSize: 22,
                    height: 28 / 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: _BigStatus(order.statusLabel(), tone: _tone),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            details,
            style: GoogleFonts.onest(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.text,
            ),
          ),
          if (delivery.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              delivery,
              style: GoogleFonts.onest(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.text,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A larger status word for the kitchen board (read from a distance).
class _BigStatus extends StatelessWidget {
  const _BigStatus(this.text, {required this.tone});

  final String text;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final color = switch (tone) {
      StatusTone.ok => AppTheme.ok,
      StatusTone.defect => AppTheme.defect,
      StatusTone.warning => AppTheme.late,
      StatusTone.danger => AppTheme.danger,
      StatusTone.muted => AppTheme.muted,
    };
    return Text(
      text,
      style: GoogleFonts.onest(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    );
  }
}
