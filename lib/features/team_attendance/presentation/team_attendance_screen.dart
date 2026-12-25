import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/main_button.dart';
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
      showAppSnack(context, result.error ?? 'Алдаа гарлаа', error: true);
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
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
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: PickerField(
                value: DateFormat('yyyy-MM-dd').format(_selectedDate),
                hint: '',
                icon: Icons.calendar_today_outlined,
                onTap: _pickDate,
              ),
            ),
            if (_loading)
              Expanded(child: Center(child: CircularProgressIndicator(color: AppTheme.accent)))
            else if (_error != null)
              Expanded(child: ErrorRetry(message: _error!, onRetry: _load))
            else if (!canManage || members.isEmpty)
              const Expanded(
                child: Center(
                  child: EmptyState(
                    icon: Icons.groups_outlined,
                    title: 'Таны хэлтэс болон удирдлагад ажилтан олдсонгүй.',
                  ),
                ),
              )
            else if (_selectedDepartmentKey == null)
              Expanded(
                child: RefreshIndicator(
                  color: AppTheme.accent,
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
                  color: AppTheme.accent,
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    itemCount: visibleMembers.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '${visibleMembers.length} ажилтан',
                            style: GoogleFonts.onest(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.muted,
                            ),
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
