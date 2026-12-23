import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';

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
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          backgroundColor: Colors.orange.shade800,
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
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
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
            style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
          ),
          backgroundColor: Colors.orange.shade900,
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
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700),
        ),
        backgroundColor: const Color(0xFF1B5E4A),
      ),
    );

    Navigator.of(context)
      ..pop()
      ..pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final defects = _defects;
    final answered = s.answeredCount(_cats);
    final total = s.totalCount(_cats);
    final locked = widget.readOnly || s.isComplete;

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppTheme.cardBg,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.arrow_back_ios_new,
                      size: 18,
                      color: AppTheme.darkText,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      locked ? 'Хүлээлцэх тайлан' : 'Дүгнэлт',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.neon,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  _VehicleHero(session: s),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _MiniStat(
                        label: 'Шалгасан',
                        value: '$answered/$total',
                        icon: Icons.checklist_rounded,
                      ),
                      const SizedBox(width: 10),
                      _MiniStat(
                        label: 'Гэмтэл',
                        value: '${defects.length}',
                        icon: Icons.report_problem_outlined,
                        warn: defects.isNotEmpty,
                      ),
                      const SizedBox(width: 10),
                      _MiniStat(
                        label: 'Түлш',
                        value: '${s.fuelPercent.round()}%',
                        icon: Icons.local_gas_station_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    defects.isEmpty ? 'Гэмтэл илрээгүй' : 'Илэрсэн гэмтэл',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.mutedText,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (defects.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.neon.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppTheme.neon.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.verified_rounded, color: AppTheme.neon),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Бүх шалгасан зүйлс хэвийн. Техник хүлээлгэхэд бэлэн.',
                              style: GoogleFonts.nunito(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.darkText,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...defects.map(
                      (d) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppTheme.cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFE07A3D)
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.category,
                                style: GoogleFonts.nunito(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFFC4562A),
                                ),
                              ),
                              Text(
                                d.title,
                                style: GoogleFonts.nunito(
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.darkText,
                                ),
                              ),
                              if (d.note.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  d.note,
                                  style: GoogleFonts.nunito(
                                    fontSize: 13,
                                    color: AppTheme.mutedText,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                  HandoverVideoCard(
                    videoUrl: s.videoUrl,
                    enabled: !locked,
                    onChanged: (url) => setState(() => s.videoUrl = url),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Ерөнхий тэмдэглэл',
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.mutedText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _note,
                    enabled: !locked,
                    maxLines: 3,
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w600,
                      color: AppTheme.darkText,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Нэмэлт мэдээлэл…',
                      hintStyle: GoogleFonts.nunito(color: AppTheme.mutedText),
                      filled: true,
                      fillColor: AppTheme.cardBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppTheme.borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: AppTheme.borderColor),
                      ),
                    ),
                  ),
                  if (!locked) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Баталгаажуулалт',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.mutedText,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _AckTile(
                      title: s.driverName.isEmpty
                          ? 'Өгч байгаа жолооч'
                          : s.driverName,
                      subtitle: 'Техник шалгаж, хүлээлгэнэ',
                      value: _driverAck,
                      onChanged: (v) => setState(() => _driverAck = v),
                    ),
                    const SizedBox(height: 8),
                    _AckTile(
                      title: s.receiverName.isEmpty
                          ? 'Хүлээн авч байгаа'
                          : s.receiverName,
                      subtitle: 'Техник хүлээн авч, хариуцна',
                      value: _receiverAck,
                      onChanged: (v) => setState(() => _receiverAck = v),
                    ),
                  ],
                  if (s.completedAt != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Дууссан: ${DateFormat('yyyy.MM.dd HH:mm').format(s.completedAt!)}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppTheme.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: locked
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  height: 52,
                  child: FilledButton(
                    onPressed: _saving ? null : _finish,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.neon,
                      foregroundColor: AppTheme.onNeon,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _saving
                        ? SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.onNeon,
                            ),
                          )
                        : Text(
                            'Хүлээлцэх баталгаажуулах',
                            style: GoogleFonts.nunito(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _DefectRow {
  final String category;
  final String title;
  final String note;
  _DefectRow(this.category, this.title, this.note);
}

class _VehicleHero extends StatelessWidget {
  final InspectionSession session;
  const _VehicleHero({required this.session});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: AppTheme.isDark
              ? const [Color(0xFF1A2420), Color(0xFF121A17)]
              : const [Color(0xFFE8F5F1), Color(0xFFDDE8F0)],
        ),
        border: Border.all(color: AppTheme.neon.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            session.kind.labelMn,
            style: GoogleFonts.nunito(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppTheme.neon,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            session.tractorPlate,
            style: GoogleFonts.nunito(
              fontSize: 26,
              fontWeight: FontWeight.w900,
              color: AppTheme.darkText,
            ),
          ),
          if (session.makeModelLabel.isNotEmpty)
            Text(
              session.makeModelLabel,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.neon,
              ),
            ),
          if (session.chassisNumber.isNotEmpty ||
              session.odometerKm.isNotEmpty ||
              session.manufactureYear.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (session.chassisNumber.isNotEmpty)
                  'Арал: ${session.chassisNumber}',
                if (session.odometerKm.isNotEmpty) '${session.odometerKm} км',
                if (session.manufactureYear.isNotEmpty)
                  'Он: ${session.manufactureYear}',
              ].join(' · '),
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedText,
              ),
            ),
          ],
          if (session.companyName.isNotEmpty)
            Text(
              session.companyName,
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedText,
              ),
            ),
          if (session.trailer1Plate.isNotEmpty)
            Text(
              [
                'Чиргүүл 1: ${session.trailer1Plate}',
                if (session.trailer1Customs.isNotEmpty)
                  'Гааль ${session.trailer1Customs}',
                if (session.trailer1Chassis.isNotEmpty)
                  'Арал ${session.trailer1Chassis}',
                if (session.trailer1Year.isNotEmpty)
                  session.trailer1Year,
              ].join(' · '),
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.mutedText,
              ),
            ),
          if (session.trailer2Plate.isNotEmpty)
            Text(
              [
                'Чиргүүл 2: ${session.trailer2Plate}',
                if (session.trailer2Customs.isNotEmpty)
                  'Гааль ${session.trailer2Customs}',
                if (session.trailer2Chassis.isNotEmpty)
                  'Арал ${session.trailer2Chassis}',
                if (session.trailer2Year.isNotEmpty)
                  session.trailer2Year,
              ].join(' · '),
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.mutedText,
              ),
            ),
          const SizedBox(height: 8),
          if (session.route.isNotEmpty)
            Row(
              children: [
                Icon(Icons.route_rounded, size: 16, color: AppTheme.mutedText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    session.route,
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ),
              ],
            ),
          if (session.driverName.isNotEmpty ||
              session.receiverName.isNotEmpty ||
              session.mechanicName.isNotEmpty ||
              session.managerName.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              [
                if (session.driverName.isNotEmpty)
                  session.driverPhone.isEmpty
                      ? 'Өгсөн: ${session.driverName}'
                      : 'Өгсөн: ${session.driverName} · ${session.driverPhone}',
                if (session.receiverName.isNotEmpty)
                  session.receiverPhone.isEmpty
                      ? 'Авсан: ${session.receiverName}'
                      : 'Авсан: ${session.receiverName} · ${session.receiverPhone}',
                if (session.mechanicName.isNotEmpty)
                  'Механик: ${session.mechanicName}',
                if (session.managerName.isNotEmpty)
                  'Менежер: ${session.managerName}',
              ].join('\n'),
              style: GoogleFonts.nunito(
                fontSize: 12,
                height: 1.45,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool warn;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
    this.warn = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = warn ? const Color(0xFFC4562A) : AppTheme.neon;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: c),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: warn ? c : AppTheme.darkText,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.nunito(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedText,
              ),
            ),
          ],
        ),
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
    return Material(
      color: AppTheme.cardBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: value ? AppTheme.neon : AppTheme.borderColor,
            ),
          ),
          child: Row(
            children: [
              Icon(
                value
                    ? Icons.check_box_rounded
                    : Icons.check_box_outline_blank_rounded,
                color: value ? AppTheme.neon : AppTheme.mutedText,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
