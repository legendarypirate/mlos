import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skyradio/color/color.dart';

import '../../services/cloudinary_upload.dart';
import '../../utils/api_error_message.dart';
import '../models/inspection_models.dart';

class InspectionCategoryScreen extends StatefulWidget {
  final InspectionSession session;
  final ChecklistCategoryDef category;
  final VoidCallback onChanged;

  const InspectionCategoryScreen({
    super.key,
    required this.session,
    required this.category,
    required this.onChanged,
  });

  @override
  State<InspectionCategoryScreen> createState() =>
      _InspectionCategoryScreenState();
}

class _InspectionCategoryScreenState extends State<InspectionCategoryScreen> {
  InspectionSession get _s => widget.session;
  ChecklistCategoryDef get _cat => widget.category;
  List<ChecklistItemDef> get _items => _s.visibleItems(_cat);
  String? _uploadingId;

  void _snack(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.nunito(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1F2937),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  void _setStatus(String itemId, CheckStatus status) {
    setState(() {
      _s.resultFor(itemId).status = status;
    });
    widget.onChanged();
  }

  void _setNote(String itemId, String note) {
    _s.resultFor(itemId).note = note;
    widget.onChanged();
  }

  Future<void> _previewImage(String title, String imageUrl) async {
    if (imageUrl.trim().isEmpty) return;
    await showDialog<void>(
      context: context,
      builder:
          (ctx) => Dialog(
            insetPadding: const EdgeInsets.all(16),
            backgroundColor: AppTheme.cardBg,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder:
                          (_, __, ___) => Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              'Зургийг нээж чадсангүй',
                              style: GoogleFonts.nunito(
                                color: AppTheme.mutedText,
                              ),
                            ),
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }

  Future<void> _chooseImageSource(ChecklistItemDef item) async {
    if (_uploadingId != null) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppTheme.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder:
          (ctx) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.borderColor,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Зураг оруулах',
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: Icon(Icons.photo_camera_outlined, color: AppTheme.neon),
                    title: Text(
                      'Камер',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
                    ),
                    onTap: () => Navigator.pop(ctx, ImageSource.camera),
                  ),
                  ListTile(
                    leading: Icon(Icons.photo_library_outlined, color: AppTheme.neon),
                    title: Text(
                      'Галерей',
                      style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
                    ),
                    onTap: () => Navigator.pop(ctx, ImageSource.gallery),
                  ),
                ],
              ),
            ),
          ),
    );
    if (source == null || !mounted) return;
    await _attachImage(item, source);
  }

  Future<void> _attachImage(ChecklistItemDef item, ImageSource source) async {
    if (_uploadingId != null) return;
    final picked = await ImagePicker().pickImage(
      source: source,
      preferredCameraDevice: CameraDevice.rear,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingId = item.id);
    try {
      final url = await CloudinaryUpload.uploadImage(
        filePath: picked.path,
        folder: 'equipment',
      );
      if (!mounted) return;
      setState(() {
        _s.resultFor(item.id).imageUrl = url;
        _uploadingId = null;
      });
      widget.onChanged();
    } catch (e) {
      if (!mounted) return;
      setState(() => _uploadingId = null);
      _snack(
        e is ApiException ? e.message : 'Зураг байршуулахад алдаа гарлаа',
      );
    }
  }

  void _removeImage(ChecklistItemDef item) {
    setState(() {
      _s.resultFor(item.id).imageUrl = '';
    });
    widget.onChanged();
  }

  Future<void> _editComment(ChecklistItemDef item) async {
    final result = _s.resultFor(item.id);
    final adminComment = item.referenceComment?.trim() ?? '';
    final controller = TextEditingController(text: result.note);

    final saved = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            backgroundColor: AppTheme.cardBg,
            title: Text(
              item.title,
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (adminComment.isNotEmpty) ...[
                    Text(
                      'Админ тайлбар',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.mutedText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      adminComment,
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.darkText,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextField(
                    controller: controller,
                    maxLines: 3,
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.darkText,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Тайлбар',
                      hintText: 'Нэмэлт тайлбар бичих…',
                      hintStyle: GoogleFonts.nunito(color: AppTheme.mutedText),
                      filled: true,
                      fillColor: AppTheme.screenBg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Болих'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Хадгалах'),
              ),
            ],
          ),
    );

    final text = controller.text.trim();
    controller.dispose();
    if (saved == true) {
      setState(() => _setNote(item.id, text));
    }
  }

  void _markAllOk() {
    setState(() {
      for (final item in _items) {
        final r = _s.resultFor(item.id);
        if (r.status == CheckStatus.pending) r.status = CheckStatus.ok;
      }
    });
    widget.onChanged();
  }

  Future<void> _removeItem(ChecklistItemDef item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(
              'Шалгуурыг хасах уу?',
              style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
            ),
            content: Text(
              '"${item.title}" энэ хүлээлцэхээс хасагдана. Шинэ хүлээлцэх дээр дахин харагдана.',
              style: GoogleFonts.nunito(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Болих'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Хасах'),
              ),
            ],
          ),
    );
    if (confirmed != true) return;

    setState(() {
      _s.hideItem(item.id);
    });
    widget.onChanged();
  }

  Future<void> _addCustomItem() async {
    var title = '';
    var hint = '';

    final created = await showDialog<ChecklistItemDef>(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (context, setModalState) => AlertDialog(
                  scrollable: true,
                  title: Text(
                    'Custom checklist нэмэх',
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        onChanged: (value) {
                          setModalState(() => title = value);
                        },
                        decoration: const InputDecoration(
                          labelText: 'Гарчиг',
                          hintText: 'Жишээ: Нэмэлт камер шалгах',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        onChanged: (value) => hint = value,
                        decoration: const InputDecoration(
                          labelText: 'Тайлбар',
                          hintText: 'Сонголтоор',
                        ),
                      ),
                    ],
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('Болих'),
                    ),
                    FilledButton(
                      onPressed:
                          title.trim().isEmpty
                              ? null
                              : () {
                                Navigator.pop(
                                  ctx,
                                  ChecklistItemDef(
                                    id:
                                        'custom_${DateTime.now().microsecondsSinceEpoch}',
                                    title: title.trim(),
                                    hint:
                                        hint.trim().isEmpty
                                            ? null
                                            : hint.trim(),
                                  ),
                                );
                              },
                      child: const Text('Нэмэх'),
                    ),
                  ],
                ),
          ),
    );

    if (created == null) return;

    setState(() {
      _s.addCustomItem(_cat.id, created);
    });
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final answered = _s.categoryAnswered(_cat);
    final isFuel = _cat.id == 'v_fuel';
    final items = _items;

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppTheme.cardBg,
              padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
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
                    child: Column(
                      children: [
                        Text(
                          _cat.title,
                          style: GoogleFonts.nunito(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.neon,
                          ),
                        ),
                        Text(
                          '$answered/${items.length} · ${_cat.subtitle}',
                          style: GoogleFonts.nunito(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _markAllOk,
                    child: Text(
                      'Бүгд OK',
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.neon,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _addCustomItem,
                    tooltip: 'Custom checklist нэмэх',
                    icon: Icon(
                      Icons.add_circle_outline_rounded,
                      color: AppTheme.neon,
                    ),
                  ),
                ],
              ),
            ),
            if (isFuel)
              _FuelSlider(
                value: _s.fuelPercent,
                onChanged: (v) {
                  setState(() => _s.fuelPercent = v);
                  widget.onChanged();
                },
              ),
            Expanded(
              child:
                  items.isEmpty
                      ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Энэ ангиллын бүх шалгуурыг хассан байна.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.nunito(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.mutedText,
                            ),
                          ),
                        ),
                      )
                      : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final item = items[i];
                          final result = _s.resultFor(item.id);
                          return _ItemCard(
                            index: i + 1,
                            item: item,
                            result: result,
                            uploading: _uploadingId == item.id,
                            onStatus: (st) => _setStatus(item.id, st),
                            onNote: (n) => _setNote(item.id, n),
                            onImage: () => _chooseImageSource(item),
                            onComment: () => _editComment(item),
                            onViewPhoto: () {
                              final url = result.imageUrl.trim();
                              if (url.isEmpty) return;
                              _previewImage(item.title, url);
                            },
                            onRemovePhoto: () => _removeImage(item),
                            onViewSample: () {
                              final url = item.referenceImageUrl?.trim() ?? '';
                              if (url.isEmpty) return;
                              _previewImage(item.title, url);
                            },
                            onDelete: () => _removeItem(item),
                          );
                        },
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
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.neon,
                side: BorderSide(color: AppTheme.neon),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Ангилал хадгалах',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FuelSlider extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;

  const _FuelSlider({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_gas_station_rounded, color: AppTheme.neon),
              const SizedBox(width: 8),
              Text(
                'Түлшний хэмжээ',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkText,
                ),
              ),
              const Spacer(),
              Text(
                '${value.round()}%',
                style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.neon,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppTheme.neon,
              thumbColor: AppTheme.neon,
              inactiveTrackColor: AppTheme.borderColor,
              overlayColor: AppTheme.neon.withValues(alpha: 0.12),
            ),
            child: Slider(
              value: value,
              min: 0,
              max: 100,
              divisions: 20,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
  final int index;
  final ChecklistItemDef item;
  final ItemResult result;
  final bool uploading;
  final ValueChanged<CheckStatus> onStatus;
  final ValueChanged<String> onNote;
  final VoidCallback onImage;
  final VoidCallback onComment;
  final VoidCallback onViewPhoto;
  final VoidCallback onRemovePhoto;
  final VoidCallback onViewSample;
  final VoidCallback onDelete;

  const _ItemCard({
    required this.index,
    required this.item,
    required this.result,
    required this.uploading,
    required this.onStatus,
    required this.onNote,
    required this.onImage,
    required this.onComment,
    required this.onViewPhoto,
    required this.onRemovePhoto,
    required this.onViewSample,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDefect = result.status == CheckStatus.defect;
    final photoUrl = result.imageUrl.trim();
    final hasPhoto = photoUrl.isNotEmpty;
    final hasSample = item.referenceImageUrl?.trim().isNotEmpty ?? false;
    final hasComment =
        (item.referenceComment?.trim().isNotEmpty ?? false) ||
        result.note.trim().isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              isDefect
                  ? const Color(0xFFE07A3D).withValues(alpha: 0.55)
                  : result.status == CheckStatus.ok
                  ? AppTheme.neon.withValues(alpha: 0.35)
                  : AppTheme.borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 22,
                height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppTheme.screenBg,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  '$index',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: AppTheme.mutedText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: GoogleFonts.nunito(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              height: 1.25,
                              color: AppTheme.darkText,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: onDelete,
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: const Color(0x33D9534F),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFD9534F),
                              ),
                            ),
                            child: const Icon(
                              Icons.delete_outline_rounded,
                              size: 14,
                              color: Color(0xFFD9534F),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (item.hint != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.hint!,
                        style: GoogleFonts.nunito(
                          fontSize: 11,
                          height: 1.3,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _StatusBtn(
                label: 'OK',
                icon: Icons.check_rounded,
                selected: result.status == CheckStatus.ok,
                color: AppTheme.neon,
                onTap: () => onStatus(CheckStatus.ok),
              ),
              const SizedBox(width: 6),
              _StatusBtn(
                label: 'Гэмтэл',
                icon: Icons.priority_high_rounded,
                selected: result.status == CheckStatus.defect,
                color: const Color(0xFFC4562A),
                onTap: () => onStatus(CheckStatus.defect),
              ),
              const SizedBox(width: 6),
              _StatusBtn(
                label: 'N/A',
                icon: Icons.remove_rounded,
                selected: result.status == CheckStatus.na,
                color: AppTheme.mutedText,
                onTap: () => onStatus(CheckStatus.na),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _StatusBtn(
                label: 'Зураг',
                icon: Icons.image_outlined,
                selected: hasPhoto,
                color: AppTheme.neon,
                onTap: onImage,
              ),
              const SizedBox(width: 6),
              _StatusBtn(
                label: 'Тайлбар',
                icon: Icons.chat_bubble_outline_rounded,
                selected: hasComment,
                color: AppTheme.neon,
                onTap: onComment,
              ),
            ],
          ),
          if (hasSample) ...[
            const SizedBox(height: 6),
            GestureDetector(
              onTap: onViewSample,
              child: Text(
                'Жишээ зураг харах',
                style: GoogleFonts.nunito(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.neon,
                ),
              ),
            ),
          ],
          if (uploading || hasPhoto) ...[
            const SizedBox(height: 8),
            if (uploading)
              Row(
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.neon,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Зураг илгээж байна…',
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.mutedText,
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  GestureDetector(
                    onTap: onViewPhoto,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        photoUrl,
                        width: 52,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (_, __, ___) => Container(
                              width: 52,
                              height: 52,
                              color: AppTheme.screenBg,
                              child: Icon(
                                Icons.broken_image_outlined,
                                size: 18,
                                color: AppTheme.mutedText,
                              ),
                            ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton(
                    onPressed: onRemovePhoto,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 32),
                    ),
                    child: Text(
                      'Зураг хасах',
                      style: GoogleFonts.nunito(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFD9534F),
                      ),
                    ),
                  ),
                ],
              ),
          ],
          if (isDefect) ...[
            const SizedBox(height: 8),
            _DefectNoteField(
              key: ValueKey('note_${item.id}'),
              initial: result.note,
              onChanged: onNote,
            ),
          ],
        ],
      ),
    );
  }
}

