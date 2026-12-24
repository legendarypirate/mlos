import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/screen_header.dart';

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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: GoogleFonts.onest(
            fontWeight: FontWeight.w700,
            color: Colors.white, // on hero (neonDark) fill
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.neonDark,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(
              title: 'ХООЛ ЗАХИАЛГА',
              showBack: true,
            ),
            if (_employeeName != null || _employeeCode != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _employeeName == null
                        ? 'Код: $_employeeCode'
                        : _employeeCode == null
                            ? _employeeName!
                            : '$_employeeName · $_employeeCode',
                    style: GoogleFonts.onest(
                      fontSize: 12,
                      color: AppTheme.mutedText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            Container(
              color: AppTheme.cardBg,
              child: TabBar(
                controller: _tabs,
                labelColor: AppTheme.neon,
                unselectedLabelColor: AppTheme.mutedText,
                indicatorColor: AppTheme.neon,
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorWeight: 3,
                dividerColor: AppTheme.borderColor,
                labelStyle: GoogleFonts.onest(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
                tabs: const [
                  Tab(text: 'Захиалах'),
                  Tab(text: 'Түүх'),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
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
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Өнөөдрийн цэс',
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: KitchenMealType.values.map((t) {
                        final selected = _mealType == t;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(t.labelMn),
                            selected: selected,
                            onSelected: (_) => _changeMealType(t),
                            selectedColor: AppTheme.neon.withValues(alpha: 0.2),
                            labelStyle: GoogleFonts.onest(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                              color: selected ? AppTheme.neon : AppTheme.mutedText,
                            ),
                            side: BorderSide(
                              color: selected
                                  ? AppTheme.neon
                                  : AppTheme.borderColor,
                            ),
                            backgroundColor: AppTheme.cardBg,
                            showCheckmark: false,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: GoogleFonts.onest(
                        fontSize: 12,
                        color: Colors.redAccent,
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
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'Өнөөдөр ${_mealType.labelMn.toLowerCase()} нийтлэгдээгүй байна',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.onest(color: AppTheme.mutedText),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, i) {
                    final item = _menu[i];
                    final schedule = _scheduleFor(item.mealType ?? _mealType);
                    final canOrder = _canOrder(item);
                    final windowLabel = item.orderWindowLabel.isNotEmpty
                        ? item.orderWindowLabel
                        : schedule?.orderWindowLabel;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: i == _menu.length - 1 ? 0 : 12,
                      ),
                      child: MealMenuTile(
                        item: item,
                        ordering: _orderingMenuId == item.id,
                        canOrder: canOrder,
                        orderWindowLabel: windowLabel,
                        onOrder: canOrder ? () => _orderItem(item) : null,
                      ),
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
      onRefresh: _loadHistory,
      child: _history.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.4,
                  child: Center(
                    child: Text(
                      'Захиалгын түүх хоосон',
                      style: GoogleFonts.onest(color: AppTheme.mutedText),
                    ),
                  ),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              itemCount: _history.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                return MealHistoryTile(order: _history[i], money: NumberFormat('#,###'));
              },
            ),
    );
  }
}
