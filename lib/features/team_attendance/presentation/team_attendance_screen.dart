import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../../../shared/department_groups.dart';
import '../data/team_attendance_models.dart';
import '../data/team_attendance_repository.dart';
import 'widgets/team_member_tile.dart';

class TeamAttendanceScreen extends StatefulWidget {
  const TeamAttendanceScreen({
    super.key,
    this.repository = const TeamAttendanceRepository(),
  });

  final TeamAttendanceRepository repository;

  @override
  State<TeamAttendanceScreen> createState() => _TeamAttendanceScreenState();
}

class _TeamAttendanceScreenState extends State<TeamAttendanceScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _loading = false;
  String? _error;
  TeamAttendanceDay? _day;
  final Set<String> _savingIds = {};
  String? _selectedDepartmentKey;
  String? _selectedDepartmentLabel;

  TeamAttendanceRepository get _repo => widget.repository;

  String get _workDateStr => DateFormat('yyyy-MM-dd').format(_selectedDate);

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
    final result = await _repo.fetchDay(_workDateStr);
    if (!mounted) return;
    setState(() {
      _day = result.day;
      _error = result.error;
      _loading = false;
      if (_selectedDepartmentKey != null) {
        final slices = buildDepartmentSlices<TeamAttendanceMember>(
          items: _day?.members ?? const [],
          departmentId: (m) => m.departmentId,
          departmentName: (m) => m.departmentName,
        );
        if (!slices.any((s) => s.key == _selectedDepartmentKey)) {
          _selectedDepartmentKey = null;
          _selectedDepartmentLabel = null;
        }
      }
    });
  }

  void _handleBack() {
    if (_selectedDepartmentKey != null) {
      setState(() {
        _selectedDepartmentKey = null;
        _selectedDepartmentLabel = null;
      });
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDate = picked);
    await _load();
  }

  Future<void> _toggleMember(TeamAttendanceMember member, bool present) async {
    setState(() => _savingIds.add(member.id));
    final result = await _repo.setPresent(
      employeeId: member.id,
      workDate: _workDateStr,
      present: present,
    );
    if (!mounted) return;
    setState(() => _savingIds.remove(member.id));
    if (!result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Алдаа гарлаа'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final members = _day?.members ?? [];
    final canManage = _day?.canManage ?? false;
    final departmentSlices = buildDepartmentSlices<TeamAttendanceMember>(
      items: members,
      departmentId: (m) => m.departmentId,
      departmentName: (m) => m.departmentName,
    );
    final visibleMembers = _selectedDepartmentKey == null
        ? const <TeamAttendanceMember>[]
        : filterItemsByDepartmentKey<TeamAttendanceMember>(
            items: members,
            departmentKey: _selectedDepartmentKey!,
            departmentId: (m) => m.departmentId,
          );

    return PopScope(
      canPop: _selectedDepartmentKey == null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ScreenHeader(
              title: _selectedDepartmentLabel ?? 'Ирц бүртгэх',
              showBack: true,
              onBack: _handleBack,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: AppTheme.cardDecoration(),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, color: AppTheme.neon, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          DateFormat('yyyy-MM-dd').format(_selectedDate),
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkText,
                          ),
                        ),
                      ),
                      Icon(Icons.chevron_right, color: AppTheme.mutedText),
                    ],
                  ),
                ),
              ),
            ),
            if (_loading)
              const Expanded(child: Center(child: CircularProgressIndicator(color: AppTheme.neon)))
            else if (_error != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.nunito(color: AppTheme.mutedText),
                    ),
                  ),
                ),
              )
            else if (!canManage || members.isEmpty)
              Expanded(
                child: Center(
                  child: Text(
                    'Таны хэлтэс болон удирдлагад ажилтан олдсонгүй.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(color: AppTheme.mutedText),
                  ),
                ),
              )
            else if (_selectedDepartmentKey == null)
              Expanded(
                child: RefreshIndicator(
                  color: AppTheme.neon,
                  onRefresh: _load,
                  child: DepartmentPickerList(
                    slices: departmentSlices,
                    onSelect: (slice) {
                      setState(() {
                        _selectedDepartmentKey = slice.key;
                        _selectedDepartmentLabel = slice.name;
                      });
                    },
                  ),
                ),
              )
            else
              Expanded(
                child: RefreshIndicator(
                  color: AppTheme.neon,
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: visibleMembers.length + 1,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Text(
                          '${visibleMembers.length} ажилтан',
                          style: GoogleFonts.nunito(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.neon,
                          ),
                        );
                      }
                      final member = visibleMembers[index - 1];
                      final saving = _savingIds.contains(member.id);
                      return TeamMemberTile(
                        member: member,
                        enabled: !saving,
                        onPresentChanged: (v) => _toggleMember(member, v),
                      );
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
    );
  }
}
