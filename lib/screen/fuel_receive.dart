import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../color/color.dart';
import '../services/fuel_service.dart';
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
    final body = _confirmed != null ? _successView() : _scannerView();

    if (widget.embedded) return body;

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            const ScreenHeader(title: 'ШАТАХУУН ХҮЛЭЭН АВАХ', showBack: true),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  Widget _scannerView() {
    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              MobileScanner(controller: _controller, onDetect: _onDetect),
              Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.neon, width: 3),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              if (_handling)
                const Positioned(
                  bottom: 40,
                  child: CircularProgressIndicator(),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                _error ?? 'Олгогчийн дэлгэц дээрх QR кодыг хүрээнд байрлуулна уу',
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: _error != null ? FontWeight.w700 : FontWeight.w500,
                  color: _error != null ? const Color(0xFFED085B) : AppTheme.mutedText,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    style: AppTheme.primaryButtonStyle,
                    onPressed: _rescan,
                    child: Text(
                      'ДАХИН УНШУУЛАХ',
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800,
                        color: AppTheme.onNeon,
                      ),
                    ),
                  ),
                ),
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
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
      child: Column(
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: AppTheme.neon.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_circle, color: AppTheme.neon, size: 64),
          ),
          const SizedBox(height: 16),
          Text(
            'Хүлээн авалт баталгаажлаа',
            style: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkText,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: AppTheme.cardDecoration(),
            child: Column(
              children: [
                _row('Баримт', '${issue['number'] ?? '-'}'),
                _row('Тоо хэмжээ', '${qty.toStringAsFixed(1)} л'),
                _row('Техник', '${eq?['name'] ?? '-'}'),
                _row('Сав', '${tank?['name'] ?? '-'}'),
              ],
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: AppTheme.primaryButtonStyle,
              onPressed: () => Navigator.pop(context),
              child: Text(
                'ДУУСГАХ',
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w800,
                  color: AppTheme.onNeon,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.nunito(color: AppTheme.mutedText, fontSize: 13)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: GoogleFonts.nunito(
                color: AppTheme.darkText,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
