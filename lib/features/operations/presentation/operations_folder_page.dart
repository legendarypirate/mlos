import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../operations_permissions.dart';

import 'company_list_screen.dart';
import 'project_board_screen.dart';
import 'project_calendar_screen.dart';
import 'project_list_screen.dart';

class OperationsFolderPage extends StatefulWidget {
  const OperationsFolderPage({super.key});

  @override
  State<OperationsFolderPage> createState() => _OperationsFolderPageState();
}

class _OperationsFolderPageState extends State<OperationsFolderPage> {
  bool _loading = true;
  bool _canProject = false;
  bool _canBoard = false;
  bool _canCalendar = false;
  bool _canCompany = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final canProject = await OperationsPermissions.canProject();
    final canBoard = await OperationsPermissions.canBoard();
    final canCalendar = await OperationsPermissions.canCalendar();
    final canCompany = await OperationsPermissions.canCompany();
    if (!mounted) return;
    setState(() {
      _canProject = canProject;
      _canBoard = canBoard;
      _canCalendar = canCalendar;
      _canCompany = canCompany;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final menus = <_Menu>[
      if (_canProject)
        _Menu(
          icon: Icons.folder_outlined,
          title: 'Төсөл',
          subtitle: 'Төслийн бүртгэл',
          builder: (_) => const ProjectListScreen(),
        ),
      if (_canBoard)
        _Menu(
          icon: Icons.dashboard_outlined,
          title: 'Самбар',
          subtitle: 'Төслийн нэгдсэн статистик',
          builder: (_) => const ProjectBoardScreen(),
        ),
      if (_canCalendar)
        _Menu(
          icon: Icons.calendar_month_outlined,
          title: 'Календар',
          subtitle: 'Төслийн календар',
          builder: (_) => const ProjectCalendarScreen(),
        ),
      if (_canCompany)
        _Menu(
          icon: Icons.apartment_outlined,
          title: 'Компаниуд',
          subtitle: 'Компанийн бүртгэл',
          builder: (_) => const CompanyListScreen(),
        ),
    ];

    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'ТӨСӨЛ / АЖИЛ', showBack: true),
            Expanded(
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : menus.isEmpty
                      ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Төсөл / Ажил модульд хандах эрх олгогдоогүй байна.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.mutedText,
                            ),
                          ),
                        ),
                      )
                      : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        itemCount: menus.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final menu = menus[index];
                          return Material(
                            color: AppTheme.cardBg,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(builder: menu.builder),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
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
                                        color: const Color(0xFF1890FF)
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        menu.icon,
                                        color: const Color(0xFF1890FF),
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            menu.title,
                                            style: GoogleFonts.nunito(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.darkText,
                                            ),
                                          ),
                                          Text(
                                            menu.subtitle,
                                            style: GoogleFonts.nunito(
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
                        },
                      ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Menu {
  const _Menu({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.builder,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final WidgetBuilder builder;
}
