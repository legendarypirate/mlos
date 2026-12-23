import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/utils/api_error_message.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/operations_models.dart';
import '../data/operations_repository.dart';
import '../operations_permissions.dart';
import 'haul_form_sheet.dart';
import 'operations_widgets.dart';

enum _ProjectDetailTab { overview, employees, schedule, equipment, haul, info }

class ProjectDetailScreen extends StatefulWidget {
  const ProjectDetailScreen({super.key, required this.projectId});

  final String projectId;

  @override
  State<ProjectDetailScreen> createState() => _ProjectDetailScreenState();
}

class _ProjectDetailScreenState extends State<ProjectDetailScreen>
    with SingleTickerProviderStateMixin {
  final _repo = const OperationsRepository();
  final _haulPlateSearch = TextEditingController();
  TabController? _tabs;
  List<_ProjectDetailTab> _visibleTabs = const [_ProjectDetailTab.haul];
  OpsProject? _project;
  List<OpsEquipment> _equipments = const [];
  List<OpsEmployee> _employees = const [];
  List<OpsHaulSummary> _summary = const [];
  List<OpsHaul> _history = const [];
  List<OpsSchedule> _schedules = const [];
  bool _loading = true;
  String? _error;

  bool get _canOverview => _visibleTabs.contains(_ProjectDetailTab.overview);
  bool get _canEmployees => _visibleTabs.contains(_ProjectDetailTab.employees);
  bool get _canSchedule => _visibleTabs.contains(_ProjectDetailTab.schedule);
  bool get _canEquipment => _visibleTabs.contains(_ProjectDetailTab.equipment);
  bool get _canHaul => _visibleTabs.contains(_ProjectDetailTab.haul);

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _haulPlateSearch.dispose();
    _tabs?.dispose();
    super.dispose();
  }

  String _normalizedPlate(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[\s\-–.]'), '');
  }

  bool _plateMatches(String? plate, String query) {
    final q = query.trim();
    if (q.isEmpty) return true;
    final raw = (plate ?? '').trim();
    if (raw.toLowerCase().contains(q.toLowerCase())) return true;
    return _normalizedPlate(raw).contains(_normalizedPlate(q));
  }

  List<OpsHaulSummary> get _filteredHaulSummary {
    final q = _haulPlateSearch.text.trim();
    if (q.isEmpty) return _summary;
    return _summary.where((row) => _plateMatches(row.plateNumber, q)).toList();
  }

  List<OpsHaul> get _filteredHaulHistory {
    final q = _haulPlateSearch.text.trim();
    if (q.isEmpty) return _history;
    return _history.where((row) => _plateMatches(row.plateNumber, q)).toList();
  }

  Future<void> _bootstrap() async {
    final granted = await OperationsPermissions.grantedProjectTabs();
    if (!mounted) return;
    final tabs = <_ProjectDetailTab>[
      if (granted.contains(OperationsPermissions.mobileOverview))
        _ProjectDetailTab.overview,
      if (granted.contains(OperationsPermissions.mobileEmployee))
        _ProjectDetailTab.employees,
      if (granted.contains(OperationsPermissions.mobileSchedule))
        _ProjectDetailTab.schedule,
      if (granted.contains(OperationsPermissions.mobileEquipment))
        _ProjectDetailTab.equipment,
      if (granted.contains(OperationsPermissions.mobileHaul))
        _ProjectDetailTab.haul,
      if (granted.contains(OperationsPermissions.mobileOverview))
        _ProjectDetailTab.info,
    ];
    if (tabs.isEmpty) tabs.add(_ProjectDetailTab.haul);

    _tabs?.dispose();
    TabController? controller;
    if (tabs.length > 1) {
      final haulIndex = tabs.indexOf(_ProjectDetailTab.haul);
      controller = TabController(
        length: tabs.length,
        vsync: this,
        initialIndex: haulIndex >= 0 ? haulIndex : 0,
      );
    }
    setState(() {
      _visibleTabs = tabs;
      _tabs = controller;
    });
    await _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final project = await _repo.getProject(widget.projectId);
      final results = await Future.wait([
        _canEquipment
            ? _repo.listEquipments(widget.projectId)
            : Future<List<OpsEquipment>>.value(const []),
        (_canEmployees || _canHaul)
            ? _repo.listEmployees(widget.projectId)
            : Future<List<OpsEmployee>>.value(const []),
        (_canHaul || _canOverview)
            ? _repo.haulSummary(widget.projectId)
            : Future<List<OpsHaulSummary>>.value(const []),
        _canHaul
            ? _repo.listHauls(widget.projectId, limit: 50)
            : Future<OpsPage<OpsHaul>>.value(
                const OpsPage(items: [], total: 0, page: 1, limit: 50, totalPages: 1),
              ),
        _canSchedule
            ? _repo.listSchedules(widget.projectId)
            : Future<OpsPage<OpsSchedule>>.value(
                const OpsPage(items: [], total: 0, page: 1, limit: 30, totalPages: 1),
              ),
      ]);
      if (!mounted) return;
      setState(() {
        _project = project;
        _equipments = results[0] as List<OpsEquipment>;
        _employees = results[1] as List<OpsEmployee>;
        _summary = results[2] as List<OpsHaulSummary>;
        _history = (results[3] as OpsPage<OpsHaul>).items;
        _schedules = (results[4] as OpsPage<OpsSchedule>).items;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Төсөл уншихад алдаа гарлаа';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final project = _project;
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(
              title: project?.contractNo ?? 'ТӨСӨЛ',
              showBack: true,
            ),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              Expanded(child: OpsError(message: _error!, onRetry: _load))
            else if (project == null)
              const Expanded(child: OpsEmpty(title: 'Төсөл олдсонгүй'))
            else ...[
              if (_visibleTabs.length > 1 && _tabs != null)
                Material(
                  color: AppTheme.cardBg,
                  child: TabBar(
                    controller: _tabs,
                    isScrollable: true,
                    tabAlignment: TabAlignment.start,
                    labelColor: AppTheme.neon,
                    unselectedLabelColor: AppTheme.mutedText,
                    indicatorColor: AppTheme.neon,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicatorWeight: 2,
                    dividerHeight: 0,
                    dividerColor: Colors.transparent,
                    labelStyle: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    unselectedLabelStyle: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    labelPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    tabs: _visibleTabs.map(_tabLabel).toList(),
                  ),
                ),
              Expanded(
                child: _visibleTabs.length == 1 || _tabs == null
                    ? _tabBody(_visibleTabs.first, project)
                    : TabBarView(
                        controller: _tabs,
                        children: _visibleTabs
                            .map((tab) => _tabBody(tab, project))
                            .toList(),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Tab _tabLabel(_ProjectDetailTab tab) {
    switch (tab) {
      case _ProjectDetailTab.overview:
        return const Tab(height: 40, text: 'Тойм');
      case _ProjectDetailTab.employees:
        return const Tab(height: 40, text: 'Ажилтнууд');
      case _ProjectDetailTab.schedule:
        return const Tab(height: 40, text: 'Хуваарь');
      case _ProjectDetailTab.equipment:
        return const Tab(height: 40, text: 'Техник');
      case _ProjectDetailTab.haul:
        return const Tab(height: 40, text: 'Тээвэр');
      case _ProjectDetailTab.info:
        return const Tab(height: 40, text: 'Мэдээлэл');
    }
  }

  Widget _tabBody(_ProjectDetailTab tab, OpsProject project) {
    switch (tab) {
      case _ProjectDetailTab.overview:
        return _overview(project);
      case _ProjectDetailTab.employees:
        return _employeesTab();
      case _ProjectDetailTab.schedule:
        return _scheduleTab();
      case _ProjectDetailTab.equipment:
        return _equipmentTab();
      case _ProjectDetailTab.haul:
        return _haulTab();
      case _ProjectDetailTab.info:
        return _projectInfoTab(project);
    }
  }

  Widget _overview(OpsProject project) {
    final loaded = _summary.fold<double>(0, (s, r) => s + r.loadedVolumeTotal);
    final unloaded = _summary.fold<double>(
      0,
      (s, r) => s + r.unloadedVolumeTotal,
    );
    final trips = _summary.fold<int>(0, (s, r) => s + r.tripCount);
    final open = _summary.where((r) => r.openHaul != null).length;
    final emptyTotal = _summary.fold<int>(0, (s, r) => s + r.emptyInboundCount);
    final today = DateTime.now();
    final todayKey =
        '${today.year.toString().padLeft(4, '0')}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final longRows = _summary.where((row) => row.kind == 'long');
    final emptyNow = longRows
        .where((row) => row.openHaul?.status == 'empty')
        .length;
    final loadedNow = longRows
        .where((row) => row.openHaul?.status == 'loaded')
        .length;
    final emptyToday = longRows
        .where(
          (row) =>
              row.openHaul?.status == 'empty' &&
              row.openHaul!.loadedAt.startsWith(todayKey),
        )
        .length;
    final loadedToday = longRows.where((row) {
      final haul = row.openHaul?.status == 'loaded'
          ? row.openHaul
          : row.lastHaul;
      return haul != null &&
          haul.status != 'empty' &&
          haul.loadedAt.startsWith(todayKey);
    }).length;
    final unloadedToday = longRows
        .where(
          (row) =>
              row.lastHaul?.status == 'unloaded' &&
              (row.lastHaul?.unloadedAt ?? '').startsWith(todayKey),
        )
        .length;
    final unloadedTotal = longRows.fold<int>(0, (s, r) => s + r.tripCount);
    final loadedTotal = unloadedTotal + loadedNow;
    final contracted = project.contractedVolume ?? 0;
    final combined = project.type == 'combined';
    final measured = combined
        ? loaded
        : (unloaded > 0 ? unloaded : loaded);
    final percent = contracted > 0 ? (measured / contracted) * 100 : 0.0;
    final long = _summary.where((r) => r.kind == 'long');
    final short = _summary.where((r) => r.kind == 'short');
    final longLoaded = long.fold<double>(0, (s, r) => s + r.loadedVolumeTotal);
    final longUnloaded = long.fold<double>(
      0,
      (s, r) => s + r.unloadedVolumeTotal,
    );
    final shortLoaded = short.fold<double>(0, (s, r) => s + r.loadedVolumeTotal);
    final shortUnloaded = short.fold<double>(
      0,
      (s, r) => s + r.unloadedVolumeTotal,
    );
    double ownLoaded(bool Function(OpsHaulSummary) test) =>
        _summary.where(test).fold<double>(0, (s, r) => s + r.loadedVolumeTotal);
    double ownUnloaded(bool Function(OpsHaulSummary) test) => _summary
        .where(test)
        .fold<double>(0, (s, r) => s + r.unloadedVolumeTotal);
    final avg = project.averageTripVolume ?? 0;
    final remainingVolume = (contracted - measured).clamp(0, double.infinity);
    final remainingTrips =
        avg > 0 && contracted > 0 ? (remainingVolume / avg).ceil() : null;
    final totalTrips = avg > 0 && contracted > 0 ? (contracted / avg).ceil() : null;

    return ListView(
      padding: kOpsListPadding,
      children: [
        OpsMetric(
          dense: true,
          label: 'Гүйцэтгэл',
          value:
              '${percent.toStringAsFixed(1)}% · ${formatTonnes(measured)} / ${formatTonnes(project.contractedVolume)}',
        ),
        if (combined) ...[
          const SizedBox(height: kOpsListSeparator),
          OpsMetric(
            dense: true,
            label: 'Уртын гүйцэтгэл',
            value:
                '${contracted > 0 ? ((longLoaded / contracted) * 100).toStringAsFixed(1) : '0.0'}% · ${formatTonnes(longLoaded)} / ${formatTonnes(project.contractedVolume)}',
          ),
        ],
        const SizedBox(height: kOpsListSeparator),
        Row(
          children: [
            Expanded(
              child: OpsMetric(
                dense: true,
                label: 'Нийт төсөв',
                value: formatMoney(project.totalBudget),
              ),
            ),
            const SizedBox(width: kOpsListSeparator),
            Expanded(
              child: OpsMetric(
                dense: true,
                label: 'Нийт км',
                value: formatKm(project.totalKm),
              ),
            ),
          ],
        ),
        const SizedBox(height: kOpsListSeparator),
        Row(
          children: [
            Expanded(
              child: OpsMetric(dense: true, label: 'Ачсан', value: formatTonnes(loaded)),
            ),
            const SizedBox(width: kOpsListSeparator),
            Expanded(
              child: OpsMetric(
                dense: true,
                label: 'Буулгасан',
                value: formatTonnes(unloaded),
              ),
            ),
          ],
        ),
        const SizedBox(height: kOpsListSeparator),
        Row(
          children: [
            Expanded(child: OpsMetric(dense: true, label: 'Рейс', value: '$trips')),
            const SizedBox(width: kOpsListSeparator),
            Expanded(child: OpsMetric(dense: true, label: 'Нээлттэй', value: '$open')),
          ],
        ),
        if (combined) ...[
          const SizedBox(height: kOpsListSeparator),
          OpsMetric(
            dense: true,
            label: 'Хоосон чингэлэг',
            value: 'Одоо $emptyNow · өнөөдөр $emptyToday · нийт $emptyTotal',
          ),
          const SizedBox(height: kOpsListSeparator),
          OpsMetric(
            dense: true,
            label: 'Ачсан рейс',
            value: 'Одоо $loadedNow · өнөөдөр $loadedToday · нийт $loadedTotal',
          ),
          const SizedBox(height: kOpsListSeparator),
          OpsMetric(
            dense: true,
            label: 'Буулгасан рейс',
            value: 'Өнөөдөр $unloadedToday · нийт $unloadedTotal',
          ),
        ],
        const SizedBox(height: kOpsListSeparator),
        if (combined)
          OpsMetric(
            dense: true,
            label: 'Урт / Богино ачсан',
            value: '${formatTonnes(longLoaded)} / ${formatTonnes(shortLoaded)}',
          )
        else
          OpsMetric(
            dense: true,
            label: 'Үндсэн / Туслан / Түншлэл ачсан',
            value:
                '${formatTonnes(ownLoaded((r) => r.equipmentType != 'SUBC' && r.equipmentType != 'TUNJ'))} / ${formatTonnes(ownLoaded((r) => r.equipmentType == 'SUBC'))} / ${formatTonnes(ownLoaded((r) => r.equipmentType == 'TUNJ'))}',
          ),
        if (combined) ...[
          const SizedBox(height: kOpsListSeparator),
          OpsMetric(
            dense: true,
            label: 'Урт / Богино буулгасан',
            value: '${formatTonnes(longUnloaded)} / ${formatTonnes(shortUnloaded)}',
          ),
        ] else ...[
          const SizedBox(height: kOpsListSeparator),
          OpsMetric(
            dense: true,
            label: 'Үндсэн / Туслан / Түншлэл буулгасан',
            value:
                '${formatTonnes(ownUnloaded((r) => r.equipmentType != 'SUBC' && r.equipmentType != 'TUNJ'))} / ${formatTonnes(ownUnloaded((r) => r.equipmentType == 'SUBC'))} / ${formatTonnes(ownUnloaded((r) => r.equipmentType == 'TUNJ'))}',
          ),
        ],
        if (totalTrips != null) ...[
          const SizedBox(height: kOpsListSeparator),
          OpsMetric(
            dense: true,
            label: 'Рейс үлдсэн',
            value: '$remainingTrips / $totalTrips · дундаж ${formatTonnes(avg)}',
          ),
        ],
      ],
    );
  }

  Widget _projectInfoTab(OpsProject project) {
    return ListView(
      padding: kOpsListPadding,
      children: [
        Text(
          '${project.contractNo} · ${project.name}',
          style: opsListTitleStyle().copyWith(fontSize: 15),
        ),
        const SizedBox(height: kOpsListSeparator),
        TypeBadge(type: project.type),
        const SizedBox(height: kOpsListSeparator),
        OpsMetric(
          dense: true,
          label: 'Хугацаа',
          value: '${formatYmd(project.startDate)} – ${formatYmd(project.endDate)}',
        ),
        const SizedBox(height: kOpsListSeparator),
        OpsMetric(
          dense: true,
          label: 'Тендер / Гэрээт',
          value: '${project.tenderNo ?? '—'} · ${formatTonnes(project.contractedVolume)}',
        ),
        const SizedBox(height: kOpsListSeparator),
        Row(
          children: [
            Expanded(
              child: OpsMetric(
                dense: true,
                label: 'Дундаж рейс',
                value: formatTonnes(project.averageTripVolume),
              ),
            ),
            const SizedBox(width: kOpsListSeparator),
            Expanded(
              child: OpsMetric(
                dense: true,
                label: 'Нийт төсөв',
                value: formatMoney(project.totalBudget),
              ),
            ),
          ],
        ),
        const SizedBox(height: kOpsListSeparator),
        Row(
          children: [
            Expanded(
              child: OpsMetric(
                dense: true,
                label: 'Нийт км',
                value: formatKm(project.totalKm),
              ),
            ),
            const SizedBox(width: kOpsListSeparator),
            Expanded(
              child: OpsMetric(
                dense: true,
                label: 'Техник / Ажилтан',
                value: '${project.count.equipmentPool} / ${project.count.employees}',
              ),
            ),
          ],
        ),
        if (project.description != null && project.description!.trim().isNotEmpty) ...[
          const SizedBox(height: kOpsListSeparator),
          OpsMetric(
            dense: true,
            label: 'Тайлбар',
            value: project.description!.trim(),
          ),
        ],
      ],
    );
  }

  Widget _employeesTab() {
    if (_employees.isEmpty) {
      return const OpsEmpty(title: 'Ажилтан хуваарилаагүй');
    }
    return ListView.separated(
      padding: kOpsListPadding,
      itemCount: _employees.length,
      separatorBuilder: (_, __) => const SizedBox(height: kOpsListSeparator),
      itemBuilder: (context, index) {
        final row = _employees[index];
        return Container(
          padding: kOpsCardPadding,
          decoration: opsListCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.code == null ? row.name : '${row.name} (${row.code})',
                style: opsListTitleStyle(),
              ),
              if (row.department != null || row.position != null)
                Text(
                  [row.department, row.position].whereType<String>().join(' · '),
                  style: opsListMetaStyle(),
                ),
              if (row.duty != null)
                Text(
                  row.duty!,
                  style: opsListMetaStyle(),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _scheduleTab() {
    if (_schedules.isEmpty) {
      return const OpsEmpty(title: 'Хуваарь байхгүй');
    }
    return ListView.separated(
      padding: kOpsListPadding,
      itemCount: _schedules.length,
      separatorBuilder: (_, __) => const SizedBox(height: kOpsListSeparator),
      itemBuilder: (context, index) {
        final row = _schedules[index];
        return Container(
          padding: kOpsCardPadding,
          decoration: opsListCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.title ?? 'Хуваарь',
                style: opsListTitleStyle(),
              ),
              Text(
                '${formatYmd(row.startAt)} – ${formatYmd(row.endAt)}',
                style: opsListMetaStyle(),
              ),
              Text(
                scheduleStatusLabel(row.status),
                style: opsListMetaStyle(fontWeight: FontWeight.w700).copyWith(
                  color: AppTheme.neon,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _equipmentTab() {
    if (_equipments.isEmpty) {
      return const OpsEmpty(title: 'Техник хуваарилаагүй');
    }
    return ListView.separated(
      padding: kOpsListPadding,
      itemCount: _equipments.length,
      separatorBuilder: (_, __) => const SizedBox(height: kOpsListSeparator),
      itemBuilder: (context, index) {
        final row = _equipments[index];
        return Container(
          padding: kOpsCardPadding,
          decoration: opsListCardDecoration(),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.plateNumber,
                      style: opsListTitleStyle(),
                    ),
                    Text(
                      [
                        equipmentKindLabel(row.kind),
                        equipmentTypeLabel(row.equipmentType),
                        if (row.make != null) row.make,
                        if (row.model != null) row.model,
                      ].join(' · '),
                      style: opsListMetaStyle(),
                    ),
                    Text(
                      'Чиргүүл ${row.trailerLabel}',
                      style: opsListMetaStyle(),
                    ),
                  ],
                ),
              ),
              TypeBadge(type: row.kind),
            ],
          ),
        );
      },
    );
  }

  Widget _haulTab() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _haulPlateSearch,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                color: AppTheme.darkText,
              ),
              decoration: InputDecoration(
                hintText: 'Улсын дугаар хайх…',
                hintStyle: GoogleFonts.nunito(color: AppTheme.mutedText),
                prefixIcon: Icon(Icons.search, size: 20, color: AppTheme.mutedText),
                suffixIcon: _haulPlateSearch.text.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(Icons.clear, size: 18, color: AppTheme.mutedText),
                        onPressed: () {
                          _haulPlateSearch.clear();
                          setState(() {});
                        },
                      ),
                filled: true,
                fillColor: AppTheme.cardBg,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.borderColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.borderColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: AppTheme.neon, width: 1.5),
                ),
              ),
            ),
          ),
          Material(
            color: AppTheme.cardBg,
            child: TabBar(
              labelColor: AppTheme.neon,
              unselectedLabelColor: AppTheme.mutedText,
              indicatorColor: AppTheme.neon,
              indicatorSize: TabBarIndicatorSize.tab,
              indicatorWeight: 2,
              dividerHeight: 0,
              dividerColor: Colors.transparent,
              labelStyle: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
              labelPadding: const EdgeInsets.symmetric(vertical: 4),
              tabs: const [
                Tab(height: 40, text: 'Бүртгэл'),
                Tab(height: 40, text: 'Түүх'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [_haulOps(), _haulHistory()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _haulOps() {
    if (_summary.isEmpty) {
      return const OpsEmpty(
        title: 'Төсөлд техник байхгүй',
        subtitle: 'Техник табаас машин хуваарилсны дараа ачилт бүртгэнэ.',
      );
    }
    final items = _filteredHaulSummary;
    if (items.isEmpty) {
      return const OpsEmpty(title: 'Улсын дугаар олдсонгүй');
    }
    return ListView.separated(
      padding: kOpsListPadding,
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: kOpsListSeparator),
      itemBuilder: (context, index) {
        final row = items[index];
        final open = row.openHaul;
        final emptyStep = usesEmptyContainerStep(_project?.type, row.kind);
        final isEmpty = emptyStep && open?.status == 'empty';
        final loaded = open?.status == 'loaded';
        final idle = !loaded && !isEmpty;
        final status = isEmpty
            ? 'Хоосон чингэлэг'
            : loaded
            ? 'Ачсан'
            : idle && row.lastHaul?.status == 'unloaded'
            ? 'Буулгасан'
            : 'Чөлөөтэй';
        final driver =
            open?.loadDriverName ??
            row.lastHaul?.unloadDriverName ??
            row.lastHaul?.loadDriverName ??
            '—';
        return Container(
          padding: kOpsCardPadding,
          decoration: opsListCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.plateNumber, style: opsListTitleStyle()),
                        Text(
                          '$status · ${equipmentTypeLabel(row.equipmentType)} · Рейс ${row.tripCount} · ${formatTonnes(row.loadedVolumeTotal)}',
                          style: opsListMetaStyle(),
                        ),
                        Text(
                          'Жолооч $driver',
                          style: opsListMetaStyle(),
                        ),
                      ],
                    ),
                  ),
                  TypeBadge(type: row.kind),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  if (idle && emptyStep)
                    FilledButton(
                      style: opsCompactFilledStyle,
                      onPressed: () => _openHaul(row, HaulFormMode.empty),
                      child: const Text('Хоосон чингэлэг ачих'),
                    ),
                  if (idle && !emptyStep)
                    FilledButton(
                      style: opsCompactFilledStyle,
                      onPressed: () => _openHaul(row, HaulFormMode.load),
                      child: const Text('Ачих'),
                    ),
                  if (isEmpty)
                    FilledButton(
                      style: opsCompactFilledStyle,
                      onPressed: () => _openHaul(row, HaulFormMode.load),
                      child: const Text('Ачих'),
                    ),
                  if (loaded)
                    OutlinedButton(
                      style: opsCompactOutlinedStyle,
                      onPressed: () => _openHaul(row, HaulFormMode.unload),
                      child: const Text('Буулгах'),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _haulHistory() {
    if (_history.isEmpty) {
      return const OpsEmpty(title: 'Тээврийн түүх хоосон');
    }
    final items = _filteredHaulHistory;
    if (items.isEmpty) {
      return const OpsEmpty(title: 'Улсын дугаар олдсонгүй');
    }
    return ListView.separated(
      padding: kOpsListPadding,
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: kOpsListSeparator),
      itemBuilder: (context, index) {
        final row = items[index];
        return Container(
          padding: kOpsCardPadding,
          decoration: opsListCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      row.plateNumber ?? row.projectEquipmentId,
                      style: opsListTitleStyle(),
                    ),
                  ),
                  Text(
                    haulStatusLabel(row.status),
                    style: opsListMetaStyle(fontWeight: FontWeight.w800).copyWith(
                      color: AppTheme.neon,
                    ),
                  ),
                ],
              ),
              Text(
                'Ачсан ${formatYmd(row.loadedAt)} · ${formatTonnes(row.loadedVolume)} · Буулгасан ${formatYmd(row.unloadedAt)} · ${formatTonnes(row.unloadedVolume)}',
                style: opsListMetaStyle(),
              ),
              if (row.containerNo != null)
                Text(
                  'Чингэлэг ${row.containerNo}',
                  style: opsListMetaStyle(),
                ),
              if (row.contractNo != null)
                Text(
                  'Гэрээ ${row.contractNo}',
                  style: opsListMetaStyle(),
                ),
              if (row.notes != null)
                Text(
                  row.notes!,
                  style: opsListMetaStyle(),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openHaul(OpsHaulSummary row, HaulFormMode mode) async {
    final ok = await showHaulFormSheet(
      context: context,
      projectId: widget.projectId,
      vehicle: row,
      mode: mode,
      employees: _employees,
      projectType: _project?.type,
    );
    if (ok) await _load();
  }
}
