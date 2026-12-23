import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/utils/api_error_message.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/operations_models.dart';
import '../data/operations_repository.dart';
import 'operations_widgets.dart';
import 'project_detail_screen.dart';

class ProjectListScreen extends StatefulWidget {
  const ProjectListScreen({super.key});

  @override
  State<ProjectListScreen> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends State<ProjectListScreen> {
  final _repo = const OperationsRepository();
  final _search = TextEditingController();
  List<OpsProject> _items = const [];
  bool _loading = true;
  String? _error;
  String? _type;
  int _page = 1;
  int _totalPages = 1;

  static const _types = [
    (null, 'Бүгд'),
    ('long', 'Урт'),
    ('short', 'Богино'),
    ('combined', 'Хосолсон'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _repo.listProjects(
        page: page,
        search: _search.text.trim(),
        type: _type,
      );
      if (!mounted) return;
      setState(() {
        _items = result.items;
        _page = result.page;
        _totalPages = result.totalPages == 0 ? 1 : result.totalPages;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Төсөл уншихад алдаа гарлаа';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'ТӨСӨЛ', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: TextField(
                controller: _search,
                onSubmitted: (_) => _load(),
                decoration: InputDecoration(
                  hintText: 'Нэр, гэрээний дугаар…',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.tune, size: 20),
                    onPressed: () => _load(),
                  ),
                  filled: true,
                  fillColor: AppTheme.cardBg,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppTheme.borderColor),
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                children: [
                  for (final item in _types) ...[
                    ChoiceChip(
                      label: Text(item.$2),
                      selected: _type == item.$1,
                      onSelected: (_) {
                        setState(() => _type = item.$1);
                        _load();
                      },
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child:
                  _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                      ? OpsError(message: _error!, onRetry: _load)
                      : _items.isEmpty
                      ? const OpsEmpty(
                        title: 'Төсөл олдсонгүй',
                        subtitle: 'Одоогоор бүртгэгдсэн төсөл байхгүй.',
                      )
                      : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          itemCount: _items.length + (_totalPages > 1 ? 1 : 0),
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            if (index == _items.length) {
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                    onPressed:
                                        _page > 1
                                            ? () => _load(page: _page - 1)
                                            : null,
                                    icon: const Icon(Icons.chevron_left),
                                  ),
                                  Text(
                                    '$_page / $_totalPages',
                                    style: GoogleFonts.nunito(
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.mutedText,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed:
                                        _page < _totalPages
                                            ? () => _load(page: _page + 1)
                                            : null,
                                    icon: const Icon(Icons.chevron_right),
                                  ),
                                ],
                              );
                            }
                            final project = _items[index];
                            return ProjectCard(
                              project: project,
                              onTap: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder:
                                        (_) => ProjectDetailScreen(
                                          projectId: project.id,
                                        ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
            ),
          ],
        ),
      ),
    );
  }
}
