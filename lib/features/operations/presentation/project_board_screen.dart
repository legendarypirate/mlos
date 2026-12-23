import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/utils/api_error_message.dart';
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
    final totals = _data?.totals;
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'САМБАР', showBack: true),
            Expanded(
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                      ? OpsError(message: _error!, onRetry: _load)
                      : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          children: [
                            Text(
                              'Бүх төслийн тоо, гүйцэтгэл, тээврийн статистик.',
                              style: GoogleFonts.nunito(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.mutedText,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _stat(
                                  'Төсөл',
                                  '${totals?.projectCount ?? 0}',
                                  '${totals?.longCount ?? 0} урт · ${totals?.shortCount ?? 0} богино · ${totals?.combinedCount ?? 0} хосолсон',
                                ),
                                _stat(
                                  'Хугацаа хэтэрсэн',
                                  '${totals?.overdueCount ?? 0}',
                                  null,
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
                              ],
                            ),
                            const SizedBox(height: 12),
                            _stat(
                              'Нийт гүйцэтгэл',
                              '${(totals?.progressPercent ?? 0).toStringAsFixed(1)}%',
                              '${formatTonnes(totals?.measuredVolume)} / ${formatTonnes(totals?.contractedVolume)}',
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: OpsMetric(
                                    label: 'Ачсан',
                                    value: formatTonnes(totals?.loadedVolume),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: OpsMetric(
                                    label: 'Буулгасан',
                                    value: formatTonnes(totals?.unloadedVolume),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              onChanged: (value) => setState(() => _search = value),
                              decoration: InputDecoration(
                                hintText: 'Төсөл хайх…',
                                prefixIcon: const Icon(Icons.search, size: 20),
                                filled: true,
                                fillColor: AppTheme.cardBg,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              children: [
                                for (final item in const [
                                  ('all', 'Бүгд'),
                                  ('long', 'Урт'),
                                  ('short', 'Богино'),
                                  ('combined', 'Хосолсон'),
                                  ('overdue', 'Хугацаа хэтэрсэн'),
                                ])
                                  ChoiceChip(
                                    label: Text(item.$2),
                                    selected: _filter == item.$1,
                                    onSelected:
                                        (_) => setState(() => _filter = item.$1),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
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

  Widget _stat(String title, String value, String? description) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.mutedText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
          if (description != null)
            Text(
              description,
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedText,
              ),
            ),
        ],
      ),
    );
  }

  Widget _boardCard(OpsBoardItem row) {
    final overdue = isOverdue(row.endDate);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ProjectDetailScreen(projectId: row.id),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  children: [
                    TypeBadge(type: row.type),
                    if (overdue) TypeBadge(type: row.type, overdue: true),
                    Text(
                      row.contractNo,
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  row.name,
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkText,
                  ),
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: (row.progressPercent / 100).clamp(0, 1),
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                  color: AppTheme.neon,
                  backgroundColor: AppTheme.neon.withValues(alpha: 0.12),
                ),
                const SizedBox(height: 6),
                Text(
                  '${row.progressPercent.toStringAsFixed(1)}% · ${formatTonnes(row.measuredVolume)} / ${formatTonnes(row.contractedVolume)}',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.mutedText,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Рейс ${row.tripCount} · нээлттэй ${row.openHaulCount} · техник ${row.equipmentCount}',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
