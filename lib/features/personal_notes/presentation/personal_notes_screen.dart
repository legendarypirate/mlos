import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/custom_date_time_picker.dart';
import 'package:skyradio/widgets/screen_header.dart';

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
      title: 'ХУГАЦАА',
      initial: _deadline ?? DateTime.now().add(const Duration(hours: 1)),
      minDate: DateTime.now().subtract(const Duration(minutes: 5)),
      maxDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked == null || !mounted) return;
    setState(() => _deadline = picked);
  }

  Future<void> _submit() async {
    if (!_authed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Хэрэглэгчийн мэдээлэл олдсонгүй'),
          backgroundColor: Colors.red,
        ),
      );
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

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.ok ? Colors.green : Colors.red,
      ),
    );
    if (!result.ok) return;

    _titleController.clear();
    _bodyController.clear();
    setState(() => _deadline = null);
    await _loadNotes();
  }

  Future<void> _delete(PersonalNoteItem note) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Устгах уу?'),
        content: Text(note.title),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Болих')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Устгах')),
        ],
      ),
    );
    if (ok != true) return;
    final result = await _repo.delete(note.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result.message),
        backgroundColor: result.ok ? Colors.green : Colors.red,
      ),
    );
    if (result.ok) await _loadNotes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Тэмдэглэл', showBack: true),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadNotes,
                color: AppTheme.neon,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  children: [
                    _buildFormCard(),
                    const SizedBox(height: 16),
                    Text(
                      'Миний тэмдэглэл',
                      style: GoogleFonts.nunito(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.darkText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_listLoading)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: CircularProgressIndicator(color: AppTheme.neon)),
                      )
                    else if (_notes.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: AppTheme.cardDecoration(radius: 14),
                        child: Column(
                          children: [
                            Icon(Icons.sticky_note_2_outlined, size: 40, color: AppTheme.mutedText),
                            const SizedBox(height: 8),
                            Text(
                              'Тэмдэглэл байхгүй байна',
                              style: GoogleFonts.nunito(color: AppTheme.mutedText),
                            ),
                          ],
                        ),
                      )
                    else
                      ..._notes.map(_buildNoteCard),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(radius: 14),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Шинэ тэмдэглэл', style: AppTheme.cardTitle),
            const SizedBox(height: 4),
            Text(
              'Хугацаа сонговол тухайн цагт мэдэгдэл ирнэ',
              style: GoogleFonts.nunito(fontSize: 12, color: AppTheme.mutedText),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _titleController,
              decoration: AppTheme.inputDecoration(hint: 'Гарчиг'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Гарчиг оруулна уу' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _bodyController,
              maxLines: 3,
              decoration: AppTheme.inputDecoration(hint: 'Дэлгэрэнгүй (сонголттой)'),
            ),
            const SizedBox(height: 10),
            InkWell(
              onTap: _pickDeadline,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.borderColor),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.alarm_outlined, size: 18, color: AppTheme.primaryTeal),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _deadline == null
                            ? 'Хугацаа (сонголттой)'
                            : _displayFmt.format(_deadline!),
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: _deadline == null ? AppTheme.mutedText : AppTheme.darkText,
                        ),
                      ),
                    ),
                    if (_deadline != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => setState(() => _deadline = null),
                        icon: const Icon(Icons.close, size: 18),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: AppTheme.primaryButtonStyle,
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Хадгалах'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoteCard(PersonalNoteItem note) {
    final deadline = note.deadlineDate;
    final past = note.isPastDeadline;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: AppTheme.cardDecoration(radius: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.lightTeal,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              note.hasDeadline ? Icons.alarm_outlined : Icons.sticky_note_2_outlined,
              color: AppTheme.primaryTeal,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.title,
                  style: GoogleFonts.nunito(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkText,
                  ),
                ),
                if (note.body != null && note.body!.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    note.body!,
                    style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText),
                  ),
                ],
                if (deadline != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    past
                        ? 'Хугацаа өнгөрсөн · ${_displayFmt.format(deadline.toLocal())}'
                        : 'Хугацаа · ${_displayFmt.format(deadline.toLocal())}',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: past ? Colors.orange.shade700 : AppTheme.primaryTeal,
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: () => _delete(note),
            icon: Icon(Icons.delete_outline, color: AppTheme.mutedText, size: 20),
          ),
        ],
      ),
    );
  }
}
