import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/hero_header.dart';
import 'package:skyradio/widgets/license_plate.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/segmented_tabs.dart';

import '../data/coal_checklist.dart';
import '../inspection_api.dart';
import '../models/inspection_models.dart';
import '../store/inspection_store.dart';
import '../widgets/handover_video_card.dart';
import 'inspection_category_screen.dart';
import 'inspection_summary_screen.dart';

class InspectionChecklistScreen extends StatefulWidget {
  final InspectionSession session;

  const InspectionChecklistScreen({super.key, required this.session});

  @override
  State<InspectionChecklistScreen> createState() =>
      _InspectionChecklistScreenState();
}

class _InspectionChecklistScreenState extends State<InspectionChecklistScreen> {
  final _store = InspectionStore();
  late InspectionSession _session;

  /// Selected segment; falls back to the first section that has categories.
  ChecklistSection? _section;
  List<ChecklistCategoryDef> get _cats => activeChecklistFor(
    _session,
    _session.checklistReferenceImages,
    _session.checklistReferenceComments,
  );

  @override
  void initState() {
    super.initState();
    _session = widget.session;
    _refreshReferenceMeta();
  }

  @override
  void dispose() {
    _store.dispose();
    super.dispose();
  }

  Future<void> _persist({bool immediate = false}) {
    if (immediate) {
      return _store.save(_session);
    }
    _store.saveDebounced(_session);
    return Future.value();
  }

  Future<void> _refreshReferenceMeta() async {
    final equipmentId = _session.tractorEquipmentId.trim();
    if (equipmentId.isEmpty) return;
    try {
      final meta = await InspectionApi.checklistReferenceMeta(equipmentId);
      if (!mounted) return;
      final changed =
          meta.images.toString() != _session.checklistReferenceImages.toString() ||
          meta.comments.toString() !=
              _session.checklistReferenceComments.toString();
      setState(() {
        _session.checklistReferenceImages = meta.images;
        _session.checklistReferenceComments = meta.comments;
      });
      if (changed) {
        await _persist();
      }
    } catch (_) {
      // Keep previously cached reference meta if refresh fails.
    }
  }

  Future<void> _flushAndClose() async {
    await _store.flush();
    if (!mounted) return;
    Navigator.pop(context);
  }

  Future<void> _openCategory(ChecklistCategoryDef cat) async {
    _refreshReferenceMeta();
    final fresh = _cats.firstWhere((c) => c.id == cat.id, orElse: () => cat);
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder:
            (_) => InspectionCategoryScreen(
              session: _session,
              category: fresh,
              onChanged: () async {
                await _persist();
              },
            ),
      ),
    );
    await _store.flush();
    if (mounted) setState(() {});
  }

  Future<void> _goSummary() async {
    final pending = _session.totalCount(_cats) - _session.answeredCount(_cats);
    if (pending > 0) {
      final go = await showDialog<bool>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                'Дуусаагүй зүйлс байна',
                style: GoogleFonts.onest(fontWeight: FontWeight.w800),
              ),
              content: Text(
                '$pending шалгуур хариулаагүй байна. Тэгсэн ч дүгнэлт рүү орох уу?',
                style: GoogleFonts.onest(),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Буцах'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Үргэлжлүүлэх'),
                ),
              ],
            ),
      );
      if (go != true) return;
    }
    await _store.flush();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InspectionSummaryScreen(session: _session),
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _markAllOkInCategory(ChecklistCategoryDef cat) async {
    for (final item in _session.visibleItems(cat)) {
      final r = _session.resultFor(item.id);
      if (r.status == CheckStatus.pending) {
        r.status = CheckStatus.ok;
      }
    }
    await _persist(immediate: true);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final cats = _cats;
    final progress = _session.progress(cats);
    final answered = _session.answeredCount(cats);
    final total = _session.totalCount(cats);
    final defects = _session.defectCount(cats);
    final sections =
        ChecklistSection.values
            .where((s) => cats.any((c) => c.section == s))
            .toList();
    final section =
        sections.contains(_section)
            ? _section
            : (sections.isEmpty ? null : sections.first);

    return PopScope(
      onPopInvokedWithResult: (_, __) {
        _store.flush();
      },
      child: Scaffold(
        backgroundColor: AppTheme.screenBg,
        body: Column(
          children: [
            _Header(
              session: _session,
              progress: progress,
              answered: answered,
              total: total,
              defects: defects,
              onBack: _flushAndClose,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                children: [
                  HandoverVideoCard(
                    videoUrl: _session.videoUrl,
                    onChanged: (url) {
                      setState(() => _session.videoUrl = url);
                      _persist(immediate: true);
                    },
                  ),
                  if (sections.length > 1) ...[
                    const SizedBox(height: 12),
                    SegmentedTabs<ChecklistSection>(
                      segments: [for (final s in sections) (s, s.labelMn)],
                      selected: section!,
                      onChanged: (v) => setState(() => _section = v),
                    ),
                  ],
                  const SizedBox(height: 4),
                  ...cats.where((c) => c.section == section).map((cat) {
                    return _CategoryRow(
                      title: _rowTitle(cat),
                      total: _session.visibleItems(cat).length,
                      answered: _session.categoryAnswered(cat),
                      defects: _session.categoryDefects(cat),
                      complete: _session.categoryDone(cat),
                      onTap: () => _openCategory(cat),
                      onQuickOk: () => _markAllOkInCategory(cat),
                    );
                  }),
                ],
              ),
            ),
          ],
        ),
        bottomNavigationBar: BottomActionBar(
          child: MainButton(
            label: 'Дүгнэлт, баталгаажуулах',
            onPressed: _goSummary,
          ),
        ),
      ),
    );
  }

  /// Trailer categories are named "Чиргүүл 1 · 1. ..."; inside the
  /// "Чиргүүл 1" segment the prefix is dropped.
  String _rowTitle(ChecklistCategoryDef cat) {
    final prefix = '${cat.section.labelMn} · ';
    return cat.title.startsWith(prefix)
        ? cat.title.substring(prefix.length)
        : cat.title;
  }
}

