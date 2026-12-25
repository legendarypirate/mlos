import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/utils/api_error_message.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/operations_models.dart';
import '../data/operations_repository.dart';
import 'operations_widgets.dart';
import 'project_detail_screen.dart';

class ProjectBoardScreen extends StatefulWidget {
  const ProjectBoardScreen({super.key});

  @override
  State<ProjectBoardScreen> createState() => _ProjectBoardScreenState();
}

class _ProjectBoardScreenState extends State<ProjectBoardScreen> {
  final _repo = const OperationsRepository();
  OpsBoardResult? _data;
  bool _loading = true;
  String? _error;
  String _filter = 'all';
  String _search = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repo.fetchBoard();
      if (!mounted) return;
      setState(() {
        _data = data;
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
        _error = 'Самбар уншихад алдаа гарлаа';
        _loading = false;
      });
    }
  }

  List<OpsBoardItem> get _visible {
    final q = _search.trim().toLowerCase();
    return (_data?.projects ?? []).where((row) {
      if (_filter == 'overdue' && !isOverdue(row.endDate)) return false;
      if (_filter != 'all' && _filter != 'overdue' && row.type != _filter) {
        return false;
      }
      if (q.isEmpty) return true;
      return row.name.toLowerCase().contains(q) ||
          row.contractNo.toLowerCase().contains(q) ||
          (row.tenderNo ?? '').toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final totals = _data?.totals;
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'Самбар', showBack: true),
            Expanded(
              child:
                  _loading
                      ? Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.accent,
                        ),
                      )
                      : _error != null
                      ? OpsError(message: _error!, onRetry: _load)
                      : RefreshIndicator(
                        color: AppTheme.accent,
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                          children: [
                            Text(
                              'Бүх төслийн тоо, гүйцэтгэл, тээврийн статистик.',
                              style: GoogleFonts.onest(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.muted,
                              ),
                            ),
                            const SizedBox(height: 12),
                            // The one number that matters most: total progress.
                            _progressBox(totals),
                            const SizedBox(height: 8),
                            _stat(
                              'Төсөл',
                              '${totals?.projectCount ?? 0}',
                              '${totals?.longCount ?? 0} урт · ${totals?.shortCount ?? 0} богино · ${totals?.combinedCount ?? 0} хосолсон',
                            ),
                            _stat(
                              'Хугацаа хэтэрсэн',
                              '${totals?.overdueCount ?? 0}',
                              null,
                              danger: (totals?.overdueCount ?? 0) > 0,
                            ),
                            _stat(
                              'Рейс',
                              '${totals?.tripCount ?? 0}',
                              '${totals?.openHaulCount ?? 0} нээлттэй ачилт',
                            ),
                            _stat(
                              'Техник / ажилтан',
                              '${totals?.equipmentCount ?? 0} / ${totals?.employeeCount ?? 0}',
                              null,
                            ),
                            const SizedBox(height: 20),
                            TextField(
                              onChanged: (value) => setState(() => _search = value),
                              textInputAction: TextInputAction.search,
                              style: appInputTextStyle,
                              decoration: appInputDecoration(
                                hint: 'Төсөл хайх…',
                                prefixIcon: const Icon(Icons.search, size: 22),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (final item in const [
                                  ('all', 'Бүгд'),
                                  ('long', 'Урт'),
                                  ('short', 'Богино'),
                                  ('combined', 'Хосолсон'),
                                  ('overdue', 'Хугацаа хэтэрсэн'),
                                ])
                                  OpsFilterChip(
                                    label: item.$2,
                                    selected: _filter == item.$1,
                                    onTap:
                                        () => setState(() => _filter = item.$1),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (_visible.isEmpty)
                              const OpsEmpty(title: 'Төсөл олдсонгүй')
                            else
                              ..._visible.map(_boardCard),
                          ],
                        ),
                      ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressBox(OpsBoardTotals? totals) {
    final pct = totals?.progressPercent ?? 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
      decoration: BoxDecoration(
        color: AppTheme.tint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Нийт гүйцэтгэл',
            style: GoogleFonts.onest(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.text,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${pct.toStringAsFixed(1)}%',
            style: GoogleFonts.onest(
              fontSize: 36,
              fontWeight: FontWeight.w800,
              color: AppTheme.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            '${formatTonnes(totals?.measuredVolume)} / ${formatTonnes(totals?.contractedVolume)}',
            style: GoogleFonts.onest(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppTheme.text,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _boxMetric('Ачсан', formatTonnes(totals?.loadedVolume)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _boxMetric(
                  'Буулгасан',
                  formatTonnes(totals?.unloadedVolume),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _boxMetric(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.onest(fontSize: 14, color: AppTheme.muted),
        ),
        Text(
          value,
          style: GoogleFonts.onest(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: AppTheme.text,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _stat(
    String title,
    String value,
    String? description, {
    bool danger = false,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: opsListCardDecoration(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.text,
                  ),
                ),
                if (description != null)
                  Text(description, style: opsListMetaStyle()),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: GoogleFonts.onest(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: danger ? AppTheme.danger : AppTheme.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _boardCard(OpsBoardItem row) {
    final overdue = isOverdue(row.endDate);
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProjectDetailScreen(projectId: row.id),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: opsListCardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TypeBadge(type: row.type),
                if (overdue) TypeBadge(type: row.type, overdue: true),
                Text(
                  row.contractNo,
                  style: GoogleFonts.onest(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    row.name,
                    style: GoogleFonts.onest(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: (row.progressPercent / 100).clamp(0, 1),
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              color: AppTheme.accent,
              backgroundColor: AppTheme.segmentBg,
            ),
            const SizedBox(height: 6),
            Text(
              '${row.progressPercent.toStringAsFixed(1)}% · ${formatTonnes(row.measuredVolume)} / ${formatTonnes(row.contractedVolume)}',
              style: GoogleFonts.onest(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Рейс ${row.tripCount} · нээлттэй ${row.openHaulCount} · техник ${row.equipmentCount}',
              style: opsListMetaStyle(),
            ),
          ],
        ),
      ),
    );
  }
}
