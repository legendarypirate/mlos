import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/shop_service.dart';
import '../utils/api_error_message.dart';

class ShopHistoryScreen extends StatefulWidget {
  const ShopHistoryScreen({super.key});

  @override
  State<ShopHistoryScreen> createState() => _ShopHistoryScreenState();
}

class _ShopHistoryScreenState extends State<ShopHistoryScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _history = const [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rows = await ShopService.myHistory();
      if (!mounted) return;
      setState(() {
        _history = rows;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = resolveApiError(e);
        _loading = false;
      });
    }
  }

  num _amount(dynamic raw) {
    if (raw is num) return raw;
    return num.tryParse(raw?.toString() ?? '') ?? 0;
  }

  Map<String, dynamic>? _employee(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  String _employeeName(Map<String, dynamic>? emp) {
    if (emp == null) return '—';
    final name = [emp['lastName'], emp['firstName']].whereType<String>().join(' ').trim();
    return name.isEmpty ? (emp['code']?.toString() ?? '—') : name;
  }

  String _participantLabel(Map<String, dynamic> row) {
    final participant = _employee(row['participant']);
    if (participant != null) return _employeeName(participant);

    final myRole = row['myRole']?.toString();
    if (myRole == 'seller') {
      return _employeeName(_employee(row['buyer'] ?? row['buyerEmployee']));
    }
    return _employeeName(_employee(row['seller'] ?? row['sellerEmployee']));
  }

  String _roleLabel(Map<String, dynamic> row) {
    final role = row['myRole']?.toString();
    if (role == 'seller') return 'Худалдсан';
    if (role == 'buyer') return 'Худалдан авсан';
    return '';
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return '—';
    final dt = raw is DateTime ? raw : DateTime.tryParse(raw.toString());
    if (dt == null) return raw.toString();
    return DateFormat('yyyy-MM-dd HH:mm').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(_error!, textAlign: TextAlign.center),
        ),
      );
    }
    if (_history.isEmpty) {
      return Center(
        child: Text(
          'Түүх хоосон',
          style: GoogleFonts.nunito(color: AppTheme.mutedText, fontWeight: FontWeight.w600),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: _history.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final row = _history[index];
          final roleLabel = _roleLabel(row);
          return Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _participantLabel(row),
                        style: GoogleFonts.nunito(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      if (roleLabel.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          roleLabel,
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.neon,
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      Text(
                        _formatDate(row['completedAt'] ?? row['createdAt']),
                        style: GoogleFonts.nunito(fontSize: 12, color: AppTheme.mutedText),
                      ),
                      if (row['number'] != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          row['number'].toString(),
                          style: GoogleFonts.nunito(fontSize: 11, color: AppTheme.mutedText),
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  '${_amount(row['amount']).toStringAsFixed(0)} ₮',
                  style: GoogleFonts.nunito(fontWeight: FontWeight.w800, color: AppTheme.neon),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
