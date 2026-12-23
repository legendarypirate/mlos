import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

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
    if (slices.isEmpty) {
      return Center(
        child: Text(
          'Хэлтэс олдсонгүй',
          style: GoogleFonts.nunito(color: AppTheme.mutedText),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: slices.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Text(
            'Эхлээд хэлтэс сонгоно уу',
            style: GoogleFonts.nunito(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppTheme.neon,
            ),
          );
        }
        final slice = slices[index - 1];
        return Material(
          color: AppTheme.cardBg,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: () => onSelect(slice),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.neon.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: AppTheme.neon,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slice.name,
                          style: GoogleFonts.nunito(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: AppTheme.darkText,
                          ),
                        ),
                        Text(
                          '${slice.count} ажилтан',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: AppTheme.mutedText),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
