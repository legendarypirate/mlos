import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../color/color.dart';
import '../services/api_client.dart';
import '../widgets/screen_header.dart';

final List<Map<String, dynamic>> mockTasks = [
  {
    "id": 1,
    "project_id": 1,
    "milestone_id": 2,
    "name": "Суурийн зураг гаргах",
    "status": "ToDo",
    "description": "AutoCAD дээр суурийн зураг зурна",
    "due_date": "2025-11-10T00:00:00.000Z",
    "priority": "high",
    "milestone": "Customer Approval"
  },
  {
    "id": 2,
    "project_id": 1,
    "milestone_id": 2,
    "name": "Газрын тэгшилгээ хийх",
    "status": "In Progress",
    "description": "Бульдозер ажиллаж байна",
    "due_date": "2025-11-15T00:00:00.000Z",
    "priority": "medium",
    "milestone": "Site Ready"
  },
  {
    "id": 3,
    "project_id": 1,
    "milestone_id": 2,
    "name": "Бетон цутгах",
    "status": "Done",
    "description": "3 хоногийн өмнө цутгасан",
    "due_date": "2025-11-01T00:00:00.000Z",
    "priority": "low",
    "milestone": "Foundation Complete"
  }
];

class ProjectDetailPage extends StatefulWidget {
  final Map<String, dynamic> project;
  const ProjectDetailPage({super.key, required this.project});

  @override
  State<ProjectDetailPage> createState() => _ProjectDetailPageState();
}

