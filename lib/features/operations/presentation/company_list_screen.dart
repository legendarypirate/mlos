import 'package:flutter/material.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/utils/api_error_message.dart';
import 'package:skyradio/widgets/form_fields.dart';
import 'package:skyradio/widgets/list_row.dart';
import 'package:skyradio/widgets/screen_header.dart';

import '../data/operations_models.dart';
import '../data/operations_repository.dart';
import 'operations_widgets.dart';

class CompanyListScreen extends StatefulWidget {
  const CompanyListScreen({super.key});

  @override
  State<CompanyListScreen> createState() => _CompanyListScreenState();
}

class _CompanyListScreenState extends State<CompanyListScreen> {
  final _repo = const OperationsRepository();
  final _search = TextEditingController();
  List<OpsCompany> _items = const [];
  bool _loading = true;
  String? _error;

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

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _repo.listCompanies(search: _search.text.trim());
      if (!mounted) return;
      setState(() {
        _items = result.items;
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
        _error = 'Компани уншихад алдаа гарлаа';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return ColoredBox(
      color: AppTheme.screenBg,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const ScreenHeader(title: 'Компаниуд', showBack: true),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: TextField(
                controller: _search,
                onSubmitted: (_) => _load(),
                textInputAction: TextInputAction.search,
                style: appInputTextStyle,
                decoration: appInputDecoration(
                  hint: 'Нэр, регистрийн дугаар…',
                  prefixIcon: const Icon(Icons.search, size: 22),
                ),
              ),
            ),
            Expanded(
              child:
                  _loading
                      ? Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.accent,
                        ),
                      )
                      : _error != null
                      ? OpsError(message: _error!, onRetry: _load)
                      : _items.isEmpty
                      ? const OpsEmpty(title: 'Компани олдсонгүй')
                      : RefreshIndicator(
                        color: AppTheme.accent,
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: kOpsListPadding,
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final row = _items[index];
                            return ListRow(
                              icon: Icons.apartment_outlined,
                              title: row.name,
                              subtitle: 'Регистр · ${row.registrationNumber}',
                              showChevron: false,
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
