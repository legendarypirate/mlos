import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/custom_date_time_picker.dart';
import 'package:skyradio/widgets/confirm_dialog.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';
import 'package:skyradio/widgets/status_text.dart';

import '../data/personal_notes_models.dart';
import '../data/personal_notes_repository.dart';

class PersonalNotesScreen extends StatefulWidget {
  const PersonalNotesScreen({
    super.key,
    this.repository = const PersonalNotesRepository(),
  });

  final PersonalNotesRepository repository;

  @override
  State<PersonalNotesScreen> createState() => _PersonalNotesScreenState();
}

class _PersonalNotesScreenState extends State<PersonalNotesScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  DateTime? _deadline;
  bool _loading = false;
  bool _listLoading = false;
  bool _authed = false;
  List<PersonalNoteItem> _notes = [];

  static final _displayFmt = DateFormat('yyyy/MM/dd HH:mm');

  PersonalNotesRepository get _repo => widget.repository;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    final hasSession = token != null && token.isNotEmpty;
    setState(() => _authed = hasSession);
    if (hasSession) _loadNotes();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    if (!mounted) return;
    setState(() => _listLoading = true);
    try {
      final list = await _repo.fetchMine();
      if (!mounted) return;
      setState(() => _notes = list);
    } catch (e) {
      debugPrint('Personal notes list error: $e');
    } finally {
      if (mounted) setState(() => _listLoading = false);
    }
  }

  Future<void> _pickDeadline() async {
    final picked = await showCustomDateTimePicker(
      context: context,
      title: 'Хугацаа',
      initial: _deadline ?? DateTime.now().add(const Duration(hours: 1)),
      minDate: DateTime.now().subtract(const Duration(minutes: 5)),
      maxDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked == null || !mounted) return;
    setState(() => _deadline = picked);
  }

  Future<void> _submit() async {
    if (!_authed) {
      showAppSnack(context, 'Хэрэглэгчийн мэдээлэл олдсонгүй', error: true);
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);
    final result = await _repo.create(
      PersonalNoteCreatePayload(
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        deadlineAt: _deadline,
      ),
    );
    if (!mounted) return;
    setState(() => _loading = false);

    showAppSnack(context, result.message, ok: result.ok, error: !result.ok);
    if (!result.ok) return;

    _titleController.clear();
    _bodyController.clear();
    setState(() => _deadline = null);
    await _loadNotes();
  }

  Future<void> _delete(PersonalNoteItem note) async {
    final ok = await confirmDanger(
      context,
      title: 'Устгах уу?',
      text: note.title,
      confirm: 'Устгах',
      cancel: 'Болих',
    );
    if (!ok || !mounted) return;
    final result = await _repo.delete(note.id);
    if (!mounted) return;
    showAppSnack(context, result.message, ok: result.ok, error: !result.ok);
    if (result.ok) await _loadNotes();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'Тэмдэглэл', showBack: true),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadNotes,
                color: AppTheme.accent,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                  children: [
                    _buildForm(),
                    const SizedBox(height: 28),
                    const SectionTitle('Миний тэмдэглэл'),
                    const SizedBox(height: 4),
                    if (_listLoading)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: CircularProgressIndicator(color: AppTheme.accent),
                        ),
                      )
                    else if (_notes.isEmpty)
                      const EmptyState(
                        icon: Icons.sticky_note_2_outlined,
                        title: 'Тэмдэглэл байхгүй байна',
                      )
                    else
                      ..._notes.map(_buildNoteRow),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomActionBar(
        child: MainButton(
          label: 'Хадгалах',
          loading: _loading,
          onPressed: _loading ? null : _submit,
        ),
      ),
    );
  }

  Widget _buildForm() {
    // A Column inside the ListView: the fields stay alive (and keep their
    // text) while the list below scrolls.
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Шинэ тэмдэглэл'),
          const SizedBox(height: 4),
          Text(
            'Хугацаа сонговол тухайн цагт мэдэгдэл ирнэ',
            style: GoogleFonts.onest(fontSize: 14, height: 19 / 14, color: AppTheme.muted),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _titleController,
            style: appInputTextStyle,
            decoration: appInputDecoration(hint: 'Гарчиг'),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Гарчиг оруулна уу' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _bodyController,
            maxLines: 3,
            style: appInputTextStyle,
            decoration: appInputDecoration(hint: 'Дэлгэрэнгүй (сонголттой)'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PickerField(
                  value: _deadline == null ? null : _displayFmt.format(_deadline!),
                  hint: 'Хугацаа (сонголттой)',
                  icon: Icons.alarm_outlined,
                  onTap: _pickDeadline,
                ),
              ),
              if (_deadline != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Арилгах',
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  onPressed: () => setState(() => _deadline = null),
                  icon: Icon(Icons.close_rounded, color: AppTheme.text),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildNoteRow(PersonalNoteItem note) {
    final deadline = note.deadlineDate;
    final past = note.isPastDeadline;
    return Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              note.hasDeadline ? Icons.alarm_outlined : Icons.sticky_note_2_outlined,
              color: AppTheme.accent,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.title,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 22 / 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text,
                  ),
                ),
                if (note.body != null && note.body!.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    note.body!,
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      height: 20 / 14,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
                if (deadline != null) ...[
                  const SizedBox(height: 4),
                  StatusText(
                    past
                        ? 'Хугацаа өнгөрсөн · ${_displayFmt.format(deadline.toLocal())}'
                        : 'Хугацаа · ${_displayFmt.format(deadline.toLocal())}',
                    tone: past ? StatusTone.warning : StatusTone.muted,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Устгах',
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            onPressed: () => _delete(note),
            icon: Icon(Icons.delete_outline, color: AppTheme.muted, size: 22),
          ),
        ],
      ),
    );
  }
}
