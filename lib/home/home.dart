import 'package:flutter/material.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/inspection/screens/inspection_hub_screen.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/services/mobile_session_store.dart';
import 'package:skyradio/tab/member.dart';
import 'package:skyradio/tab/home.dart';
import 'package:skyradio/screen/fuel_hub.dart';
import 'package:skyradio/screen/fuel_permissions.dart';
import 'package:skyradio/screen/modules_hub.dart';
import 'package:skyradio/screen/shop_hub.dart';
import 'package:skyradio/theme/theme_provider.dart';

class _NavDest {
  const _NavDest({required this.icon, required this.child});

  final IconData icon;
  final Widget child;
}

class Home extends StatefulWidget {
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selectedIndex = 0;
  bool _navReady = false;
  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();
  List<_NavDest> _destinations = const [];

  @override
  void initState() {
    super.initState();
    _loadNavPermissions();
  }

  Future<void> _loadNavPermissions() async {
    final canHandover = await ApiClient.hasAnyExactPermission([
      'equipment.handover',
    ]);
    final canShop = await ApiClient.hasAnyExactPermission([
      'shop.sell',
      'shop.buy',
    ]);
    final canFuel = await FuelPermissions.canAny();
    if (!mounted) return;

    final destinations = <_NavDest>[
      _NavDest(
        icon: Icons.home_rounded,
        child: HomeScreen(key: _homeKey, username: ''),
      ),
      if (canHandover)
        const _NavDest(
          icon: Icons.fact_check_rounded,
          child: InspectionHubScreen(),
        ),
      if (canShop)
        const _NavDest(icon: Icons.storefront_outlined, child: ShopHubScreen()),
      if (canFuel)
        const _NavDest(
          icon: Icons.local_gas_station_outlined,
          child: FuelHubScreen(),
        ),
      const _NavDest(icon: Icons.apps_rounded, child: ModulesHubScreen()),
      const _NavDest(icon: Icons.person_outline, child: Member(username: '')),
    ];

    setState(() {
      _destinations = destinations;
      _selectedIndex = 0;
      _navReady = true;
    });
  }

  void _onItemTapped(int index) {
    final previous = _selectedIndex;
    setState(() => _selectedIndex = index);
    if (index == 0 && previous != 0) {
      mobileSessionStore.refreshProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final navBg = theme.colorScheme.surfaceContainerHighest;
    final navBorder = theme.colorScheme.outline;
    final navInactive = theme.colorScheme.onSurfaceVariant;

    if (!_navReady) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: theme.scaffoldBackgroundColor,
      body: IndexedStack(
        key: ValueKey(themeProvider.mode),
        index: _selectedIndex,
        children: _destinations.map((d) => d.child).toList(),
      ),
      bottomNavigationBar: Material(
        color: navBg,
        child: SafeArea(
          top: false,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: navBorder)),
            ),
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  for (var i = 0; i < _destinations.length; i++)
                    Expanded(
                      child: _navItem(i, _destinations[i].icon, navInactive),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, Color inactiveColor) {
    final selected = _selectedIndex == index;

    return InkWell(
      onTap: () => _onItemTapped(index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color:
                  selected
                      ? AppTheme.neon.withValues(alpha: 0.22)
                      : Colors.transparent,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: selected ? AppTheme.neon : inactiveColor,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}
