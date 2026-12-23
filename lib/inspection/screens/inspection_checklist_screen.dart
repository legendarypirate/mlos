import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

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
              title: Text(
                'Дуусаагүй зүйлс байна',
                style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
              ),
              content: Text(
                '$pending шалгуур хариулаагүй байна. Тэгсэн ч дүгнэлт рүү орох уу?',
                style: GoogleFonts.nunito(),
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
    final progress = _session.progress(_cats);
    final answered = _session.answeredCount(_cats);
    final total = _session.totalCount(_cats);
    final defects = _session.defectCount(_cats);

    return PopScope(
      onPopInvokedWithResult: (_, __) {
        _store.flush();
      },
      child: Scaffold(
        backgroundColor: AppTheme.screenBg,
        body: SafeArea(
          child: Column(
          children: [
            _Bar(
              title: _session.tractorPlate,
              subtitle: [
                _session.kind.labelMn,
                if (_session.makeModelLabel.isNotEmpty) _session.makeModelLabel,
                if (_session.trailersLabel.isNotEmpty)
                  'Чиргүүл: ${_session.trailersLabel}',
              ].join(' · '),
              onBack: _flushAndClose,
            ),
            _ProgressHeader(
              progress: progress,
              answered: answered,
              total: total,
              defects: defects,
              fuel: _session.fuelPercent,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                children: [
                  for (final section in ChecklistSection.values) ...[
                    if (_cats.any((c) => c.section == section)) ...[
                      _SectionHeader(
                        section: section,
                        plate: switch (section) {
                          ChecklistSection.vehicle => _session.tractorPlate,
                          ChecklistSection.trailer1 => _session.trailer1Plate,
                          ChecklistSection.trailer2 => _session.trailer2Plate,
                          ChecklistSection.common => '',
                        },
                      ),
                      ..._cats.where((c) => c.section == section).map((cat) {
                        final visibleCount = _session.visibleItems(cat).length;
                        final done = _session.categoryAnswered(cat);
                        final def = _session.categoryDefects(cat);
                        final complete = _session.categoryDone(cat);
                        final index =
                            _cats.indexWhere((c) => c.id == cat.id) + 1;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _CategoryCard(
                            index: index,
                            category: cat,
                            total: visibleCount,
                            answered: done,
                            defects: def,
                            complete: complete,
                            onTap: () => _openCategory(cat),
                            onQuickOk: () => _markAllOkInCategory(cat),
                          ),
                        );
                      }),
                      const SizedBox(height: 8),
                    ],
                  ],
                  HandoverVideoCard(
                    videoUrl: _session.videoUrl,
                    onChanged: (url) {
                      setState(() => _session.videoUrl = url);
                      _persist(immediate: true);
                    },
                  ),
                ],
              ),
            ),
          ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
            child: SizedBox(
              height: 42,
              child: FilledButton(
                onPressed: _goSummary,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.neon,
                  foregroundColor: AppTheme.onNeon,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Дүгнэлт · баталгаажуулах',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onBack;

  const _Bar({
    required this.title,
    required this.subtitle,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.cardBg,
      padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(
              Icons.arrow_back_ios_new,
              size: 18,
              color: AppTheme.darkText,
            ),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  title,
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.neon,
                  ),
                ),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.mutedText,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final ChecklistSection section;
  final String plate;

  const _SectionHeader({required this.section, required this.plate});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 10),
      child: Row(
        children: [
          Icon(section.icon, size: 18, color: AppTheme.neon),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              plate.isEmpty ? section.labelMn : '${section.labelMn} · $plate',
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: AppTheme.darkText,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '✓ Хэвийн',
              style: GoogleFonts.nunito(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: const Color(0xFF2E7D32),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF9A825).withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(
              '– Гэмтэл',
              style: GoogleFonts.nunito(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: const Color(0xFFC4562A),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  final double progress;
  final int answered;
  final int total;
  final int defects;
  final double fuel;

  const _ProgressHeader({
    required this.progress,
    required this.answered,
    required this.total,
    required this.defects,
    required this.fuel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        border: Border(bottom: BorderSide(color: AppTheme.borderColor)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    backgroundColor: AppTheme.borderColor,
                    color: AppTheme.neon,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${(progress * 100).round()}%',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                  color: AppTheme.darkText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat(label: 'Шалгасан', value: '$answered/$total'),
              _Stat(
                label: 'Гэмтэл',
                value: '$defects',
                accent: defects > 0 ? const Color(0xFFC4562A) : null,
              ),
              _Stat(label: 'Түлш', value: '${fuel.round()}%'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final Color? accent;

  const _Stat({required this.label, required this.value, this.accent});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: accent ?? AppTheme.darkText,
            ),
          ),
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final int index;
  final ChecklistCategoryDef category;
  final int total;
  final int answered;
  final int defects;
  final bool complete;
  final VoidCallback onTap;
  final VoidCallback onQuickOk;

  const _CategoryCard({
    required this.index,
    required this.category,
    required this.total,
    required this.answered,
    required this.defects,
    required this.complete,
    required this.onTap,
    required this.onQuickOk,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : answered / total;

    return Material(
      color: AppTheme.cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  complete
                      ? AppTheme.neon.withValues(alpha: 0.45)
                      : AppTheme.borderColor,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.neon.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(category.icon, color: AppTheme.neon, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '$index.',
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.mutedText,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            category.title,
                            style: GoogleFonts.nunito(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkText,
                            ),
                          ),
                        ),
                        if (complete)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                            color: AppTheme.neon,
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      category.subtitle,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppTheme.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 4,
                        backgroundColor: AppTheme.borderColor,
                        color:
                            defects > 0
                                ? const Color(0xFFE07A3D)
                                : AppTheme.neon,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          '$answered/$total',
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.mutedText,
                          ),
                        ),
                        if (defects > 0) ...[
                          const SizedBox(width: 8),
                          Text(
                            '$defects гэмтэл',
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFC4562A),
                            ),
                          ),
                        ],
                        const Spacer(),
                        if (total == 0)
                          Text(
                            'Хоосон',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.mutedText,
                            ),
                          )
                        else if (!complete)
                          GestureDetector(
                            onTap: onQuickOk,
                            child: Text(
                              'Бүгд OK',
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.neon,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: AppTheme.mutedText),
            ],
          ),
        ),
      ),
    );
  }
}
