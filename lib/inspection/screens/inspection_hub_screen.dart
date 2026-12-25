import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/theme/theme_provider.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/license_plate.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';
import 'package:skyradio/widgets/segmented_tabs.dart';
import 'package:skyradio/widgets/status_text.dart';

import '../data/coal_checklist.dart';
import '../handover_history.dart';
import '../inspection_api.dart';
import '../models/inspection_models.dart';
import '../store/inspection_store.dart';
import 'inspection_setup_screen.dart';
import 'inspection_checklist_screen.dart';
import 'inspection_summary_screen.dart';

class InspectionHubScreen extends StatefulWidget {
  const InspectionHubScreen({super.key});

  @override
  State<InspectionHubScreen> createState() => InspectionHubScreenState();
}

class InspectionHubScreenState extends State<InspectionHubScreen> {
  final _store = InspectionStore();
  List<InspectionSession> _items = [];
  bool _loading = true;

  /// Өгсөн / Авсан segment. Until the user picks one, it opens on Авсан when
  /// Өгсөн is empty and Авсан is not.
  HandoverInvolvement? _pickedTab;

  @override
  void initState() {
    super.initState();
    _reload();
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

  /// Starts the new handover flow, the same as the button at the bottom.
  /// Модуль → Шинэ хүлээлцэх calls this on the Хүлээлцэх tab's hub, so there
  /// is only ever one hub (and one InspectionStore cache).
  Future<void> startNew() => _startNew();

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
    AppTheme.watch(context);
    final drafts = _items.where((e) => !e.isComplete).toList();
    final done = _items.where((e) => e.isComplete).toList();
    final given = done
        .where((e) => e.involvement != HandoverInvolvement.received)
        .toList();
    final received = done
        .where((e) => e.involvement == HandoverInvolvement.received)
        .toList();
    final tab =
        _pickedTab ??
        (given.isEmpty && received.isNotEmpty
            ? HandoverInvolvement.received
            : HandoverInvolvement.given);
    final rows = tab == HandoverInvolvement.received ? received : given;

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      // The tab keeps this State across theme switches (GlobalKey in Home), so
      // re-create the const children to pick up the new colors.
      body: KeyedSubtree(
        key: ValueKey(themeProvider.mode),
        child: Column(
          children: [
            const ScreenHeader(title: 'Хүлээлцэх', showBell: false),
            Expanded(
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : RefreshIndicator(
                        color: AppTheme.accent,
                        onRefresh: _reload,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                          children: [
                            if (drafts.isNotEmpty) ...[
                              _SectionLabel('Үргэлжлүүлэх (${drafts.length})'),
                              const SizedBox(height: 10),
                              ...drafts.map(
                                (s) => Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _DraftCard(
                                    session: s,
                                    cats: activeChecklistFor(s),
                                    onTap: () => _open(s),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                            if (done.isEmpty && drafts.isEmpty)
                              const EmptyState(
                                icon: Icons.assignment_outlined,
                                title: 'Одоогоор хүлээлцэх байхгүй',
                                text:
                                    'Ээлж эхлэхээс өмнө техник шалгаад\nхамт ажиллагчдаа хүлээлгэнэ үү.',
                              )
                            else ...[
                              SegmentedTabs<HandoverInvolvement>(
                                segments: [
                                  (
                                    HandoverInvolvement.given,
                                    given.isEmpty
                                        ? 'Өгсөн'
                                        : 'Өгсөн (${given.length})',
                                  ),
                                  (
                                    HandoverInvolvement.received,
                                    received.isEmpty
                                        ? 'Авсан'
                                        : 'Авсан (${received.length})',
                                  ),
                                ],
                                selected: tab,
                                onChanged:
                                    (v) => setState(() => _pickedTab = v),
                              ),
                              const SizedBox(height: 4),
                              if (rows.isEmpty)
                                EmptyState(
                                  icon: Icons.history_rounded,
                                  title:
                                      tab == HandoverInvolvement.received
                                          ? 'Хүлээж авсан түүх байхгүй'
                                          : 'Хүлээлгэж өгсөн түүх байхгүй',
                                )
                              else
                                ...rows.map(
                                  (s) => _HistoryRow(
                                    session: s,
                                    cats: activeChecklistFor(s),
                                    onTap: () => _open(s),
                                  ),
                                ),
                            ],
                          ],
                        ),
                      ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: MainButton(
                label: 'Шинэ хүлээлцэх эхлүүлэх',
                icon: Icons.add_rounded,
                onPressed: _startNew,
              ),
            ),
          ],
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
    AppTheme.watch(context);
    return Text(
      text,
      style: GoogleFonts.onest(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.muted,
      ),
    );
  }
}

String _plateOrHint(InspectionSession s) =>
    s.tractorPlate.isEmpty ? 'Дугаар оруулаагүй' : s.tractorPlate;

/// Unfinished handover: plate, Ноорог, kind, start time, trailers, progress.
class _DraftCard extends StatelessWidget {
  final InspectionSession session;
  final List<ChecklistCategoryDef> cats;
  final VoidCallback onTap;

  const _DraftCard({
    required this.session,
    required this.cats,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final answered = session.answeredCount(cats);
    final total = session.totalCount(cats);
    final defects = session.defectCount(cats);
    final time = DateFormat('MM/dd HH:mm').format(session.startedAt);
    final detail = [
      session.kind.labelMn,
      time,
      if (session.trailersLabel.isNotEmpty) 'чиргүүл ${session.trailersLabel}',
      if (defects > 0) '$defects гэмтэл',
      if (session.makeModelLabel.isNotEmpty) session.makeModelLabel,
      if (session.route.trim().isNotEmpty) session.route.trim(),
    ].join(', ');

    return Material(
      color: AppTheme.tint,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child:
                          session.tractorPlate.isEmpty
                              ? Text(
                                _plateOrHint(session),
                                style: GoogleFonts.onest(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.text,
                                ),
                              )
                              : LicensePlate(session.tractorPlate),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const StatusText('Ноорог', tone: StatusTone.warning),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                detail,
                style: GoogleFonts.onest(
                  fontSize: 14,
                  height: 20 / 14,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: session.progress(cats),
                        minHeight: 8,
                        backgroundColor: AppTheme.trackOnTint,
                        color: AppTheme.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$answered/$total',
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.text,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Finished handover: plate, defects, counterpart, kind and time.
class _HistoryRow extends StatelessWidget {
  final InspectionSession session;
  final List<ChecklistCategoryDef> cats;
  final VoidCallback onTap;

  const _HistoryRow({
    required this.session,
    required this.cats,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final time = DateFormat('MM/dd HH:mm').format(session.startedAt);
    final counterpart = session.involvement == HandoverInvolvement.received
        ? (session.driverName.isEmpty ? '' : 'Өгсөн: ${session.driverName}')
        : (session.receiverName.isEmpty
            ? ''
            : 'Авсан: ${session.receiverName}');
    // The list API sends summaries without item results: only say
    // "Гэмтэлгүй" when the results are actually here.
    final known = session.results.isNotEmpty;
    final defects = session.defectCount(cats);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppTheme.line)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _plateOrHint(session),
                          style: GoogleFonts.onest(
                            fontSize: 18,
                            height: 24 / 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            color: AppTheme.text,
                          ),
                        ),
                      ),
                      if (defects > 0 || known) ...[
                        const SizedBox(width: 8),
                        defects > 0
                            ? StatusText(
                              '$defects гэмтэл',
                              tone: StatusTone.defect,
                            )
                            : const StatusText(
                              'Гэмтэлгүй',
                              tone: StatusTone.ok,
                            ),
                      ],
                    ],
                  ),
                  if (counterpart.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      counterpart,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.onest(
                        fontSize: 15,
                        height: 21 / 15,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.text,
                      ),
                    ),
                  ],
                  Text(
                    [
                      session.kind.labelMn,
                      time,
                      if (session.makeModelLabel.isNotEmpty)
                        session.makeModelLabel,
                      if (session.trailersLabel.isNotEmpty)
                        'чиргүүл ${session.trailersLabel}',
                      if (session.route.trim().isNotEmpty) session.route.trim(),
                    ].join(', '),
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      height: 20 / 14,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(Icons.chevron_right_rounded, color: AppTheme.muted, size: 22),
          ],
        ),
      ),
    );
  }
}
