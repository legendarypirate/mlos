import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/hero_header.dart';
import 'package:skyradio/widgets/license_plate.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/main_button.dart';

import '../data/coal_checklist.dart';
import '../inspection_api.dart';
import '../models/inspection_models.dart';
import '../store/inspection_store.dart';
import '../widgets/handover_video_card.dart';

class InspectionSummaryScreen extends StatefulWidget {
  final InspectionSession session;
  final bool readOnly;

  const InspectionSummaryScreen({
    super.key,
    required this.session,
    this.readOnly = false,
  });

  @override
  State<InspectionSummaryScreen> createState() =>
      _InspectionSummaryScreenState();
}

class _InspectionSummaryScreenState extends State<InspectionSummaryScreen> {
  final _store = InspectionStore();
  late final List<ChecklistCategoryDef> _cats = activeChecklistFor(
    widget.session,
  );
  late final TextEditingController _note;
  bool _driverAck = false;
  bool _receiverAck = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _note = TextEditingController(text: widget.session.generalNote);
    if (widget.readOnly || widget.session.isComplete) {
      _driverAck = true;
      _receiverAck = true;
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  List<_DefectRow> get _defects {
    final list = <_DefectRow>[];
    for (final cat in _cats) {
      for (final item in cat.items) {
        final r = widget.session.resultFor(item.id);
        if (r.status == CheckStatus.defect) {
          list.add(_DefectRow(cat.title, item.title, r.note));
        }
      }
    }
    return list;
  }

  Future<void> _finish() async {
    if (widget.readOnly || widget.session.isComplete) {
      Navigator.pop(context);
      return;
    }
    if (widget.session.videoUrl.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Хүлээлцэх бичлэг оруулна уу',
            style: GoogleFonts.onest(fontWeight: FontWeight.w700),
          ),
          backgroundColor: AppTheme.warningSnack,
        ),
      );
      return;
    }
    if (!_driverAck || !_receiverAck) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Хоёр тал баталгаажуулсны дараа илгээнэ'),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    final completedAt = DateTime.now();
    widget.session
      ..generalNote = _note.text.trim()
      ..completedAt = completedAt;

    if (widget.session.tractorEquipmentId.isEmpty) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Техник сонгоно уу',
            style: GoogleFonts.onest(fontWeight: FontWeight.w700),
          ),
        ),
      );
      return;
    }

    final localDraftId = widget.session.id;
    final serverId = await InspectionApi.submitHandover(
      equipmentId: widget.session.tractorEquipmentId,
      kind: widget.session.kind.name,
      comment: widget.session.comment,
      completedAtIso: completedAt.toIso8601String(),
      payload: widget.session.toJson(),
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (serverId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Серверт хадгалахад алдаа гарлаа. Дахин оролдоно уу.',
            style: GoogleFonts.onest(fontWeight: FontWeight.w700),
          ),
          backgroundColor: AppTheme.warningSnack,
        ),
      );
      return;
    }

    widget.session.completedAt = completedAt;
    await _store.remove(localDraftId);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Хүлээлцэх амжилттай бүртгэгдлээ',
          style: GoogleFonts.onest(fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppTheme.snackSuccess,
      ),
    );

    Navigator.of(context)
      ..pop()
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final s = widget.session;
    final defects = _defects;
    final answered = s.answeredCount(_cats);
    final total = s.totalCount(_cats);
    final locked = widget.readOnly || s.isComplete;
    final ready = _driverAck && _receiverAck;

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: Column(
        children: [
          _VehicleHero(
            session: s,
            title: locked ? 'Хүлээлцэх тайлан' : 'Дүгнэлт',
            onBack: () => Navigator.pop(context),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              children: [
                _Block(
                  top: 0,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _MiniStat(label: 'Шалгасан', value: '$answered/$total'),
                      _MiniStat(
                        label: 'Гэмтэл',
                        value: '${defects.length}',
                        warn: defects.isNotEmpty,
                      ),
                      _MiniStat(
                        label: 'Түлш',
                        value: '${s.fuelPercent.round()}%',
                      ),
                    ],
                  ),
                ),
                _Block(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SectionTitle(
                        defects.isEmpty ? 'Гэмтэл илрээгүй' : 'Илэрсэн гэмтэл',
                      ),
                      const SizedBox(height: 12),
                      if (defects.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            // All good: neutral box, never the red tint.
                            color: AppTheme.segmentBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.verified_rounded,
                                color: AppTheme.ok,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Бүх шалгасан зүйлс хэвийн. Техник хүлээлгэхэд бэлэн.',
                                  style: GoogleFonts.onest(
                                    fontSize: 15,
                                    height: 21 / 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        for (var i = 0; i < defects.length; i++)
                          _DefectItem(
                            row: defects[i],
                            last: i == defects.length - 1,
                          ),
                    ],
                  ),
                ),
                if (_infoRows(s).isNotEmpty)
                  _Block(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionTitle('Мэдээлэл'),
                        const SizedBox(height: 4),
                        for (final (label, value) in _infoRows(s))
                          _InfoRow(label: label, value: value),
                      ],
                    ),
                  ),
                _Block(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionTitle('Хүлээлцэх бичлэг'),
                      const SizedBox(height: 12),
                      HandoverVideoCard(
                        videoUrl: s.videoUrl,
                        enabled: !locked,
                        showTitle: false,
                        onChanged: (url) => setState(() => s.videoUrl = url),
                      ),
                    ],
                  ),
                ),
                _Block(
                  divider: !locked,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SectionTitle('Ерөнхий тэмдэглэл'),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _note,
                        enabled: !locked,
                        maxLines: 3,
                        minLines: 3,
                        style: appInputTextStyle,
                        decoration: appInputDecoration(
                          hint: 'Нэмэлт мэдээлэл…',
                        ),
                      ),
                    ],
                  ),
                ),
                if (!locked)
                  _Block(
                    divider: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SectionTitle('Баталгаажуулалт'),
                        const SizedBox(height: 10),
                        _AckTile(
                          title: s.driverName.isEmpty
                              ? 'Өгч байгаа жолооч'
                              : s.driverName,
                          subtitle: 'Техник шалгаж, хүлээлгэнэ',
                          value: _driverAck,
                          onChanged: (v) => setState(() => _driverAck = v),
                        ),
                        const SizedBox(height: 10),
                        _AckTile(
                          title: s.receiverName.isEmpty
                              ? 'Хүлээн авч байгаа'
                              : s.receiverName,
                          subtitle: 'Техник хүлээн авч, хариуцна',
                          value: _receiverAck,
                          onChanged: (v) => setState(() => _receiverAck = v),
                        ),
                      ],
                    ),
                  ),
                if (s.completedAt != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    'Дууссан: ${DateFormat('yyyy.MM.dd HH:mm').format(s.completedAt!)}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      color: AppTheme.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: locked
          ? null
          : BottomActionBar(
              // Grey until both sides confirm, but still tappable: _finish()
              // shows the video / confirmation messages in the same order.
              child: MainButton(
                label: ready
                    ? 'Хүлээлцэх баталгаажуулах'
                    : 'Хоёр тал баталгаажуулна уу',
                muted: !ready,
                loading: _saving,
                onPressed: _finish,
              ),
            ),
    );
  }

  /// Every field the old hero card showed, skipping the empty ones.
  List<(String, String)> _infoRows(InspectionSession s) {
    String person(String name, String phone) =>
        phone.isEmpty ? name : '$name, $phone';
    String trailer(String plate, String customs, String chassis, String year) =>
        [
          plate,
          if (customs.isNotEmpty) 'Гааль $customs',
          if (chassis.isNotEmpty) 'Арал $chassis',
          if (year.isNotEmpty) year,
        ].join(', ');
    return [
      if (s.route.isNotEmpty) ('Чиглэл', s.route),
      if (s.driverName.isNotEmpty)
        ('Өгсөн', person(s.driverName, s.driverPhone)),
      if (s.receiverName.isNotEmpty)
        ('Авсан', person(s.receiverName, s.receiverPhone)),
      if (s.mechanicName.isNotEmpty) ('Механик', s.mechanicName),
      if (s.managerName.isNotEmpty) ('Менежер', s.managerName),
      if (s.chassisNumber.isNotEmpty) ('Арал №', s.chassisNumber),
      if (s.manufactureYear.isNotEmpty) ('Он', s.manufactureYear),
      if (s.companyName.isNotEmpty) ('Байгууллага', s.companyName),
      if (s.trailer1Plate.isNotEmpty)
        (
          'Чиргүүл 1',
          trailer(
            s.trailer1Plate,
            s.trailer1Customs,
            s.trailer1Chassis,
            s.trailer1Year,
          ),
        ),
      if (s.trailer2Plate.isNotEmpty)
        (
          'Чиргүүл 2',
          trailer(
            s.trailer2Plate,
            s.trailer2Customs,
            s.trailer2Chassis,
            s.trailer2Year,
          ),
        ),
    ];
  }
}

