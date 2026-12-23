import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../color/color.dart';

class PlateLookupResult {
  const PlateLookupResult({
    required this.equipmentId,
    required this.tenantId,
    required this.plate,
    required this.equipmentName,
    required this.tenantName,
  });

  final int equipmentId;
  final int tenantId;
  final String plate;
  final String equipmentName;
  final String tenantName;
}

Future<PlateLookupResult?> showPlateLookupSheet({
  required BuildContext context,
  required Future<Map<String, dynamic>> Function(String plate) lookup,
}) {
  return showModalBottomSheet<PlateLookupResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _PlateLookupSheet(lookup: lookup),
  );
}

class _PlateLookupSheet extends StatefulWidget {
  const _PlateLookupSheet({required this.lookup});

  final Future<Map<String, dynamic>> Function(String plate) lookup;

  @override
  State<_PlateLookupSheet> createState() => _PlateLookupSheetState();
}

class _PlateLookupSheetState extends State<_PlateLookupSheet> {
  final _controller = TextEditingController();
  bool _loading = false;
  String? _error;
  Map<String, dynamic>? _equipment;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final plate = _controller.text.trim();
    if (plate.length < 3) {
      setState(() {
        _error = 'Улсын дугаар оруулна уу';
        _equipment = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _equipment = null;
    });
    try {
      final eq = await widget.lookup(plate);
      if (!mounted) return;
      setState(() {
        _equipment = eq;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _equipment = null;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _confirm() {
    final eq = _equipment;
    if (eq == null) return;
    final id = (eq['id'] as num?)?.toInt();
    final tid = (eq['tenant_id'] as num?)?.toInt();
    if (id == null || tid == null) return;
    Navigator.pop(
      context,
      PlateLookupResult(
        equipmentId: id,
        tenantId: tid,
        plate: eq['registration_number']?.toString() ?? _controller.text.trim(),
        equipmentName: eq['name']?.toString() ?? 'Техник',
        tenantName: eq['tenant_name']?.toString() ?? 'Компани',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Улсын дугаар',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w800,
                fontSize: 18,
                color: AppTheme.darkText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Дуудлага хийхийн өмнө техникийн улсын дугаараа оруулна уу',
              style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              textCapitalization: TextCapitalization.characters,
              style: GoogleFonts.nunito(
                color: AppTheme.darkText,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                hintText: 'Жишээ: 6607УР',
                filled: true,
                fillColor: AppTheme.screenBg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: IconButton(
                  onPressed: _loading ? null : _search,
                  icon: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search_rounded),
                ),
              ),
              onSubmitted: (_) => _search(),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: GoogleFonts.nunito(
                    color: Colors.red.shade300,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (_equipment != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.neon.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppTheme.neon.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _equipment!['name']?.toString() ?? 'Техник',
                      style: GoogleFonts.nunito(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                        color: AppTheme.darkText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Дугаар: ${_equipment!['registration_number'] ?? '—'}',
                      style: GoogleFonts.nunito(
                        fontSize: 13,
                        color: AppTheme.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _confirm,
                style: FilledButton.styleFrom(backgroundColor: AppTheme.neon),
                child: const Text('Үргэлжлүүлэх'),
              ),
            ] else ...[
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _loading ? null : _search,
                style: FilledButton.styleFrom(backgroundColor: AppTheme.neon),
                child: const Text('Хайх'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