class _Header extends StatelessWidget {
  final InspectionSession session;
  final double progress;
  final int answered;
  final int total;
  final int defects;
  final VoidCallback onBack;

  const _Header({
    required this.session,
    required this.progress,
    required this.answered,
    required this.total,
    required this.defects,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final details = [
      session.kind.labelMn,
      if (session.makeModelLabel.isNotEmpty) session.makeModelLabel,
      if (session.trailersLabel.isNotEmpty) 'чиргүүл ${session.trailersLabel}',
    ].join(', ');
    return HeroHeader(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              HeroCircleButton.back(onPressed: onBack),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (session.tractorPlate.isNotEmpty)
                      LicensePlate(session.tractorPlate)
                    else
                      const SizedBox(height: 4),
                    const SizedBox(height: 6),
                    Text(
                      details,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        height: 19 / 14,
                        color: AppTheme.heroMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$answered',
                        style: GoogleFonts.onest(
                          fontSize: 34,
                          height: 38 / 34,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                      TextSpan(
                        text: ' / $total шалгасан',
                        style: GoogleFonts.onest(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.heroMuted,
                        ),
                      ),
                    ],
                  ),
                  style: TextStyle(
                    color: AppTheme.heroInk,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  '$defects гэмтэл, түлш ${session.fuelPercent.round()}%',
                  textAlign: TextAlign.right,
                  style: GoogleFonts.onest(
                    fontSize: 15,
                    height: 21 / 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.heroInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Semantics(
            label: '${(progress * 100).round()}%',
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                backgroundColor: AppTheme.heroDeep,
                color: AppTheme.heroInk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final String title;
  final int total;
  final int answered;
  final int defects;
  final bool complete;
  final VoidCallback onTap;
  final VoidCallback onQuickOk;

  const _CategoryRow({
    required this.title,
    required this.total,
    required this.answered,
    required this.defects,
    required this.complete,
    required this.onTap,
    required this.onQuickOk,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final bad = defects > 0;
    final done = complete && total > 0;
    final sub = bad ? '$answered/$total, $defects гэмтэл' : '$answered/$total';
    return Container(
      constraints: const BoxConstraints(minHeight: 62),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    _StateCircle(bad: bad, done: done),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: GoogleFonts.onest(
                              fontSize: 16,
                              height: 21 / 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.text,
                            ),
                          ),
                          Text(
                            sub,
                            style: GoogleFonts.onest(
                              fontSize: 14,
                              height: 19 / 14,
                              fontWeight: bad ? FontWeight.w600 : null,
                              color: bad ? AppTheme.defect : AppTheme.muted,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (total == 0)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                'Хоосон',
                style: GoogleFonts.onest(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.muted,
                ),
              ),
            )
          else if (!complete)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: TextButton(
                onPressed: onQuickOk,
                style: TextButton.styleFrom(
                  backgroundColor: AppTheme.segmentBg,
                  foregroundColor: AppTheme.ok,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Бүгд OK',
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Done: neutral ok check. Problem found: defect "!". Otherwise an empty ring.
class _StateCircle extends StatelessWidget {
  final bool bad;
  final bool done;

  const _StateCircle({required this.bad, required this.done});

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final fill = bad ? AppTheme.defectFill : (done ? AppTheme.okFill : null);
    final fg = bad ? AppTheme.onDefect : AppTheme.onOk;
    final ring = bad ? AppTheme.defectFill : (done ? AppTheme.okFillBorder : null);
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: Border.all(
          color: ring ?? AppTheme.controlBorder.withValues(alpha: 0.6),
          width: 2,
        ),
      ),
      child:
          bad
              ? Icon(Icons.priority_high_rounded, size: 18, color: fg)
              : done
              ? Icon(Icons.check_rounded, size: 18, color: fg)
              : null,
    );
  }
}
