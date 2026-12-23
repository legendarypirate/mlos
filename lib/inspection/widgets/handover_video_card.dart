import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:skyradio/color/color.dart';
import 'package:video_player/video_player.dart';

import '../../services/cloudinary_upload.dart';
import '../../utils/api_error_message.dart';

const _maxVideoDuration = Duration(minutes: 10);

/// One video per handover — pick from gallery, then upload to Cloudinary.
class HandoverVideoCard extends StatefulWidget {
  final String videoUrl;
  final bool enabled;
  final ValueChanged<String> onChanged;

  const HandoverVideoCard({
    super.key,
    required this.videoUrl,
    required this.onChanged,
    this.enabled = true,
  });

  @override
  State<HandoverVideoCard> createState() => _HandoverVideoCardState();
}

class _HandoverVideoCardState extends State<HandoverVideoCard> {
  static const _maxBytes = 1024 * 1024 * 1024; // 1 GB
  final ImagePicker _picker = ImagePicker();

  bool _uploading = false;
  bool _picking = false;
  double _progress = 0;

  bool get _hasVideo => widget.videoUrl.trim().isNotEmpty;

  void _snack(String message, {Color? background}) {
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
        backgroundColor: background ?? const Color(0xFF1F2937),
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

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _hasVideo
              ? AppTheme.neon.withValues(alpha: 0.45)
              : AppTheme.borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppTheme.neon.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.videocam_rounded,
                  color: AppTheme.neon,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Хүлээлцэх бичлэг',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkText,
                      ),
                    ),
                    Text(
                      'Галерейгаас нэг бичлэг · хамгийн ихдээ 10 мин',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_uploading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: _progress < 1 ? _progress.clamp(0, 1) : null,
                minHeight: 8,
                backgroundColor: AppTheme.borderColor,
                color: AppTheme.neon,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _progress < 1
                  ? 'Байршуулж байна · ${(_progress * 100).round()}%'
                  : 'Cloudinary-д хадгалж байна…',
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.mutedText,
              ),
            ),
          ] else if (_hasVideo) ...[
            Row(
              children: [
                Icon(Icons.check_circle, color: AppTheme.neon, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Бичлэг нэмэгдсэн',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkText,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _preview,
                  child: Text(
                    'Үзэх',
                    style: GoogleFonts.nunito(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.neon,
                    ),
                  ),
                ),
                if (widget.enabled)
                  IconButton(
                    tooltip: 'Устгах',
                    onPressed: () => widget.onChanged(''),
                    icon: Icon(
                      Icons.close_rounded,
                      color: AppTheme.mutedText,
                      size: 20,
                    ),
                  ),
              ],
            ),
            if (widget.enabled)
              SizedBox(
                width: double.infinity,
                height: 42,
                child: OutlinedButton.icon(
                  onPressed: _pickFromGallery,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.neon,
                    side: BorderSide(color: AppTheme.neon.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.sync_rounded, size: 18),
                  label: Text(
                    'Бичлэг солих',
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
          ] else if (widget.enabled)
            SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton.icon(
                onPressed: _pickFromGallery,
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.neon.withValues(alpha: 0.16),
                  foregroundColor: AppTheme.neon,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.video_library_outlined, size: 20),
                label: Text(
                  'Галерейгаас сонгох',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w800),
                ),
              ),
            )
          else
            Text(
              'Бичлэг байхгүй',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                color: AppTheme.mutedText,
              ),
            ),
        ],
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
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: AppTheme.cardBg,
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
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkText,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: AppTheme.mutedText),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_failed)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Бичлэгийг нээж чадсангүй',
                  style: GoogleFonts.nunito(color: AppTheme.mutedText),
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
