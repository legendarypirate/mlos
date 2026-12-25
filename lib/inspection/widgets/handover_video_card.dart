import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/warning_box.dart';
import 'package:video_player/video_player.dart';

import '../../services/cloudinary_upload.dart';
import '../../utils/api_error_message.dart';

const _maxVideoDuration = Duration(minutes: 10);

/// One video per handover — pick from gallery, then upload to Cloudinary.
class HandoverVideoCard extends StatefulWidget {
  final String videoUrl;
  final bool enabled;
  final ValueChanged<String> onChanged;

  /// False when the page already shows "Хүлээлцэх бичлэг" as a section title.
  final bool showTitle;

  const HandoverVideoCard({
    super.key,
    required this.videoUrl,
    required this.onChanged,
    this.enabled = true,
    this.showTitle = true,
  });

  @override
  State<HandoverVideoCard> createState() => _HandoverVideoCardState();
}

class _HandoverVideoCardState extends State<HandoverVideoCard>
    with AutomaticKeepAliveClientMixin {
  static const _maxBytes = 1024 * 1024 * 1024; // 1 GB
  final ImagePicker _picker = ImagePicker();

  bool _uploading = false;
  bool _picking = false;
  double _progress = 0;

  /// The card sits in a scrolling list. While a video is being picked or
  /// uploaded it must not be disposed when scrolled off screen, or the
  /// `mounted` checks below would drop the uploaded URL.
  @override
  bool get wantKeepAlive => _picking || _uploading;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    updateKeepAlive();
  }

  bool get _hasVideo => widget.videoUrl.trim().isNotEmpty;

  void _snack(String message, {Color? background}) {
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
        backgroundColor: background ?? AppTheme.snackBg,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  void _setProgress(double value) {
    if (!mounted) return;
    if ((value - _progress).abs() < 0.01 && value < 1) return;
    setState(() => _progress = value);
  }

  void _stopUploading() {
    if (!mounted) return;
    setState(() {
      _uploading = false;
      _progress = 0;
    });
  }

  Future<void> _pickFromGallery() async {
    if (!widget.enabled || _uploading || _picking) return;
    setState(() => _picking = true);

    XFile? picked;
    try {
      picked = await _picker.pickVideo(source: ImageSource.gallery);
    } catch (_) {
      picked = null;
      if (mounted) _snack('Бичлэг сонгоход алдаа гарлаа');
    } finally {
      if (mounted) {
        setState(() => _picking = false);
      } else {
        _picking = false;
      }
    }
    if (!mounted || picked == null) return;

    try {
      final size = await File(picked.path).length();
      if (size > _maxBytes) {
        _snack(
          'Бичлэгийн хэмжээ хэтэрсэн. Богино бичлэг сонгоно уу',
          background: Colors.orange.shade800,
        );
        return;
      }
    } catch (_) {
      _snack('Бичлэгийг уншиж чадсангүй');
      return;
    }

    setState(() {
      _uploading = true;
      _progress = 0;
    });
    try {
      final uploaded = await CloudinaryUpload.uploadVideo(
        filePath: picked.path,
        folder: 'equipment',
        onProgress: _setProgress,
      );
      if (!mounted) return;
      final seconds = uploaded.durationSeconds ?? 0;
      if (seconds > _maxVideoDuration.inSeconds + 1) {
        _stopUploading();
        _snack(
          'Бичлэг 10 минутаас хэтрэхгүй байх ёстой',
          background: Colors.orange.shade800,
        );
        return;
      }
      setState(() {
        _uploading = false;
        _progress = 1;
      });
      widget.onChanged(uploaded.url);
    } catch (e) {
      _stopUploading();
      if (!mounted) return;
      _snack(
        e is ApiException ? e.message : 'Бичлэг байршуулахад алдаа гарлаа',
      );
    }
  }

  Future<void> _preview() async {
    final url = widget.videoUrl.trim();
    if (url.isEmpty) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => _HandoverVideoPreviewDialog(url: url),
    );
  }

  TextStyle get _titleStyle => GoogleFonts.onest(
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w700,
    color: AppTheme.text,
  );

  TextStyle get _mutedStyle => GoogleFonts.onest(
    fontSize: 14,
    height: 19 / 14,
    color: AppTheme.muted,
  );

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    super.build(context);
    if (_uploading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showTitle) ...[
            Text('Хүлээлцэх бичлэг', style: _titleStyle),
            const SizedBox(height: 8),
          ],
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: _progress < 1 ? _progress.clamp(0, 1) : null,
              minHeight: 8,
              backgroundColor: AppTheme.line,
              color: AppTheme.accent,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _progress < 1
                ? 'Байршуулж байна · ${(_progress * 100).round()}%'
                : 'Cloudinary-д хадгалж байна…',
            style: _mutedStyle.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      );
    }

    if (_hasVideo) {
      return Row(
        children: [
          Tooltip(
            message: 'Үзэх',
            child: Material(
              color: AppTheme.isDark ? AppTheme.card : AppTheme.text,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _preview,
                child: const SizedBox(
                  width: 84,
                  height: 60,
                  child: Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (widget.showTitle)
                  Text('Хүлээлцэх бичлэг', style: _titleStyle),
                Text(
                  'Бичлэг нэмэгдсэн',
                  style:
                      widget.showTitle
                          ? _mutedStyle
                          : _titleStyle.copyWith(fontSize: 15),
                ),
              ],
            ),
          ),
          if (widget.enabled) ...[
            _textAction('Солих', _pickFromGallery),
            IconButton(
              tooltip: 'Устгах',
              onPressed: () => widget.onChanged(''),
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              icon: Icon(Icons.close_rounded, color: AppTheme.muted, size: 22),
            ),
          ],
        ],
      );
    }

    if (!widget.enabled) {
      return Row(
        children: [
          Icon(Icons.videocam_off_outlined, color: AppTheme.muted, size: 24),
          const SizedBox(width: 12),
          Text(
            'Бичлэг байхгүй',
            style: _mutedStyle.copyWith(fontSize: 15),
          ),
        ],
      );
    }

    return WarningBox(
      compact: true,
      icon: Icons.videocam_outlined,
      title: widget.showTitle ? 'Хүлээлцэх бичлэг' : null,
      text: 'Байхгүй, дээд тал нь 10 мин',
      actionLabel: _picking ? null : 'Нэмэх',
      onAction: _pickFromGallery,
    );
  }

  Widget _textAction(String label, VoidCallback onPressed) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: AppTheme.accent,
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 6),
      ),
      child: Text(
        label,
        style: GoogleFonts.onest(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _HandoverVideoPreviewDialog extends StatefulWidget {
  final String url;
  const _HandoverVideoPreviewDialog({required this.url});

  @override
  State<_HandoverVideoPreviewDialog> createState() =>
      _HandoverVideoPreviewDialogState();
}

class _HandoverVideoPreviewDialogState
    extends State<_HandoverVideoPreviewDialog> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _controller
        .initialize()
        .timeout(const Duration(seconds: 20))
        .then((_) {
          if (!mounted) return;
          setState(() => _ready = true);
          _controller.play();
        })
        .catchError((_) {
          if (!mounted) return;
          setState(() => _failed = true);
        });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: AppTheme.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Хүлээлцэх бичлэг',
                    style: GoogleFonts.onest(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: AppTheme.muted),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_failed)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Бичлэгийг нээж чадсангүй',
                  style: GoogleFonts.onest(color: AppTheme.muted),
                ),
              )
            else if (!_ready)
              const Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              )
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: _controller.value.aspectRatio == 0
                      ? 16 / 9
                      : _controller.value.aspectRatio,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      VideoPlayer(_controller),
                      Positioned(
                        bottom: 8,
                        child: IconButton.filled(
                          onPressed: () {
                            setState(() {
                              if (_controller.value.isPlaying) {
                                _controller.pause();
                              } else {
                                _controller.play();
                              }
                            });
                          },
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.black54,
                          ),
                          icon: Icon(
                            _controller.value.isPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
