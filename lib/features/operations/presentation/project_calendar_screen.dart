import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/utils/api_error_message.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/operations_models.dart';
import '../data/operations_repository.dart';
import 'operations_widgets.dart';
import 'project_detail_screen.dart';

class ProjectCalendarScreen extends StatefulWidget {
  const ProjectCalendarScreen({super.key});

  @override
  State<ProjectCalendarScreen> createState() => _ProjectCalendarScreenState();
}

class _ProjectCalendarScreenState extends State<ProjectCalendarScreen> {
  final _repo = const OperationsRepository();
  DateTime _cursor = DateTime(DateTime.now().year, DateTime.now().month);
  List<OpsProject> _projects = const [];
  bool _loading = true;
  String? _error;
  DateTime? _selected;

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTime get _from => _cursor;
  DateTime get _to => DateTime(_cursor.year, _cursor.month + 1, 0);

  String _iso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _repo.listProjects(
        page: 1,
        limit: 100,
        from: DateTime.utc(_from.year, _from.month, _from.day).toIso8601String(),
        to: DateTime.utc(
          _to.year,
          _to.month,
          _to.day,
          23,
          59,
          59,
          999,
        ).toIso8601String(),
      );
      if (!mounted) return;
      setState(() {
        _projects = result.items;
        _loading = false;
        _selected ??= DateTime.now();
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
        _error = 'Календар уншихад алдаа гарлаа';
        _loading = false;
      });
    }
  }

  void _shiftMonth(int delta) {
    _cursor = DateTime(_cursor.year, _cursor.month + delta);
    _load();
  }

  DateTime? _dayOnly(String? iso) {
    if (iso == null || iso.length < 10) return null;
    return DateTime.tryParse(iso.substring(0, 10));
  }

  bool _covers(OpsProject project, DateTime day) {
    final start = _dayOnly(project.startDate);
    final end = _dayOnly(project.endDate);
    if (start == null && end == null) return false;
    final from = start ?? end!;
    final to = end ?? start!;
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(DateTime(from.year, from.month, from.day)) &&
        !d.isAfter(DateTime(to.year, to.month, to.day));
  }

  List<OpsProject> _forDay(DateTime day) =>
      _projects.where((p) => _covers(p, day)).toList();

  @override
  Widget build(BuildContext context) {
    final daysInMonth = _to.day;
    final firstWeekday = DateTime(_cursor.year, _cursor.month, 1).weekday; // 1=Mon
    final leading = firstWeekday - 1;
    final selected = _selected ?? DateTime.now();
    final dayProjects = _forDay(selected);

    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'КАЛЕНДАР', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => _shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      '${_cursor.year} оны ${_cursor.month}-р сар',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _shiftMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  for (final label in const ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'])
                    Expanded(
                      child: Text(
                        label,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                      ? OpsError(message: _error!, onRetry: _load)
                      : ListView(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
                        children: [
                          GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: leading + daysInMonth,
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 4,
                              crossAxisSpacing: 4,
                            ),
                            itemBuilder: (context, index) {
                              if (index < leading) return const SizedBox.shrink();
                              final day = index - leading + 1;
                              final date = DateTime(_cursor.year, _cursor.month, day);
                              final has = _forDay(date).isNotEmpty;
                              final isSelected =
                                  selected.year == date.year &&
                                  selected.month == date.month &&
                                  selected.day == date.day;
                              return InkWell(
                                onTap: () => setState(() => _selected = date),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color:
                                        isSelected
                                            ? AppTheme.neon.withValues(alpha: 0.18)
                                            : AppTheme.cardBg,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color:
                                          isSelected
                                              ? AppTheme.neon
                                              : AppTheme.borderColor,
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$day',
                                        style: GoogleFonts.nunito(
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.darkText,
                                        ),
                                      ),
                                      if (has)
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: const BoxDecoration(
                                            color: AppTheme.neon,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          Text(
                            '${_iso(selected)} · ${dayProjects.length} төсөл',
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (dayProjects.isEmpty)
                            const OpsEmpty(title: 'Энэ өдөр төсөл байхгүй')
                          else
                            ...dayProjects.map(
                              (project) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: ProjectCard(
                                  project: project,
                                  onTap: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder:
                                            (_) => ProjectDetailScreen(
                                              projectId: project.id,
                                            ),
                                      ),
                                    );
                                  },
                                ),
                              ),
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
