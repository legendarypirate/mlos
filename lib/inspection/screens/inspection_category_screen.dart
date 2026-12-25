import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/hero_header.dart';
import 'package:skyradio/widgets/main_button.dart';
import 'package:skyradio/widgets/screen_header.dart';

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
          style: GoogleFonts.onest(
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppTheme.snackBg,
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
            backgroundColor: AppTheme.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.onest(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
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
                              style: GoogleFonts.onest(
                                color: AppTheme.muted,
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
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
                      color: AppTheme.line,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Зураг оруулах',
                    style: GoogleFonts.onest(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    leading: Icon(Icons.photo_camera_outlined, color: AppTheme.accent),
                    minTileHeight: 56,
                    title: Text(
                      'Камер',
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: () => Navigator.pop(ctx, ImageSource.camera),
                  ),
                  ListTile(
                    leading: Icon(Icons.photo_library_outlined, color: AppTheme.accent),
                    minTileHeight: 56,
                    title: Text(
                      'Галерей',
                      style: GoogleFonts.onest(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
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
            backgroundColor: AppTheme.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              item.title,
              style: GoogleFonts.onest(fontWeight: FontWeight.w800),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (adminComment.isNotEmpty) ...[
                    Text(
                      'Админ тайлбар',
                      style: GoogleFonts.onest(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      adminComment,
                      style: GoogleFonts.onest(
                        fontSize: 15,
                        height: 1.45,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.text,
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  LabeledTextField(
                    label: 'Тайлбар',
                    controller: controller,
                    hint: 'Нэмэлт тайлбар бичих…',
                    maxLines: 3,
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
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(
              'Шалгуурыг хасах уу?',
              style: GoogleFonts.onest(fontWeight: FontWeight.w800),
            ),
            content: Text(
              '"${item.title}" энэ хүлээлцэхээс хасагдана. Шинэ хүлээлцэх дээр дахин харагдана.',
              style: GoogleFonts.onest(),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Болих'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.dangerFill,
                  foregroundColor: AppTheme.onDanger,
                ),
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
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  title: Text(
                    'Custom checklist нэмэх',
                    style: GoogleFonts.onest(fontWeight: FontWeight.w800),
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
    AppTheme.watch(context);
    final answered = _s.categoryAnswered(_cat);
    final isFuel = _cat.id == 'v_fuel';
    final items = _items;
    final plate = _s.tractorPlate.trim();

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: Column(
        children: [
          ScreenHeader(
            title: _cat.title,
            subtitle: [
              '$answered/${items.length} шалгасан',
              if (plate.isNotEmpty) plate,
            ].join(', '),
            showBack: true,
            onBack: () => Navigator.pop(context),
            trailing: HeroCircleButton(
              icon: Icons.add_rounded,
              tooltip: 'Custom checklist нэмэх',
              onPressed: _addCustomItem,
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              children: [
                if (isFuel)
                  _FuelSlider(
                    value: _s.fuelPercent,
                    onChanged: (v) {
                      setState(() => _s.fuelPercent = v);
                      widget.onChanged();
                    },
                  ),
                if (items.isEmpty)
                  const EmptyState(
                    icon: Icons.playlist_remove_rounded,
                    title: 'Энэ ангиллын бүх шалгуурыг хассан байна.',
                  )
                else
                  for (final item in items)
                    _ItemCard(
                      key: ValueKey('item_${item.id}'),
                      item: item,
                      result: _s.resultFor(item.id),
                      uploading: _uploadingId == item.id,
                      onStatus: (st) => _setStatus(item.id, st),
                      onNote: (n) => _setNote(item.id, n),
                      onImage: () => _chooseImageSource(item),
                      onComment: () => _editComment(item),
                      onViewPhoto: () {
                        final url = _s.resultFor(item.id).imageUrl.trim();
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
                    ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: Row(
          children: [
            Expanded(
              flex: 2,
              child: SecondaryButton(label: 'Бүгд OK', onPressed: _markAllOk, neutral: true),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 3,
              child: MainButton(
                label: 'Ангилал хадгалах',
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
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
    AppTheme.watch(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.local_gas_station_outlined,
                color: AppTheme.accent,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Түлшний хэмжээ',
                  style: GoogleFonts.onest(
                    fontSize: 17,
                    height: 24 / 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.text,
                  ),
                ),
              ),
              Text(
                '${value.round()}%',
                style: GoogleFonts.onest(
                  fontSize: 30,
                  height: 36 / 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: AppTheme.text,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: AppTheme.accent,
              thumbColor: AppTheme.accent,
              inactiveTrackColor: AppTheme.line,
              overlayColor: AppTheme.accent.withValues(alpha: 0.12),
              trackHeight: 6,
            ),
            child: Slider(
              value: value,
              min: 0,
              max: 100,
              divisions: 20,
              semanticFormatterCallback: (v) => '${v.round()}%',
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemCard extends StatelessWidget {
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
    super.key,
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
    AppTheme.watch(context);
    final isDefect = result.status == CheckStatus.defect;
    final photoUrl = result.imageUrl.trim();
    final hasPhoto = photoUrl.isNotEmpty;
    final hasSample = item.referenceImageUrl?.trim().isNotEmpty ?? false;
    final hasComment =
        (item.referenceComment?.trim().isNotEmpty ?? false) ||
        result.note.trim().isNotEmpty;
    final hint = item.hint;

    return Container(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTheme.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  style: GoogleFonts.onest(
                    fontSize: 16,
                    height: 21 / 16,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.text,
                  ),
                ),
              ),
              _IconBtn(
                icon:
                    hasPhoto
                        ? Icons.photo_camera_rounded
                        : Icons.photo_camera_outlined,
                active: hasPhoto,
                tooltip: 'Зураг',
                onPressed: onImage,
              ),
              _IconBtn(
                icon:
                    hasComment
                        ? Icons.chat_bubble_rounded
                        : Icons.chat_bubble_outline_rounded,
                active: hasComment,
                tooltip: 'Тайлбар',
                onPressed: onComment,
              ),
              PopupMenuButton<String>(
                tooltip: 'Бусад',
                icon: Icon(Icons.more_horiz_rounded, color: AppTheme.muted),
                constraints: const BoxConstraints(minWidth: 200),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                color: AppTheme.card,
                onSelected: (v) => v == 'sample' ? onViewSample() : onDelete(),
                itemBuilder:
                    (_) => [
                      if (hasSample)
                        PopupMenuItem(
                          value: 'sample',
                          height: 48,
                          child: Text(
                            'Жишээ зураг харах',
                            style: GoogleFonts.onest(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.text,
                            ),
                          ),
                        ),
                      PopupMenuItem(
                        value: 'delete',
                        height: 48,
                        child: Text(
                          'Шалгуурыг хасах',
                          style: GoogleFonts.onest(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.danger,
                          ),
                        ),
                      ),
                    ],
              ),
            ],
          ),
          if (hint != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                hint,
                style: GoogleFonts.onest(
                  fontSize: 14,
                  height: 19 / 14,
                  color: AppTheme.muted,
                ),
              ),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              _StatusBtn(
                label: 'OK',
                selected: result.status == CheckStatus.ok,
                fill: AppTheme.okFill,
                onFill: AppTheme.onOk,
                border: AppTheme.okFillBorder,
                onTap: () => onStatus(CheckStatus.ok),
              ),
              const SizedBox(width: 8),
              _StatusBtn(
                label: 'Гэмтэл',
                selected: isDefect,
                fill: AppTheme.defectFill,
                onFill: AppTheme.onDefect,
                onTap: () => onStatus(CheckStatus.defect),
              ),
              const SizedBox(width: 8),
              _StatusBtn(
                label: 'N/A',
                selected: result.status == CheckStatus.na,
                fill: AppTheme.line,
                onFill: AppTheme.text,
                border: AppTheme.muted,
                onTap: () => onStatus(CheckStatus.na),
              ),
            ],
          ),
          if (uploading) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.accent,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Зураг илгээж байна…',
                  style: GoogleFonts.onest(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
          ],
          if (isDefect) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 84,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _PhotoTile(
                    url: hasPhoto ? photoUrl : null,
                    onTap: hasPhoto ? onViewPhoto : onImage,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _DefectNoteField(
                      key: ValueKey('note_${item.id}'),
                      initial: result.note,
                      onChanged: onNote,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (hasPhoto && !uploading) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                if (!isDefect) ...[
                  _Thumb(url: photoUrl, onTap: onViewPhoto),
                  const SizedBox(width: 8),
                ],
                TextButton(
                  onPressed: onRemovePhoto,
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.danger,
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  child: Text(
                    'Зураг хасах',
                    style: GoogleFonts.onest(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final bool active;
  final String tooltip;
  final VoidCallback onPressed;

  const _IconBtn({
    required this.icon,
    required this.active,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      padding: EdgeInsets.zero,
      icon: Icon(
        icon,
        size: 24,
        color: active ? AppTheme.accent : AppTheme.muted,
      ),
    );
  }
}

/// Defect photo: the picture (tap to view) or a camera to add one.
class _PhotoTile extends StatelessWidget {
  final String? url;
  final VoidCallback onTap;

  const _PhotoTile({required this.url, required this.onTap});

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final u = url;
    return Tooltip(
      message: 'Зураг',
      child: Material(
        color: AppTheme.defectBg,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 84,
            child:
                u == null
                    ? Icon(
                      Icons.photo_camera_outlined,
                      color: AppTheme.defect,
                      size: 30,
                    )
                    : Image.network(
                      u,
                      fit: BoxFit.cover,
                      errorBuilder:
                          (_, __, ___) => Icon(
                            Icons.broken_image_outlined,
                            color: AppTheme.muted,
                          ),
                    ),
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final String url;
  final VoidCallback onTap;

  const _Thumb({required this.url, required this.onTap});

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.network(
          url,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          errorBuilder:
              (_, __, ___) => Container(
                width: 52,
                height: 52,
                color: AppTheme.line,
                child: Icon(
                  Icons.broken_image_outlined,
                  size: 18,
                  color: AppTheme.muted,
                ),
              ),
        ),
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
    AppTheme.watch(context);
    return TextField(
      controller: _c,
      onChanged: widget.onChanged,
      maxLines: null,
      expands: true,
      textAlignVertical: TextAlignVertical.top,
      style: appInputTextStyle.copyWith(fontSize: 15, height: 21 / 15),
      decoration: appInputDecoration(
        hint: 'Гэмтлийн тайлбар…',
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
      ),
    );
  }
}

class _StatusBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final Color fill;
  final Color onFill;
  final Color? border;
  final VoidCallback onTap;

  const _StatusBtn({
    required this.label,
    required this.selected,
    required this.fill,
    required this.onFill,
    required this.onTap,
    this.border,
  });

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? fill : AppTheme.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: selected ? (border ?? fill) : AppTheme.line,
              width: 2,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 48,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      label,
                      maxLines: 1,
                      style: GoogleFonts.onest(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: selected ? onFill : AppTheme.text,
                      ),
                    ),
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
