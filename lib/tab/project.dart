import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart' hide TextDirection;
import 'package:shared_preferences/shared_preferences.dart';

import '../color/color.dart';
import '../widgets/notification_bell_button.dart';
import '../services/api_client.dart';
import 'project_detail.dart';

class Project extends StatefulWidget {
  final String username;
  final bool showBack;

  Project({required this.username, this.showBack = false});

  @override
  State<Project> createState() => _ProjectState();
}

class _ProjectState extends State<Project> {
  List<Map<String, dynamic>> projects = [];
  bool isLoading = true;
  String? profileImageUrl;
  int totalProjects = 0;
  int totalTasks = 0;
  int ongoingTasks = 0;
  int finishedTasks = 0;

  static const _primaryTeal = AppTheme.neon;
  static Color get _lightTeal => AppTheme.lightTeal;
  static Color get _darkText => AppTheme.darkText;
  static Color get _mutedText => AppTheme.mutedText;
  static Color get _labelColor => AppTheme.labelColor;
  static Color get _borderColor => AppTheme.borderColor;

  final _currencyFormat = NumberFormat('#,##0.00', 'en_US');

  @override
  void initState() {
    super.initState();
    _loadProfile();
    fetchData();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');
    if (userId == null) return;
    try {
      final response = await ApiClient.get('/api/user/$userId');
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        if (json['success'] == true && json['data'] != null) {
          final image = json['data']['profile_image']?.toString();
          if (mounted) setState(() => profileImageUrl = image);
        }
      }
    } catch (e) {
      debugPrint('Profile load error: $e');
    }
  }

  Future<void> fetchData() async {
    try {
      final results = await Future.wait([
        ApiClient.get('/api/project'),
        ApiClient.get('/api/project/total'),
      ]);

      if (results[0].statusCode == 200) {
        final json = jsonDecode(results[0].body);
        final List<dynamic> data = json['data'] ?? [];
        projects = data.cast<Map<String, dynamic>>();
      }

      if (results[1].statusCode == 200) {
        final json = jsonDecode(results[1].body);
        totalProjects = json['total'] ?? 0;
        totalTasks = json['tasks'] ?? 0;
        ongoingTasks = json['ongoing'] ?? 0;
        finishedTasks = json['done'] ?? 0;
      }
    } catch (e) {
      debugPrint('Error fetching projects: $e');
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  int get _progressPercent {
    if (totalTasks == 0) return 0;
    return ((finishedTasks / totalTasks) * 100).round();
  }

  double get _totalBudget {
    return projects.fold<double>(0, (sum, p) {
      final budget = p['budget'];
      if (budget is num) return sum + budget.toDouble();
      return sum + (double.tryParse(budget?.toString() ?? '') ?? 0);
    });
  }

  String _formatBudget(dynamic value) {
    final num amount = value is num ? value : (double.tryParse(value?.toString() ?? '') ?? 0);
    return '₮ ${_currencyFormat.format(amount)}';
  }

  String _formatBudgetShort(double amount) {
    if (amount >= 1000000000) return '₮ ${(amount / 1000000000).toStringAsFixed(0)}B+';
    if (amount >= 1000000) return '₮ ${(amount / 1000000).toStringAsFixed(0)}M';
    if (amount >= 1000) return '₮ ${(amount / 1000).toStringAsFixed(0)}K';
    return '₮ ${amount.toStringAsFixed(0)}';
  }

  void _openProject(Map<String, dynamic> project) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProjectDetailPage(project: project)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator(color: _primaryTeal))
                  : projects.isEmpty
                      ? Center(
                          child: Text(
                            'Төсөл олдсонгүй',
                            style: GoogleFonts.nunito(color: _mutedText),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildOverviewSection(),
                              const SizedBox(height: 16),
                              _buildFeaturedProjectCard(projects.first),
                              if (projects.length > 1) ...[
                                const SizedBox(height: 16),
                                _buildProgressCard(projects.length > 1 ? projects[1] : projects.first),
                              ] else ...[
                                const SizedBox(height: 16),
                                _buildProgressCard(projects.first),
                              ],
                              const SizedBox(height: 16),
                              _buildPlatformPerformanceCard(),
                            ],
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: AppTheme.cardBg,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          widget.showBack
              ? IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: Icon(
                    Icons.arrow_back_ios_new,
                    color: _darkText,
                    size: 18,
                  ),
                )
              : const NotificationBellButton(),
          Expanded(
            child: Text(
              'Төслийн жагсаалт',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _primaryTeal,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: _lightTeal,
              backgroundImage: profileImageUrl != null && profileImageUrl!.isNotEmpty
                  ? NetworkImage(profileImageUrl!)
                  : null,
              child: profileImageUrl == null || profileImageUrl!.isEmpty
                  ? const Icon(Icons.person_outline, color: _primaryTeal, size: 20)
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'OVERVIEW',
          style: GoogleFonts.nunito(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: _primaryTeal,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Text(
                'Идэвхтэй төслүүд',
                style: GoogleFonts.nunito(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _darkText,
                ),
              ),
            ),
            Text(
              'Бүгдийг харах →',
              style: GoogleFonts.nunito(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: _primaryTeal,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFeaturedProjectCard(Map<String, dynamic> project) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: _primaryTeal),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              project['name']?.toString() ?? '',
                              style: GoogleFonts.nunito(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: _darkText,
                              ),
                            ),
                          ),
                          Icon(Icons.chevron_right, color: _mutedText, size: 20),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: _lightTeal,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          project['status']?.toString() ?? 'Active',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _primaryTeal,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDetailRow(Icons.location_on_outlined, 'БАЙРШИЛ', project['location']),
                      const SizedBox(height: 12),
                      _buildDetailRow(Icons.flag_outlined, 'ЗОРИЛГО', project['purpose']),
                      const SizedBox(height: 12),
                      _buildDetailRow(Icons.person_outline, 'ИНЖЕНЕР', project['engineer']),
                      const SizedBox(height: 12),
                      _buildDetailRow(
                        Icons.account_balance_wallet_outlined,
                        'ТӨСӨВ',
                        _formatBudget(project['budget']),
                        isBudget: true,
                      ),
                      const SizedBox(height: 16),
                      Divider(height: 1, color: _borderColor),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => _openProject(project),
                            child: Text(
                              'Details',
                              style: GoogleFonts.nunito(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _mutedText,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: () => _openProject(project),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _primaryTeal,
                              foregroundColor: AppTheme.onNeon,
                              elevation: 0,
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Manage',
                              style: GoogleFonts.nunito(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, dynamic value, {bool isBudget = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: _primaryTeal),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: GoogleFonts.nunito(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.8,
                  color: _labelColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value?.toString() ?? '',
                style: GoogleFonts.nunito(
                  fontSize: isBudget ? 15 : 14,
                  fontWeight: isBudget ? FontWeight.w700 : FontWeight.w500,
                  color: isBudget ? _primaryTeal : _darkText,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressCard(Map<String, dynamic> project) {
    final budget = project['budget'];
    final budgetNum = budget is num ? budget.toDouble() : (double.tryParse(budget?.toString() ?? '') ?? 0);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  project['name']?.toString() ?? 'Төсөл',
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _darkText,
                  ),
                ),
              ),
              Icon(Icons.show_chart, color: _primaryTeal.withValues(alpha: 0.6), size: 20),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 140,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppTheme.onNeon,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _borderColor),
            ),
            child: CustomPaint(
              painter: _DottedGridPainter(),
              child: Center(
                child: RichText(
                  text: TextSpan(
                    children: [
                      TextSpan(
                        text: '$_progressPercent%',
                        style: GoogleFonts.nunito(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: _primaryTeal,
                        ),
                      ),
                      TextSpan(
                        text: ' PROGRESS',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _mutedText,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _buildStatBox('STATUS', ongoingTasks > 0 ? 'On Schedule' : 'Completed')),
              const SizedBox(width: 12),
              Expanded(child: _buildStatBox('BUDGET', _formatBudgetShort(budgetNum))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.onNeon,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.nunito(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: _labelColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: _darkText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlatformPerformanceCard() {
    final pending = (totalTasks - finishedTasks - ongoingTasks).clamp(0, totalTasks);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.neon, AppTheme.neonDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Platform Performance',
            style: GoogleFonts.nunito(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your tracked projects have reached $_progressPercent% operational efficiency this quarter. Great work, team.',
            style: GoogleFonts.nunito(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.85),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: _buildPerformanceStat('$totalProjects', 'ACTIVE')),
              _verticalDivider(),
              Expanded(child: _buildPerformanceStat('${pending.toString().padLeft(2, '0')}', 'PENDING')),
              _verticalDivider(),
              Expanded(child: _buildPerformanceStat(_formatBudgetShort(_totalBudget), 'VOLUME', large: true)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _verticalDivider() {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withValues(alpha: 0.25),
    );
  }

  Widget _buildPerformanceStat(String value, String label, {bool large = false}) {
    return Column(
      children: [
        Text(
          value,
          style: GoogleFonts.nunito(
            fontSize: large ? 22 : 20,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.8,
            color: Colors.white.withValues(alpha: 0.75),
          ),
        ),
      ],
    );
  }
}

class _DottedGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.borderColor
      ..strokeWidth = 1;

    const spacing = 16.0;
    for (var x = 0.0; x < size.width; x += spacing) {
      for (var y = 0.0; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 0.8, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
