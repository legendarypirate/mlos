import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';
import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/list_row.dart';

/// One department bucket for «pick department → pick employee» flows.
class DepartmentSlice {
  const DepartmentSlice({
    required this.key,
    required this.name,
    required this.count,
  });

  /// Stable key: department uuid or `_none` when unassigned.
  final String key;
  final String name;
  final int count;
}

const kUnassignedDepartmentKey = '_none';
const kUnassignedDepartmentLabel = 'Хэлтэсгүй';

List<DepartmentSlice> buildDepartmentSlices<T>({
  required Iterable<T> items,
  required String? Function(T item) departmentId,
  required String? Function(T item) departmentName,
}) {
  final counts = <String, int>{};
  final names = <String, String>{};

  for (final item in items) {
    final rawId = departmentId(item)?.trim();
    final key =
        rawId != null && rawId.isNotEmpty ? rawId : kUnassignedDepartmentKey;
    counts[key] = (counts[key] ?? 0) + 1;
    if (!names.containsKey(key)) {
      final label = departmentName(item)?.trim();
      names[key] = label != null && label.isNotEmpty
          ? label
          : kUnassignedDepartmentLabel;
    }
  }

  final slices = counts.entries
      .map(
        (e) => DepartmentSlice(
          key: e.key,
          name: names[e.key] ?? kUnassignedDepartmentLabel,
          count: e.value,
        ),
      )
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));
  return slices;
}

List<T> filterItemsByDepartmentKey<T>({
  required Iterable<T> items,
  required String departmentKey,
  required String? Function(T item) departmentId,
}) {
  return items.where((item) {
    final rawId = departmentId(item)?.trim();
    final key =
        rawId != null && rawId.isNotEmpty ? rawId : kUnassignedDepartmentKey;
    return key == departmentKey;
  }).toList();
}

class DepartmentPickerList extends StatelessWidget {
  const DepartmentPickerList({
    super.key,
    required this.slices,
    required this.onSelect,
  });

  final List<DepartmentSlice> slices;
  final ValueChanged<DepartmentSlice> onSelect;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    if (slices.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          EmptyState(
            icon: Icons.apartment_rounded,
            title: 'Хэлтэс олдсонгүй',
          ),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: slices.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              'Эхлээд хэлтэс сонгоно уу',
              style: GoogleFonts.onest(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.muted,
              ),
            ),
          );
        }
        final slice = slices[index - 1];
        return ListRow(
          icon: Icons.apartment_rounded,
          title: slice.name,
          subtitle: '${slice.count} ажилтан',
          minHeight: 64,
          onTap: () => onSelect(slice),
        );
      },
    );
  }
}
