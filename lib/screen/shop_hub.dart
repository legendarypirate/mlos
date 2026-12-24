import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../color/color.dart';
import '../services/api_client.dart';
import '../widgets/screen_header.dart';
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
    if (_loading) {
      return ColoredBox(
        color: AppTheme.screenBg,
        child: SafeArea(
          child: Column(
            children: [
              ScreenHeader(title: 'ДЭЛГҮҮР', showBack: widget.showBack),
              const Expanded(child: Center(child: CircularProgressIndicator())),
            ],
          ),
        ),
      );
    }

    final tabs = <Tab>[
      if (_canSell) const Tab(text: 'Худалдагч'),
      if (_canBuy) const Tab(text: 'Худалдан авагч'),
      const Tab(text: 'Түүх'),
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
              ScreenHeader(title: 'ДЭЛГҮҮР', showBack: widget.showBack),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Дэлгүүрийн эрх олгогдоогүй байна.\nАдмин Roles → Mobile permissions-оос тохируулна уу.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.mutedText,
                      ),
                    ),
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
              ScreenHeader(title: 'ДЭЛГҮҮР', showBack: widget.showBack),
              Container(
                color: AppTheme.cardBg,
                child: TabBar(
                  labelColor: AppTheme.neon,
                  unselectedLabelColor: AppTheme.mutedText,
                  indicatorColor: AppTheme.neon,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicatorWeight: 3,
                  dividerColor: Colors.transparent,
                  tabs: tabs,
                ),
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