class _ProjectDetailPageState extends State<ProjectDetailPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> tasks = mockTasks;
  List<Map<String, String>> materials = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    fetchTasks();
    fetchMaterials();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> fetchMaterials() async {
    final response = await ApiClient.get('/api/item');

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      final List<dynamic> itemList = jsonData['data'];

      setState(() {
        materials = itemList.map<Map<String, String>>((item) => {
          'name': item['item'] ?? '',
          'status': item['status'] ?? '',
          'quantity': item['quantity'].toString(),
          'unit': item['unit'] ?? '',
        }).toList();
        isLoading = false;
      });
    } else {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchTasks() async {
    final response = await ApiClient.get('/api/task');

    if (response.statusCode == 200) {
      final jsonData = json.decode(response.body);
      final List<dynamic> taskList = jsonData['data'];

      setState(() {
        tasks = taskList.map<Map<String, dynamic>>((task) => {
          "id": task["id"],
          "project_id": task["project_id"],
          "milestone_id": task["milestone_id"],
          "name": task["name"],
          "description": task["detail"] ?? '',
          "status": task["status"],
          "due_date": task["due_date"],
          "priority": task["priority"],
          "milestone": task["milestone"],
        }).toList();
      });
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Хүсэлт илгээгдсэн':
      case 'ToDo':
        return AppTheme.goldAccent;
      case 'Санхүүгээс зөвшөөрсөн':
      case 'In Progress':
        return AppTheme.primaryTeal;
      case 'Олголт хийгдсэн':
      case 'Done':
        return AppTheme.finishedGreen;
      default:
        return AppTheme.mutedText;
    }
  }

  void _showTaskDetailSheet(Map<String, dynamic> task) {
    final descController = TextEditingController(text: task['description']);
    String selectedStatus = task['status'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Таскны дэлгэрэнгүй', style: AppTheme.cardTitle.copyWith(fontSize: 18)),
            const SizedBox(height: 16),
            Text('ТӨЛӨВ', style: AppTheme.labelStyle),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: selectedStatus,
              decoration: AppTheme.inputDecoration(hint: ''),
              items: ['ToDo', 'In Progress', 'Done']
                  .map((status) => DropdownMenuItem(value: status, child: Text(status)))
                  .toList(),
              onChanged: (value) => selectedStatus = value!,
            ),
            const SizedBox(height: 12),
            Text('ТАЙЛБАР', style: AppTheme.labelStyle),
            const SizedBox(height: 8),
            TextField(
              controller: descController,
              maxLines: 3,
              style: GoogleFonts.nunito(fontSize: 15, color: AppTheme.darkText),
              decoration: AppTheme.inputDecoration(hint: 'Тайлбар...'),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                style: AppTheme.primaryButtonStyle,
                onPressed: () {
                  setState(() {
                    task['status'] = selectedStatus;
                    task['description'] = descController.text;
                  });
                  Navigator.pop(context);
                },
                child: Text(
                  'ХАДГАЛАХ',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AppTheme.onNeon,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskCard(Map<String, dynamic> task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: AppTheme.cardDecoration(radius: 14),
      child: ListTile(
        onTap: () => _showTaskDetailSheet(task),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        title: Text(
          task['name'],
          style: GoogleFonts.nunito(fontWeight: FontWeight.w700, color: AppTheme.darkText),
        ),
        subtitle: Text(
          task['description'],
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _statusColor(task['status']).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            task['status'],
            style: GoogleFonts.nunito(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _statusColor(task['status']),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMaterialCard(Map<String, String> material) {
    final status = material['status'] ?? '';
    final name = material['name'] ?? '';
    final quantity = material['quantity'] ?? '';
    final unit = material['unit'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: AppTheme.cardDecoration(radius: 14),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        title: Text(name, style: GoogleFonts.nunito(fontWeight: FontWeight.w700, color: AppTheme.darkText)),
        subtitle: Text(
          'Тоо хэмжээ: $quantity $unit',
          style: GoogleFonts.nunito(fontSize: 13, color: AppTheme.mutedText),
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _statusColor(status).withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            status,
            style: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w600, color: _statusColor(status)),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryTeal),
          const SizedBox(width: 10),
          Text(
            '$label: ',
            style: GoogleFonts.nunito(fontWeight: FontWeight.w600, fontSize: 14, color: AppTheme.labelColor),
          ),
          Expanded(
            child: Text(value ?? '', style: GoogleFonts.nunito(fontSize: 14, color: AppTheme.darkText)),
          ),
        ],
      ),
    );
  }

  void _showOrderSheet() {
    final nameController = TextEditingController();
    final qtyController = TextEditingController();
    final unitController = TextEditingController();
    final project = widget.project;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Шинэ захиалга үүсгэх', style: AppTheme.cardTitle.copyWith(fontSize: 18)),
            const SizedBox(height: 16),
            Text('БАРААНЫ НЭР', style: AppTheme.labelStyle),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              style: GoogleFonts.nunito(fontSize: 15, color: AppTheme.darkText),
              decoration: AppTheme.inputDecoration(hint: 'Барааны нэр'),
            ),
            const SizedBox(height: 12),
            Text('ТОО ХЭМЖЭЭ', style: AppTheme.labelStyle),
            const SizedBox(height: 8),
            TextField(
              controller: qtyController,
              keyboardType: TextInputType.number,
              style: GoogleFonts.nunito(fontSize: 15, color: AppTheme.darkText),
              decoration: AppTheme.inputDecoration(hint: '0'),
            ),
            const SizedBox(height: 12),
            Text('НЭГЖ', style: AppTheme.labelStyle),
            const SizedBox(height: 8),
            TextField(
              controller: unitController,
              style: GoogleFonts.nunito(fontSize: 15, color: AppTheme.darkText),
              decoration: AppTheme.inputDecoration(hint: 'ш, м, тн...'),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                style: AppTheme.primaryButtonStyle,
                onPressed: () async {
                  final name = nameController.text.trim();
                  final qty = qtyController.text.trim();
                  final unit = unitController.text.trim();

                  if (name.isEmpty || qty.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Бүх талбарыг бөглөнө үү'), backgroundColor: Colors.red),
                    );
                    return;
                  }

                  final prefs = await SharedPreferences.getInstance();
                  final userId = prefs.getInt('user_id');
                  if (userId == null) return;

                  try {
                    final response = await ApiClient.post(
                      '/api/item',
                      body: {
                        'item': name,
                        'quantity': qty,
                        'unit': unit,
                        'project_id': project['id'],
                        'user_id': userId,
                        'status': 'pending',
                      },
                    );

                    if (response.statusCode == 201 || response.statusCode == 200) {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Материал амжилттай илгээгдлээ'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Алдаа гарлаа: ${response.statusCode}'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Сервертэй холбогдож чадсангүй'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                child: Text(
                  'ЗАХИАЛГА ӨГӨХ',
                  style: GoogleFonts.nunito(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                    color: AppTheme.onNeon,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final project = widget.project;

    return Scaffold(
      backgroundColor: AppTheme.screenBg,
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(
              title: (project['name'] ?? 'ТӨСӨЛ').toString().toUpperCase(),
              showBack: true,
            ),
            Container(
              color: AppTheme.cardBg,
              child: TabBar(
                controller: _tabController,
                labelColor: AppTheme.primaryTeal,
                unselectedLabelColor: AppTheme.mutedText,
                indicatorColor: AppTheme.primaryTeal,
                indicatorWeight: 3,
                labelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w700, fontSize: 13),
                unselectedLabelStyle: GoogleFonts.nunito(fontWeight: FontWeight.w500, fontSize: 13),
                tabs: const [
                  Tab(text: 'Дэлгэрэнгүй'),
                  Tab(text: 'Таскууд'),
                  Tab(text: 'Материал'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: AppTheme.cardDecoration(),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Төслийн мэдээлэл', style: AppTheme.cardTitle),
                          const SizedBox(height: 12),
                          _buildDetailRow(Icons.location_on_outlined, 'Байршил', project['location']),
                          _buildDetailRow(Icons.flag_outlined, 'Зорилго', project['purpose']),
                          _buildDetailRow(Icons.engineering_outlined, 'Инженер', project['engineer']),
                          _buildDetailRow(Icons.attach_money, 'Төсөв', project['budget']?.toString()),
                          _buildDetailRow(Icons.groups_outlined, 'Ажилчид', '${project['staff']} хүн'),
                          _buildDetailRow(Icons.construction_outlined, 'Тоног төхөөрөмж', project['equipment']),
                        ],
                      ),
                    ),
                  ),
                  ListView(
                    padding: const EdgeInsets.all(20),
                    children: tasks.map(_buildTaskCard).toList(),
                  ),
                  Stack(
                    children: [
                      isLoading
                          ? const Center(child: CircularProgressIndicator(color: AppTheme.goldAccent))
                          : materials.isEmpty
                              ? Center(
                                  child: Text(
                                    'Материал олдсонгүй',
                                    style: GoogleFonts.nunito(color: AppTheme.mutedText),
                                  ),
                                )
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 80),
                                  itemCount: materials.length,
                                  itemBuilder: (context, index) => _buildMaterialCard(materials[index]),
                                ),
                      Positioned(
                        bottom: 20,
                        right: 20,
                        child: FloatingActionButton.extended(
                          onPressed: _showOrderSheet,
                          backgroundColor: AppTheme.primaryTeal,
                          icon: Icon(Icons.add_shopping_cart, color: AppTheme.onNeon),
                          label: Text(
                            'Захиалга үүсгэх',
                            style: GoogleFonts.nunito(color: AppTheme.onNeon, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