class _DefectRow {
  final String category;
  final String title;
  final String note;
  _DefectRow(this.category, this.title, this.note);
}

/// Section of the report with a 1px line under it.
class _Block extends StatelessWidget {
  final Widget child;
  final double top;
  final bool divider;

  const _Block({required this.child, this.top = 18, this.divider = true});

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Container(
      padding: EdgeInsets.only(top: top, bottom: 18),
      decoration:
          divider
              ? BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.line)),
              )
              : null,
      child: child,
    );
  }
}

/// Header: back, title, the plate and the vehicle line.
class _VehicleHero extends StatelessWidget {
  final InspectionSession session;
  final String title;
  final VoidCallback onBack;

  const _VehicleHero({
    required this.session,
    required this.title,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final line1 = [
      session.kind.labelMn,
      if (session.makeModelLabel.isNotEmpty) session.makeModelLabel,
    ].join(', ');
    final line2 = [
      if (session.odometerKm.isNotEmpty) '${session.odometerKm} км',
      if (session.trailersLabel.isNotEmpty) 'чиргүүл ${session.trailersLabel}',
    ].join(', ');
    return HeroHeader(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HeroCircleButton.back(onPressed: onBack),
              const SizedBox(width: 14),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: GoogleFonts.onest(
                      fontSize: 22,
                      height: 28 / 22,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.heroInk,
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (session.tractorPlate.isNotEmpty) ...[
            const SizedBox(height: 20),
            LicensePlate(session.tractorPlate, size: PlateSize.xlarge),
          ],
          const SizedBox(height: 12),
          Text(
            line1,
            style: GoogleFonts.onest(
              fontSize: 16,
              height: 22 / 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.heroInk,
            ),
          ),
          if (line2.isNotEmpty)
            Text(
              line2,
              style: GoogleFonts.onest(
                fontSize: 14,
                height: 20 / 14,
                color: AppTheme.heroMuted,
              ),
            ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final bool warn;

  const _MiniStat({required this.label, required this.value, this.warn = false});

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.onest(
                fontSize: 26,
                height: 32 / 26,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: warn ? AppTheme.defect : AppTheme.text,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          Text(
            label,
            style: GoogleFonts.onest(
              fontSize: 14,
              height: 19 / 14,
              color: AppTheme.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _DefectItem extends StatelessWidget {
  final _DefectRow row;
  final bool last;

  const _DefectItem({required this.row, required this.last});

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration:
          last
              ? null
              : BoxDecoration(
                border: Border(bottom: BorderSide(color: AppTheme.line)),
              ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(
              color: AppTheme.defectFill,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.priority_high_rounded,
              size: 18,
              color: AppTheme.onDefect,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.title,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text,
                  ),
                ),
                if (row.note.isNotEmpty)
                  Text(
                    row.note,
                    style: GoogleFonts.onest(
                      fontSize: 15,
                      height: 21 / 15,
                      color: AppTheme.text,
                    ),
                  ),
                Text(
                  row.category,
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    height: 19 / 14,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final style = GoogleFonts.onest(fontSize: 15, height: 21 / 15);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: style.copyWith(color: AppTheme.muted)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: style.copyWith(
                fontWeight: FontWeight.w600,
                color: AppTheme.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AckTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _AckTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Semantics(
      checked: value,
      child: Material(
        color: value ? AppTheme.tint : AppTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: value ? AppTheme.accent : AppTheme.line,
            width: 2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onChanged(!value),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: value ? AppTheme.accentFill : AppTheme.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: value ? AppTheme.accentFill : AppTheme.controlBorder,
                        width: 2,
                      ),
                    ),
                    child:
                        value
                            ? Icon(
                              Icons.check_rounded,
                              size: 20,
                              color: AppTheme.onAccent,
                            )
                            : null,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: GoogleFonts.onest(
                            fontSize: 17,
                            height: 23 / 17,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.text,
                          ),
                        ),
                        Text(
                          subtitle,
                          style: GoogleFonts.onest(
                            fontSize: 14,
                            height: 19 / 14,
                            color: AppTheme.muted,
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
      ),
    );
  }
}
