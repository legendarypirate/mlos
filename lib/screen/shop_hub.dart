import 'package:flutter/material.dart';

import '../color/color.dart';
import '../services/api_client.dart';
import '../widgets/empty_state.dart';
import '../widgets/screen_header.dart';
import '../widgets/segmented_tabs.dart';
import 'shop_buyer.dart';
import 'shop_history.dart';
import 'shop_seller.dart';

/// Tabs of [ShopHubScreen]. Positions depend on permissions, so callers name
/// the tab instead of passing an index.
enum ShopTab { seller, buyer, history }

/// Shop module — seller QR + buyer scan + shared history.
class ShopHubScreen extends StatefulWidget {
  const ShopHubScreen({super.key, this.initialTab, this.showBack = false});

  /// Tab to open first; ignored when the user cannot see it.
  final ShopTab? initialTab;

  /// Opened from Модуль: show a back button in the header.
  final bool showBack;

  @override
  State<ShopHubScreen> createState() => _ShopHubScreenState();
}

class _ShopHubScreenState extends State<ShopHubScreen> {
  bool _loading = true;
  bool _canSell = true;
  bool _canBuy = true;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<bool> _any(List<String> keys) async {
    for (final key in keys) {
      if (await ApiClient.hasPermission(key)) return true;
    }
    return false;
  }

  Future<void> _loadPermissions() async {
    final sell = await _any(['shop.sell', 'shop:*', 'shop:module']);
    final buy = await _any(['shop.buy', 'shop:*', 'shop:module']);
    if (!mounted) return;
    setState(() {
      _canSell = sell;
      _canBuy = buy;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    if (_loading) {
      return ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'Дэлгүүр', showBack: widget.showBack),
              Expanded(
                child: Center(
                  child: CircularProgressIndicator(color: AppTheme.accent),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final tabs = <String>[
      if (_canSell) 'Худалдагч',
      if (_canBuy) 'Худалдан авагч',
      'Түүх',
    ];
    final tabIds = <ShopTab>[
      if (_canSell) ShopTab.seller,
      if (_canBuy) ShopTab.buyer,
      ShopTab.history,
    ];
    final views = <Widget>[
      if (_canSell) const ShopSellerScreen(embedded: true),
      if (_canBuy) const ShopBuyerScreen(embedded: true),
      const ShopHistoryScreen(),
    ];

    if (!_canSell && !_canBuy) {
      return ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'Дэлгүүр', showBack: widget.showBack),
              const Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.lock_outline_rounded,
                    title:
                        'Дэлгүүрийн эрх олгогдоогүй байна.\nАдмин Roles → Mobile permissions-оос тохируулна уу.',
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final initialIndex =
        widget.initialTab == null ? -1 : tabIds.indexOf(widget.initialTab!);

    return DefaultTabController(
      length: tabs.length,
      initialIndex: initialIndex < 0 ? 0 : initialIndex,
      child: ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              ScreenHeader(title: 'Дэлгүүр', showBack: widget.showBack),
              // 2-3 tabs: segmented control on the same tab controller.
              Builder(
                builder: (context) {
                  final controller = DefaultTabController.of(context);
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
                    child: AnimatedBuilder(
                      animation: controller,
                      builder: (context, _) => SegmentedTabs<int>(
                        segments: [
                          for (var i = 0; i < tabs.length; i++) (i, tabs[i]),
                        ],
                        selected: controller.index,
                        onChanged: (i) => controller.animateTo(i),
                      ),
                    ),
                  );
                },
              ),
              Expanded(
                child: TabBarView(
                  physics: const NeverScrollableScrollPhysics(),
                  children: views,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