class _DefectNoteField extends StatefulWidget {
  final String initial;
  final ValueChanged<String> onChanged;

  const _DefectNoteField({
    super.key,
    required this.initial,
    required this.onChanged,
  });

  @override
  State<_DefectNoteField> createState() => _DefectNoteFieldState();
}

class _DefectNoteFieldState extends State<_DefectNoteField> {
  late final TextEditingController _c;

  @override
  void initState() {
    super.initState();
    _c = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _c,
      onChanged: widget.onChanged,
      maxLines: 2,
      style: GoogleFonts.nunito(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppTheme.darkText,
      ),
      decoration: InputDecoration(
        hintText: 'Гэмтлийн тайлбар…',
        hintStyle: GoogleFonts.nunito(color: AppTheme.mutedText),
        filled: true,
        fillColor: AppTheme.screenBg,
        contentPadding: const EdgeInsets.all(12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}

class _StatusBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _StatusBtn({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: selected ? color.withValues(alpha: 0.16) : AppTheme.screenBg,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? color : AppTheme.borderColor,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 13,
                  color: selected ? color : AppTheme.mutedText,
                ),
                const SizedBox(width: 3),
                Flexible(
                  child: Text(
                    label,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.nunito(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: selected ? color : AppTheme.mutedText,
                    ),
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
