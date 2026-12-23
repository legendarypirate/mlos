import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../color/color.dart';
import '../services/shop_service.dart';
import '../utils/api_error_message.dart';

class ShopBuyerScreen extends StatefulWidget {
  const ShopBuyerScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  State<ShopBuyerScreen> createState() => _ShopBuyerScreenState();
}

class _ShopBuyerScreenState extends State<ShopBuyerScreen> {
  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );

  bool _handling = false;
  Map<String, dynamic>? _confirmed;
  String? _scanError;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  String? _extractToken(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map && decoded['token'] != null) {
        return decoded['token'].toString();
      }
    } catch (_) {}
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
      _scanError = null;
    });
    await _scanner.stop();
    try {
      final row = await ShopService.confirmPurchase(token);
      if (!mounted) return;
      setState(() => _confirmed = row);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _scanError = resolveApiError(e);
        _handling = false;
      });
      await _scanner.start();
    }
  }

  num _amount(dynamic raw) {
    if (raw is num) return raw;
    return num.tryParse(raw?.toString() ?? '') ?? 0;
  }

  String _employeeName(Map<String, dynamic>? emp) {
    if (emp == null) return '—';
    final name = [emp['lastName'], emp['firstName']].whereType<String>().join(' ').trim();
    return name.isEmpty ? (emp['code']?.toString() ?? '—') : name;
  }

  Map<String, dynamic>? _employee(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    if (_confirmed != null) {
      return _successView();
    }
    return _scannerView();
  }

  Widget _scannerView() {
    return Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              MobileScanner(controller: _scanner, onDetect: _onDetect),
              Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  border: Border.all(color: AppTheme.neon, width: 2),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              if (_handling)
                Container(
                  color: Colors.black45,
                  child: const Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
        if (_scanError != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              _scanError!,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(color: Colors.red.shade400, fontWeight: FontWeight.w600),
            ),
          ),
      ],
    );
  }

  Widget _successView() {
    final row = _confirmed!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle_rounded, color: AppTheme.neon, size: 64),
            const SizedBox(height: 12),
            Text(
              'Амжилттай',
              style: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              '${_amount(row['amount']).toStringAsFixed(0)} ₮',
              style: GoogleFonts.nunito(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.neon),
            ),
            const SizedBox(height: 4),
            Text(
              _employeeName(_employee(row['seller'] ?? row['sellerEmployee'])),
              style: GoogleFonts.nunito(color: AppTheme.mutedText),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                setState(() {
                  _confirmed = null;
                  _handling = false;
                  _scanError = null;
                });
                _scanner.start();
              },
              child: const Text('Дахин унших'),
            ),
          ],
        ),
      ),
    );
  }
}
