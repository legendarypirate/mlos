import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';

import '../data/coal_checklist.dart';
import '../handover_history.dart';
import '../inspection_api.dart';
import '../models/inspection_models.dart';
import '../store/inspection_store.dart';
import 'inspection_setup_screen.dart';
import 'inspection_checklist_screen.dart';
import 'inspection_summary_screen.dart';

class InspectionHubScreen extends StatefulWidget {
  const InspectionHubScreen({
    super.key,
    this.showBack = false,
    this.startNewOnOpen = false,
  });

  /// Opened from Модуль: show a back button in the header.
  final bool showBack;

  /// Start the new handover flow right away (Модуль → Шинэ хүлээлцэх).
  final bool startNewOnOpen;

  @override
  State<InspectionHubScreen> createState() => _InspectionHubScreenState();
}

class _InspectionHubScreenState extends State<InspectionHubScreen> {
  final _store = InspectionStore();
  List<InspectionSession> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
    if (widget.startNewOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _startNew();
      });
    }
  }

  Future<void> _reload() async {
    setState(() => _loading = true);

    final local = await _store.loadAll();
    final drafts = local.where((e) => !e.isComplete).toList();

    // Drop legacy on-device «completed» rows — history comes from DB.
    for (final done in local.where((e) => e.isComplete)) {
      await _store.remove(done.id);
    }

    final rows = await InspectionApi.listHandovers();
    final done = rows.map(sessionFromHandoverSummary).toList();

    if (!mounted) return;
    setState(() {
      _items = [...drafts, ...done];
      _loading = false;
    });
  }

  Future<void> _startNew() async {
    final session = InspectionSession(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
    );
    final setup = await Navigator.push<InspectionSession>(
      context,
      MaterialPageRoute(
        builder: (_) => InspectionSetupScreen(session: session),
      ),
    );
    if (setup == null || !mounted) return;
    await _store.save(setup);
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InspectionChecklistScreen(session: setup),
      ),
    );
    _reload();
  }

  Future<void> _open(InspectionSession s) async {
    if (s.isComplete) {
      InspectionSession? detail = s;
      final fromServer = await InspectionApi.getHandover(s.id);
      if (fromServer != null) {
        detail = sessionFromHandoverDetail(fromServer) ?? s;
      }
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              InspectionSummaryScreen(session: detail!, readOnly: true),
        ),
      );
    } else {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => InspectionChecklistScreen(session: s),
        ),
      );
    }
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final drafts = _items.where((e) => !e.isComplete).toList();
    final done = _items.where((e) => e.isComplete).toList();
    final given = done
        .where((e) => e.involvement != HandoverInvolvement.received)
        .toList();
    final received = done
        .where((e) => e.involvement == HandoverInvolvement.received)
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            _Header(showBack: widget.showBack),
            Expanded(
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                        color: AppTheme.neon,
                        onRefresh: _reload,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                          children: [
                            const _HeroBanner(),
                            const SizedBox(height: 20),
                            if (drafts.isNotEmpty) ...[
                              _SectionLabel('Үргэлжлүүлэх (${drafts.length})'),
                              const SizedBox(height: 10),
                              ...drafts.map(
                                (s) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _SessionCard(
                                    session: s,
                                    cats: activeChecklistFor(s),
                                    onTap: () => _open(s),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (done.isEmpty && drafts.isEmpty)
                              const _EmptyState()
                            else ...[
                              _SectionLabel(
                                given.isEmpty
                                    ? 'Хүлээлгэж өгсөн'
                                    : 'Хүлээлгэж өгсөн (${given.length})',
                              ),
                              const SizedBox(height: 10),
                              if (given.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 18),
                                  child: Text(
                                    'Хүлээлгэж өгсөн түүх байхгүй',
                                    style: GoogleFonts.onest(
                                      color: AppTheme.mutedText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                )
                              else
                                ...given.map(
                                  (s) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _SessionCard(
                                      session: s,
                                      cats: activeChecklistFor(s),
                                      onTap: () => _open(s),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 8),
                              _SectionLabel(
                                received.isEmpty
                                    ? 'Хүлээж авсан'
                                    : 'Хүлээж авсан (${received.length})',
                              ),
                              const SizedBox(height: 10),
                              if (received.isEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    'Хүлээж авсан түүх байхгүй',
                                    style: GoogleFonts.onest(
                                      color: AppTheme.mutedText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                )
                              else
                                ...received.map(
                                  (s) => Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: _SessionCard(
                                      session: s,
                                      cats: activeChecklistFor(s),
                                      onTap: () => _open(s),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: FilledButton(
            onPressed: _startNew,
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.neon,
              foregroundColor: AppTheme.onNeon,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.fact_check_rounded, size: 22),
                const SizedBox(width: 10),
                Text(
                  'Шинэ хүлээлцэх эхлүүлэх',
                  style: GoogleFonts.onest(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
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

class _Header extends StatelessWidget {
  const _Header({this.showBack = false});

  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(
                Icons.arrow_back_ios_new,
                color: AppTheme.darkText,
                size: 18,
              ),
            )
          else
            const SizedBox(width: 48),
          Expanded(
            child: Text(
              'Хүлээлцэх / шалгалт',
              textAlign: TextAlign.center,
              style: GoogleFonts.onest(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.neon,
              ),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors:
              AppTheme.isDark
                  ? const [
                    Color(0xFF1A2420),
                    Color(0xFF0F1714),
                    Color(0xFF1C2A22),
                  ]
                  : const [
                    Color(0xFFE8F5F1),
                    Color(0xFFD4EDE6),
                    Color(0xFFEAF2F7),
                  ],
        ),
        border: Border.all(color: AppTheme.neon.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.neon.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.local_shipping_rounded,
                  color: AppTheme.neon,
                  size: 26,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Нүүрс тээвэр',
                      style: GoogleFonts.onest(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                        color: AppTheme.neon,
                      ),
                    ),
                    Text(
                      'Техник хүлээлцэх',
                      style: GoogleFonts.onest(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                        color: AppTheme.darkText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Толгой, чиргүүл, 5th wheel, тоормос, дугуй, гэрэл, кабель, аюулгүй байдал — бүгдийг нэг урсгалаар.',
            style: GoogleFonts.onest(
              fontSize: 13.5,
              height: 1.45,
              color: AppTheme.mutedText,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: const [
              _Chip(label: '13 ангилал'),
              _Chip(label: '80+ шалгуур'),
              _Chip(label: 'Гэмтэл тэмдэглэл'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  const _Chip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.cardBg.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Text(
        label,
        style: GoogleFonts.onest(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppTheme.darkText,
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: GoogleFonts.onest(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
        color: AppTheme.mutedText,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.assignment_outlined,
            size: 48,
            color: AppTheme.mutedText.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 12),
          Text(
            'Одоогоор хүлээлцэх байхгүй',
            style: GoogleFonts.onest(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.darkText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Ээлж эхлэхээс өмнө техник шалгаад\nхамт ажиллагчдаа хүлээлгэнэ үү.',
            textAlign: TextAlign.center,
            style: GoogleFonts.onest(
              fontSize: 13,
              height: 1.4,
              color: AppTheme.mutedText,
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  final InspectionSession session;
  final List<ChecklistCategoryDef> cats;
  final VoidCallback onTap;

  const _SessionCard({
    required this.session,
    required this.cats,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final progress = session.progress(cats);
    final defects = session.defectCount(cats);
    final time = DateFormat('MM/dd HH:mm').format(session.startedAt);
    final plate =
        session.tractorPlate.isEmpty
            ? 'Дугаар оруулаагүй'
            : session.tractorPlate;
    final detail = [
      if (session.makeModelLabel.isNotEmpty) session.makeModelLabel,
      if (session.trailersLabel.isNotEmpty) 'Чиргүүл: ${session.trailersLabel}',
    ].join(' · ');
    final counterpart = session.involvement == HandoverInvolvement.received
        ? (session.driverName.isEmpty
            ? ''
            : 'Өгсөн: ${session.driverName}')
        : (session.receiverName.isEmpty
            ? ''
            : 'Авсан: ${session.receiverName}');
    final received = session.involvement == HandoverInvolvement.received;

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
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: session.isComplete ? 1 : progress,
                      strokeWidth: 4,
                      backgroundColor: AppTheme.borderColor,
                      color:
                          defects > 0 ? const Color(0xFFE07A3D) : AppTheme.neon,
                    ),
                    Icon(
                      session.isComplete
                          ? Icons.check_rounded
                          : session.kind.icon,
                      size: 18,
                      color: AppTheme.darkText,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plate,
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                    if (detail.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        detail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.onest(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.neon,
                        ),
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      '${session.kind.labelMn} · $time',
                      style: GoogleFonts.onest(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.mutedText,
                      ),
                    ),
                    if (counterpart.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        counterpart,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.onest(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkText,
                        ),
                      ),
                    ],
                    if (session.route.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        session.route,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.onest(
                          fontSize: 12,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          !session.isComplete
                              ? const Color(0xFFFFF3E0)
                              : received
                                  ? const Color(0xFF1565C0).withValues(alpha: 0.14)
                                  : AppTheme.neon.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      !session.isComplete
                          ? 'Ноорог'
                          : session.involvement.chipMn,
                      style: GoogleFonts.onest(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color:
                            !session.isComplete
                                ? const Color(0xFFB86A1A)
                                : received
                                    ? const Color(0xFF1565C0)
                                    : AppTheme.neon,
                      ),
                    ),
                  ),
                  if (defects > 0) ...[
                    const SizedBox(height: 6),
                    Text(
                      '$defects гэмтэл',
                      style: GoogleFonts.onest(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFC4562A),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
