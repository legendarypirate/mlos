import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../color/color.dart';
import '../services/api_client.dart';
import '../services/notification_inbox_store.dart';
import '../widgets/notification_bell_button.dart';

class AccidentReport {
  final int id;
  final String location;
  final String description;
  final DateTime createdAt;

  AccidentReport({
    required this.id,
    required this.location,
    required this.description,
    required this.createdAt,
  });

  factory AccidentReport.fromJson(Map<String, dynamic> json) {
    return AccidentReport(
      id: json['id'],
      location: json['location'] ?? '',
      description: json['description'] ?? '',
      createdAt: DateTime.parse(json['createdAt']),
    );
  }
}

class NotificationModel {
  final String id;
  final String title;
  final String description;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.title,
    required this.description,
    required this.createdAt,
  });
}

class Hab extends StatefulWidget {
  final String username;
  Hab({required this.username});

  @override
  State<Hab> createState() => _HabState();
}

class _HabState extends State<Hab> with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController locationController = TextEditingController();
  final TextEditingController descriptionController = TextEditingController();
  late Future<List<AccidentReport>> futureReports;
  late Future<List<NotificationModel>> futureNotifications;
  late TabController _tabController;

  List<Map<String, String>> reports = [];
  String? profileImageUrl;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    futureNotifications = fetchNotifications();
    futureReports = fetchReports();
    _loadProfile();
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

  @override
  void dispose() {
    _tabController.dispose();
    locationController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<List<AccidentReport>> fetchReports() async {
    final response = await ApiClient.get('/api/accident');

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final List<dynamic> reportsJson = data['data'];
      return reportsJson.map((json) => AccidentReport.fromJson(json)).toList();
    } else {
      throw Exception('Failed to load accident reports');
    }
  }

  Future<List<NotificationModel>> fetchNotifications() async {
    final items = await NotificationInboxStore.instance.fetchLast();
    return items
        .map(
          (row) => NotificationModel(
            id: row.id,
            title: row.title,
            description: row.body,
            createdAt: row.createdAt,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _buildHeader(),
            Container(
              color: AppTheme.cardBg,
              child: TabBar(
                controller: _tabController,
                isScrollable: true,
                labelColor: AppTheme.primaryTeal,
                unselectedLabelColor: AppTheme.mutedText,
                indicatorColor: AppTheme.primaryTeal,
                indicatorWeight: 3,
                labelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 13),
                unselectedLabelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w500, fontSize: 13),
                tabs: const [
                  Tab(text: 'Зааврууд'),
                  Tab(text: 'Ослын дуудлага'),
                  Tab(text: 'Миний бүртгэл'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildInstructionsTab(),
                  _buildReportFormTab(),
                  _buildMyReportsTab(),
                ],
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
          const NotificationBellButton(),
          Expanded(
            child: Text(
              'Аюулгүй байдал',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.primaryTeal,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.lightTeal,
              backgroundImage: profileImageUrl != null && profileImageUrl!.isNotEmpty
                  ? NetworkImage(profileImageUrl!)
                  : null,
              child: profileImageUrl == null || profileImageUrl!.isEmpty
                  ? const Icon(Icons.person_outline, color: AppTheme.primaryTeal, size: 20)
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionsTab() {
    return FutureBuilder<List<NotificationModel>>(
      future: futureNotifications,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.goldAccent));
        } else if (snapshot.hasError) {
          return Center(
            child: Text('Алдаа гарлаа', style: GoogleFonts.nunito(color: AppTheme.mutedText)),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Text('Заавар алга байна', style: GoogleFonts.nunito(color: AppTheme.mutedText)),
          );
        }

        final notifications = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: notifications.length,
          itemBuilder: (context, index) {
            final n = notifications[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _instructionCard(n.title.trim(), n.description),
            );
          },
        );
      },
    );
  }

  Widget _buildReportFormTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: AppTheme.cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Ослын дуудлага', style: AppTheme.cardTitle),
              const SizedBox(height: 4),
              Text(
                'Ослын мэдээллээ бүртгэнэ үү',
                style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText),
              ),
              const SizedBox(height: 20),
              Text('ОСЛЫН БАЙРШИЛ', style: AppTheme.labelStyle),
              const SizedBox(height: 8),
              TextFormField(
                controller: locationController,
                style: GoogleFonts.nunito(fontSize: 15, color: AppTheme.darkText),
                decoration: AppTheme.inputDecoration(
                  hint: 'Байршил оруулна уу',
                  prefixIcon: Icon(Icons.location_on_outlined, color: AppTheme.navInactive, size: 20),
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Байршил оруулна уу' : null,
              ),
              const SizedBox(height: 16),
              Text('ТАЙЛБАР', style: AppTheme.labelStyle),
              const SizedBox(height: 8),
              TextFormField(
                controller: descriptionController,
                maxLines: 4,
                style: GoogleFonts.nunito(fontSize: 15, color: AppTheme.darkText),
                decoration: AppTheme.inputDecoration(
                  hint: 'Тайлбар бичнэ үү...',
                  prefixIcon: Icon(Icons.description_outlined, color: AppTheme.navInactive, size: 20),
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Тайлбар оруулна уу' : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 44,
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _submitReport,
                  style: AppTheme.primaryButtonStyle,
                  icon: Icon(Icons.report_outlined, color: AppTheme.onNeon, size: 20),
                  label: Text(
                    'БҮРТГЭХ',
                    style: GoogleFonts.nunito(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                      color: AppTheme.onNeon,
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

  Future<void> _submitReport() async {
    if (!_formKey.currentState!.validate()) return;

    final location = locationController.text;
    final description = descriptionController.text;
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt('user_id');

    try {
      final response = await ApiClient.post(
        '/api/accident',
        body: {
          'location': location,
          'description': description,
          'status': 1,
          'user_id': userId,
        },
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          reports.add({'location': location, 'description': description});
          locationController.clear();
          descriptionController.clear();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Амжилттай бүртгэгдлээ'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Бүртгэхэд алдаа гарлаа'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Сүлжээний алдаа: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Widget _buildMyReportsTab() {
    return FutureBuilder<List<AccidentReport>>(
      future: futureReports,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: AppTheme.goldAccent));
        } else if (snapshot.hasError) {
          return Center(
            child: Text('Алдаа гарлаа', style: GoogleFonts.nunito(color: AppTheme.mutedText)),
          );
        } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
            child: Text('Ослын бүртгэл алга байна', style: GoogleFonts.nunito(color: AppTheme.mutedText)),
          );
        }

        final reportList = snapshot.data!;
        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: reportList.length,
          itemBuilder: (context, index) {
            final report = reportList[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Container(
                decoration: AppTheme.cardDecoration(radius: 14),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.lightTeal,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.warning_amber_rounded, color: AppTheme.primaryTeal, size: 22),
                  ),
                  title: Text(
                    report.location,
                    style: GoogleFonts.nunito(fontWeight: FontWeight.w700, color: AppTheme.darkText),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Text(report.description, style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText)),
                      const SizedBox(height: 4),
                      Text(
                        'Цаг: ${DateFormat('yyyy-MM-dd HH:mm').format(report.createdAt)}',
                        style: GoogleFonts.nunito(fontSize: 11, color: AppTheme.labelColor),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _instructionCard(String title, String content) {
    return Container(
      decoration: AppTheme.cardDecoration(radius: 14),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.lightTeal,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.security, color: AppTheme.primaryTeal, size: 22),
        ),
        title: Text(
          title,
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700, color: AppTheme.darkText),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(content, style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText)),
        ),
      ),
    );
  }
}
