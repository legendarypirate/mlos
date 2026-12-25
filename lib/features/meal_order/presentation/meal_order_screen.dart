import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';
import 'package:skyradio/widgets/segmented_tabs.dart';

import 'package:skyradio/utils/api_error_message.dart';

import '../data/kitchen_api_client.dart';
import '../data/meal_order_models.dart';
import '../data/meal_order_repository.dart';
import 'widgets/meal_fulfillment_sheet.dart';
import 'widgets/meal_history_tile.dart';
import 'widgets/meal_menu_tile.dart';
import 'widgets/meal_plate_sheet.dart';

/// Employee meal order — kitchen employee-meal-days + meal order request.
///
/// Employee identity is the logged-in MLOS HR code (no badge prompt).
class MealOrderScreen extends StatefulWidget {
  const MealOrderScreen({
    super.key,
    this.repository,
  });

  final MealOrderRepository? repository;

  @override
  State<MealOrderScreen> createState() => _MealOrderScreenState();
}

class _MealOrderScreenState extends State<MealOrderScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late final MealOrderRepository _repo;

  List<MealOrder> _history = [];
  List<MenuItem> _allMenu = [];
  Map<KitchenMealType, KitchenMealSchedule> _schedules = {};
  KitchenMealType _mealType = KitchenMealType.lunch;
  Timer? _windowTicker;

  String? _employeeCode;
  String? _employeeName;
  bool _requiresVehiclePlate = false;
  String? _claimedPlate;
  bool _loading = true;
  String? _orderingMenuId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? MealOrderRepository();
    _tabs = TabController(length: 2, vsync: this);
    _windowTicker = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted) setState(() {});
    });
    _bootstrap();
  }

  @override
  void dispose() {
    _windowTicker?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  List<MenuItem> get _menu => _allMenu
      .where((m) => m.mealType == _mealType)
      .toList();

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final identity = await _repo.resolveEmployee();
      if (!mounted) return;
      _employeeCode = identity?.code;
      _employeeName = identity?.name;
      _requiresVehiclePlate = identity?.requiresVehiclePlate ?? false;
      _claimedPlate = identity?.claimedPlateNumber;
      await Future.wait([_loadMenu(), _loadSchedules(), _loadHistory()]);
    } on KitchenApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Хоолны мэдээлэл ачааллахад алдаа гарлаа');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMenu() async {
    try {
      final bundle = await _repo.loadPublishedMenu(mealType: _mealType);
      if (!mounted) return;
      setState(() {
        _allMenu = bundle.items;
        if (!_allMenu.any((m) => m.mealType == _mealType) &&
            _allMenu.isNotEmpty) {
          _mealType = _allMenu.first.mealType ?? KitchenMealType.lunch;
        }
        _error = null;
      });
    } on KitchenApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _allMenu = [];
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _allMenu = [];
        _error = 'Хоолны мэдээлэл ачааллахад алдаа гарлаа';
      });
    }
  }

  Future<void> _loadSchedules() async {
    try {
      final list = await _repo.loadSchedules();
      if (!mounted) return;
      setState(() {
        _schedules = {
          for (final s in list) s.mealType: s,
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _schedules = {});
    }
  }

  KitchenMealSchedule? _scheduleFor(KitchenMealType? type) {
    if (type == null) return null;
    return _schedules[type];
  }

  bool _canOrder(MenuItem item) {
    if (item.hasOrderWindow) return item.isOrderOpen();
    final schedule = _scheduleFor(item.mealType ?? _mealType);
    if (schedule != null && schedule.hasOrderWindow) {
      return schedule.isOrderOpen();
    }
    return item.orderingAllowed;
  }

  Future<void> _loadHistory() async {
    final code = _employeeCode;
    if (code == null || code.isEmpty) return;
    try {
      final list = await _repo.loadHistory(code);
      if (!mounted) return;
      setState(() => _history = list);
    } catch (e) {
      if (!mounted) return;
      _snack(e.toString());
    }
  }

  void _changeMealType(KitchenMealType type) {
    if (type == _mealType) return;
    setState(() => _mealType = type);
    unawaited(_loadMenu());
  }

  Future<void> _orderItem(MenuItem item) async {
    final code = _employeeCode;
    if (code == null || code.isEmpty) {
      _snack('MLOS дээр ажилтны код бүртгэгдээгүй байна');
      return;
    }
    if (item.id.isEmpty) {
      _snack('Цэс бэлэн биш');
      return;
    }
    if (!_canOrder(item)) {
      final window = item.orderWindowLabel.isNotEmpty
          ? item.orderWindowLabel
          : _scheduleFor(item.mealType ?? _mealType)?.orderWindowLabel;
      _snack(
        (window == null || window.isEmpty)
            ? 'Одоо захиалах боломжгүй'
            : 'Захиалгын цонх: $window',
      );
      return;
    }

    String? plate;
    MealFulfillmentChoice? fulfillment;
    if (_requiresVehiclePlate) {
      plate = await showMealPlateSheet(
        context,
        initialPlate: _claimedPlate,
      );
      if (!mounted) return;
      if (plate == null || plate.isEmpty) return;

      fulfillment = await showMealFulfillmentSheet(context);
      if (!mounted) return;
      if (fulfillment == null) return;
    }

    setState(() => _orderingMenuId = item.id);
    try {
      if (_requiresVehiclePlate) {
        plate = await _repo.claimVehiclePlate(plate!);
        if (!mounted) return;
        _claimedPlate = plate;
      }

      final order = await _repo.createOrder(
        employeeCode: code,
        dailyMenuId: item.dailyMenuId,
        mealDate: item.mealDate,
        plateNumber: plate,
        fulfillmentType: fulfillment?.type,
        deliveryLocation: fulfillment?.location,
      );
      if (!mounted) return;
      setState(() {
        _history = [order, ..._history];
      });
      _snack('Захиалга илгээгдлээ · ${order.title}');
      _tabs.animateTo(1);
      unawaited(_loadHistory());
    } on KitchenApiException catch (e) {
      debugPrint('[meal_order] create failed status=${e.statusCode} body=${e.body}');
      if (mounted) _snack(e.message);
    } on ApiException catch (e) {
      debugPrint('[meal_order] vehicle claim failed status=${e.status} ${e.message}');
      if (mounted) _snack(e.message);
    } catch (e, st) {
      debugPrint('[meal_order] create failed $e\n$st');
      if (mounted) _snack('Захиалга илгээхэд алдаа гарлаа');
    } finally {
      if (mounted) setState(() => _orderingMenuId = null);
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    showAppSnack(context, msg);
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
            const ScreenHeader(
              title: 'Хоол захиалга',
              showBack: true,
            ),
            if (_employeeName != null || _employeeCode != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Text(
                  _employeeName == null
                      ? 'Код: $_employeeCode'
                      : _employeeCode == null
                          ? _employeeName!
                          : '$_employeeName · $_employeeCode',
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    color: AppTheme.muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            // 2 tabs: segmented control on the same TabController.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: AnimatedBuilder(
                animation: _tabs,
                builder: (context, _) => SegmentedTabs<int>(
                  segments: const [(0, 'Захиалах'), (1, 'Түүх')],
                  selected: _tabs.index,
                  onChanged: (i) => _tabs.animateTo(i),
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? Center(child: CircularProgressIndicator(color: AppTheme.accent))
                  : TabBarView(
                      controller: _tabs,
                      children: [_orderTab(), _historyTab()],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _orderTab() {
    return RefreshIndicator(
      color: AppTheme.accent,
      onRefresh: () async {
        setState(() => _loading = true);
        await Future.wait([_loadMenu(), _loadSchedules()]);
        if (mounted) setState(() => _loading = false);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('Өнөөдрийн цэс'),
                  const SizedBox(height: 10),
                  SegmentedTabs<KitchenMealType>(
                    segments: [
                      for (final t in KitchenMealType.values) (t, t.labelMn),
                    ],
                    selected: _mealType,
                    onChanged: _changeMealType,
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.danger,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_menu.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyState(
                  icon: Icons.restaurant_outlined,
                  title:
                      'Өнөөдөр ${_mealType.labelMn.toLowerCase()} нийтлэгдээгүй байна',
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final item = _menu[i];
                    final schedule = _scheduleFor(item.mealType ?? _mealType);
                    final canOrder = _canOrder(item);
                    final windowLabel = item.orderWindowLabel.isNotEmpty
                        ? item.orderWindowLabel
                        : schedule?.orderWindowLabel;
                    return MealMenuTile(
                      item: item,
                      ordering: _orderingMenuId == item.id,
                      canOrder: canOrder,
                      orderWindowLabel: windowLabel,
                      onOrder: canOrder ? () => _orderItem(item) : null,
                    );
                  },
                  childCount: _menu.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _historyTab() {
    return RefreshIndicator(
      color: AppTheme.accent,
      onRefresh: _loadHistory,
      child: _history.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
              children: const [
                EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Захиалгын түүх хоосон',
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              itemCount: _history.length,
              itemBuilder: (context, i) {
                return MealHistoryTile(order: _history[i], money: NumberFormat('#,###'));
              },
            ),
    );
  }
}
