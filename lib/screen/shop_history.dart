import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../color/color.dart';
import '../services/shop_service.dart';
import '../utils/api_error_message.dart';
import '../widgets/empty_state.dart';
import '../widgets/main_button.dart';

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
    AppTheme.watch(context);
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: AppTheme.accent));
    }
    if (_error != null) {
      return ErrorRetry(message: _error!, onRetry: _loadHistory);
    }
    if (_history.isEmpty) {
      return const Center(
        child: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Түүх хоосон',
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.accent,
      onRefresh: _loadHistory,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: _history.length,
        itemBuilder: (context, index) {
          final row = _history[index];
          final roleLabel = _roleLabel(row);
          return Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: AppTheme.line)),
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
                        style: GoogleFonts.onest(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          height: 22 / 16,
                          color: AppTheme.text,
                        ),
                      ),
                      if (roleLabel.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          roleLabel,
                          style: GoogleFonts.onest(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.accent,
                          ),
                        ),
                      ],
                      const SizedBox(height: 2),
                      Text(
                        _formatDate(row['completedAt'] ?? row['createdAt']),
                        style: GoogleFonts.onest(fontSize: 14, color: AppTheme.muted),
                      ),
                      if (row['number'] != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          row['number'].toString(),
                          style: GoogleFonts.onest(fontSize: 13, color: AppTheme.muted),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '${_amount(row['amount']).toStringAsFixed(0)} ₮',
                  style: GoogleFonts.onest(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.text,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
