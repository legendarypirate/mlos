import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/features/gps_live/gps_live.dart';
import 'package:skyradio/features/operations/operations.dart';
import 'package:skyradio/screen/shop_hub.dart';
import 'package:skyradio/services/api_client.dart';
import 'package:skyradio/widgets/screen_header.dart';

/// Bottom-nav modules picker — GPS folder + project management.
class ModulesHubScreen extends StatefulWidget {
  const ModulesHubScreen({super.key});

  @override
  State<ModulesHubScreen> createState() => _ModulesHubScreenState();
}

class _ModulesHubScreenState extends State<ModulesHubScreen> {
  final _navKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final nav = _navKey.currentState;
        if (nav != null && nav.canPop()) nav.pop();
      },
      child: Navigator(
        key: _navKey,
        onGenerateRoute: (settings) {
          return MaterialPageRoute<void>(
            settings: settings,
            builder: (_) => const _ModulesGridPage(),
          );
        },
      ),
    );
  }
}

class _ModulesGridPage extends StatefulWidget {
  const _ModulesGridPage();

  @override
  State<_ModulesGridPage> createState() => _ModulesGridPageState();
}

class _ModulesGridPageState extends State<_ModulesGridPage> {
  bool _loading = true;
  bool _canGps = false;
  bool _canOperations = false;
  bool _canShop = false;
  int _operationsMenuCount = 0;

  @override
  void initState() {
    super.initState();
    _loadPermissions();
  }

  Future<void> _loadPermissions() async {
    final canGps = await ApiClient.hasExactPermission('gps.live');
    final opsMenuCount = await OperationsPermissions.enabledMenuCount();
    // Same check the removed bottom-nav shop tab used.
    final canShop = await ApiClient.hasAnyExactPermission([
      'shop.sell',
      'shop.buy',
    ]);
    if (!mounted) return;
    setState(() {
      _canGps = canGps;
      _canShop = canShop;
      _canOperations = opsMenuCount > 0;
      _operationsMenuCount = opsMenuCount;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'МОДУЛЬ'),
            Expanded(
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : !_canGps && !_canOperations && !_canShop
                      ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Хандах эрхтэй модуль байхгүй байна.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.onest(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.mutedText,
                            ),
                          ),
                        ),
                      )
                      : GridView.count(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.82,
                        children: [
                          if (_canGps)
                            _ModuleFolderCard(
                              title: 'GPS',
                              description: 'Тээврийн хэрэгслийн байршил, маршрут',
                              icon: Icons.location_on_outlined,
                              color: const Color(0xFF389E0D),
                              menuCount: 1,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const _GpsFolderPage(),
                                  ),
                                );
                              },
                            ),
                          if (_canShop)
                            _ModuleFolderCard(
                              title: 'Дэлгүүр',
                              description: 'Худалдагч, худалдан авагч, түүх',
                              icon: Icons.storefront_outlined,
                              color: AppTheme.accent,
                              menuCount: 3,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder:
                                        (_) => const ShopHubScreen(
                                          showBack: true,
                                        ),
                                  ),
                                );
                              },
                            ),
                          if (_canOperations)
                            _ModuleFolderCard(
                              title: 'Төсөл / Ажил',
                              description:
                                  'Төсөл, самбар, календар, компаниуд',
                              icon: Icons.work_outline_rounded,
                              color: const Color(0xFF1890FF),
                              menuCount: _operationsMenuCount,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const OperationsFolderPage(),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GpsFolderPage extends StatelessWidget {
  const _GpsFolderPage();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'GPS', showBack: true),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _FolderMenuTile(
                    icon: Icons.location_on_outlined,
                    title: 'Байршил',
                    subtitle: 'Амьд GPS флот',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const GpsLiveScreen(showBack: true),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModuleFolderCard extends StatelessWidget {
  const _ModuleFolderCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.menuCount,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final int menuCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 18, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: AppTheme.cardBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppTheme.borderColor),
                      ),
                      child: Icon(Icons.folder_rounded, color: color, size: 13),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.onest(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: Text(
                  description,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.onest(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    color: AppTheme.mutedText,
                  ),
                ),
              ),
              Text(
                '$menuCount цэс',
                style: GoogleFonts.onest(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.neon,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FolderMenuTile extends StatelessWidget {
  const _FolderMenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppTheme.neon.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppTheme.neon, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.onest(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.onest(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
