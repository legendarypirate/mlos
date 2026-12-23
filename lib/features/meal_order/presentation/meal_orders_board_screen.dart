import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/screen_header.dart';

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
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Хоолны захиалга', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: InkWell(
                onTap: _pickDay,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: AppTheme.cardDecoration(),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        color: AppTheme.neon,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              DateFormat('yyyy-MM-dd').format(_day),
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.darkText,
                              ),
                            ),
                            Text(
                              _loading
                                  ? 'Ачааллаж байна…'
                                  : '${_items.length} захиалга',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                color: AppTheme.mutedText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, color: AppTheme.mutedText),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.neon,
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
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.neon),
      );
    }
    if (_error != null && _items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Icon(Icons.error_outline, color: AppTheme.mutedText, size: 36),
          const SizedBox(height: 12),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(color: AppTheme.mutedText),
          ),
        ],
      );
    }
    if (_items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          Icon(Icons.restaurant_outlined, color: AppTheme.mutedText, size: 36),
          const SizedBox(height: 12),
          Text(
            'Захиалга олдсонгүй.',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(color: AppTheme.mutedText),
          ),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, i) => _BoardTile(order: _items[i]),
    );
  }
}

class _BoardTile extends StatelessWidget {
  const _BoardTile({required this.order});

  final KitchenMealBoardOrder order;

  @override
  Widget build(BuildContext context) {
    final statusColor = order.statusColor();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.employeeName.isEmpty ? '—' : order.employeeName,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
          const SizedBox(height: 6),
          Text(
            [
              order.serviceDate,
              if (order.mealTypeName.isNotEmpty) order.mealTypeName,
              if (order.employeeCode.isNotEmpty) order.employeeCode,
            ].join(' · '),
            style: GoogleFonts.nunito(fontSize: 12, color: AppTheme.mutedText),
          ),
          const SizedBox(height: 4),
          Text(
            [
              if ((order.plateNumber ?? '').isNotEmpty) order.plateNumber!,
              order.fulfillmentLabel,
            ].join(' · '),
            style: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkText,
            ),
          ),
        ],
      ),
    );
  }
}
