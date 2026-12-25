import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../color/color.dart';
import '../services/fuel_service.dart';
import '../widgets/main_button.dart';
import '../widgets/screen_header.dart';

/// Postgres numeric columns arrive as strings in JSON — parse defensively.
num _toNum(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v) ?? 0;
  return 0;
}

/// Fuel receiver (driver) scans the disbursement QR to confirm receipt.
class FuelReceiveScreen extends StatefulWidget {
  /// When embedded inside a tab host, the screen skips its own Scaffold/header.
  final bool embedded;
  const FuelReceiveScreen({super.key, this.embedded = false});

  @override
  State<FuelReceiveScreen> createState() => _FuelReceiveScreenState();
}

class _FuelReceiveScreenState extends State<FuelReceiveScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );

  bool _handling = false;
  Map<String, dynamic>? _confirmed;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _extractToken(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['token'] != null) {
        return decoded['token'].toString();
      }
    } catch (_) {
      // Not JSON — treat the raw value as the token itself.
    }
    return raw.trim().isEmpty ? null : raw.trim();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_handling || _confirmed != null) return;
    final token = _extractToken(
      capture.barcodes.isNotEmpty ? capture.barcodes.first.rawValue : null,
    );
    if (token == null) return;

    setState(() {
      _handling = true;
      _error = null;
    });
    await _controller.stop();
    try {
      final issue = await FuelService.verify(token);
      if (!mounted) return;
      setState(() => _confirmed = issue);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _handling = false;
      });
    }
  }

  Future<void> _rescan() async {
    setState(() {
      _error = null;
      _handling = false;
    });
    await _controller.start();
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final body = _confirmed != null ? _successView() : _scannerView();

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'Шатахуун хүлээн авах', showBack: true),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _scannerView() {
    final error = _error;
    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              MobileScanner(controller: _controller, onDetect: _onDetect),
              // Clear frame, no colour over the camera.
              Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              if (_handling)
                const Positioned(
                  bottom: 40,
                  child: CircularProgressIndicator(color: Colors.white),
                ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          color: AppTheme.screenBg,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            children: [
              Text(
                error ?? 'Олгогчийн дэлгэц дээрх QR кодыг хүрээнд байрлуулна уу',
                textAlign: TextAlign.center,
                style: GoogleFonts.onest(
                  fontSize: 16,
                  height: 22 / 16,
                  fontWeight: error != null ? FontWeight.w700 : FontWeight.w500,
                  color: error != null ? AppTheme.danger : AppTheme.text,
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                MainButton(label: 'Дахин уншуулах', onPressed: _rescan),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _successView() {
    final issue = _confirmed!;
    final qty = _toNum(issue['quantity']);
    final eq = issue['equipment'] as Map?;
    final tank = issue['tank'] as Map?;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                  decoration: BoxDecoration(
                    // Success: neutral box, never the red tint.
                    color: AppTheme.segmentBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: AppTheme.ok,
                        size: 64,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Хүлээн авалт баталгаажлаа',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.onest(
                          fontSize: 19,
                          height: 26 / 19,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.text,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${qty.toStringAsFixed(1)} л',
                        style: GoogleFonts.onest(
                          fontSize: 34,
                          height: 41 / 34,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _row('Баримт', '${issue['number'] ?? '-'}'),
                _row('Тоо хэмжээ', '${qty.toStringAsFixed(1)} л'),
                _row('Техник', '${eq?['name'] ?? '-'}'),
                _row('Сав', '${tank?['name'] ?? '-'}', last: true),
              ],
            ),
          ),
        ),
        BottomActionBar(
          child: MainButton(
            label: 'Дуусгах',
            onPressed: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }

  Widget _row(String label, String value, {bool last = false}) {
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: last
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.line)),
            ),
      child: Row(
        children: [
          Text(
            label,
            style: GoogleFonts.onest(color: AppTheme.muted, fontSize: 15),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.onest(
                color: AppTheme.text,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
