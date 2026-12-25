import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import 'package:skyradio/widgets/empty_state.dart';
import 'package:skyradio/widgets/main_button.dart';

import '../data/operations_models.dart';

Color typeColor(String type, {bool overdue = false}) {
  if (overdue) return const Color(0xFFEF4444);
  if (type == 'combined') return const Color(0xFFF97316);
  // Category colours (dot only, the word carries the meaning). No green.
  if (type == 'short') return const Color(0xFF7C3AED);
  return const Color(0xFF3B82F6);
}

class TypeBadge extends StatelessWidget {
  const TypeBadge({super.key, required this.type, this.overdue = false});

  final String type;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    // The type colour is only a dot; the word carries the meaning.
    final color = overdue ? AppTheme.danger : typeColor(type);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          overdue ? 'Хугацаа хэтэрсэн' : projectTypeLabel(type),
          style: GoogleFonts.onest(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: overdue ? AppTheme.danger : AppTheme.text,
          ),
        ),
      ],
    );
  }
}

const kOpsListPadding = EdgeInsets.fromLTRB(20, 4, 20, 24);
const kOpsListSeparator = 0.0;
const kOpsCardPadding = EdgeInsets.symmetric(horizontal: 0, vertical: 12);
const kOpsCardRadius = 0.0;

/// Flat list row: no card, a 1px line under it.
BoxDecoration opsListCardDecoration() => BoxDecoration(
      border: Border(bottom: BorderSide(color: AppTheme.line)),
    );

TextStyle opsListTitleStyle() => GoogleFonts.onest(
      fontSize: 16,
      height: 22 / 16,
      fontWeight: FontWeight.w700,
      color: AppTheme.text,
    );

TextStyle opsListMetaStyle({FontWeight fontWeight = FontWeight.w500}) =>
    GoogleFonts.onest(
      fontSize: 14,
      height: 20 / 14,
      fontWeight: fontWeight,
      color: AppTheme.muted,
    );

ButtonStyle get opsCompactFilledStyle => FilledButton.styleFrom(
      backgroundColor: AppTheme.accentFill,
      foregroundColor: AppTheme.onAccent,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      minimumSize: const Size(0, 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: GoogleFonts.onest(fontSize: 14, fontWeight: FontWeight.w700),
    );

ButtonStyle get opsCompactOutlinedStyle => OutlinedButton.styleFrom(
      foregroundColor: AppTheme.accent,
      side: BorderSide(color: AppTheme.accent, width: 1.5),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      minimumSize: const Size(0, 44),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: GoogleFonts.onest(fontSize: 14, fontWeight: FontWeight.w700),
    );

class OpsMetric extends StatelessWidget {
  const OpsMetric({super.key, required this.label, required this.value, this.dense = false});

  final String label;
  final String value;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 10 : 12,
        vertical: dense ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: AppTheme.segmentBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.onest(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.muted,
            ),
          ),
          SizedBox(height: dense ? 2 : 4),
          Text(
            value,
            style: GoogleFonts.onest(
              fontSize: dense ? 15 : 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class OpsEmpty extends StatelessWidget {
  const OpsEmpty({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: EmptyState(
          icon: Icons.folder_open_rounded,
          title: title,
          text: subtitle,
        ),
      ),
    );
  }
}

class OpsError extends StatelessWidget {
  const OpsError({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final retry = onRetry;
    if (retry != null) return ErrorRetry(message: message, onRetry: retry);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: EmptyState(icon: Icons.error_outline_rounded, title: message),
      ),
    );
  }
}

class ProjectCard extends StatelessWidget {
  const ProjectCard({super.key, required this.project, required this.onTap});

  final OpsProject project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final overdue = isOverdue(project.endDate);
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: opsListCardDecoration(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TypeBadge(type: project.type),
                if (overdue) TypeBadge(type: project.type, overdue: true),
                Text(
                  project.contractNo,
                  style: GoogleFonts.onest(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.muted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    project.name,
                    style: GoogleFonts.onest(
                      fontSize: 17,
                      height: 23 / 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.text,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              project.description ?? 'Тайлбар байхгүй',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: opsListMetaStyle(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OpsMetric(
                    dense: true,
                    label: 'Гэрээт хэмжээ',
                    value: formatTonnes(project.contractedVolume),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OpsMetric(
                    dense: true,
                    label: 'Хугацаа',
                    value:
                        '${formatYmd(project.startDate)} – ${formatYmd(project.endDate)}',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    project.tenderNo != null
                        ? 'Тендер · ${project.tenderNo}'
                        : 'Тендер · —',
                    style: opsListMetaStyle(),
                  ),
                ),
                Icon(
                  Icons.local_shipping_outlined,
                  size: 18,
                  color: AppTheme.muted,
                ),
                const SizedBox(width: 6),
                Text(
                  'Техник ${project.count.equipmentPool}',
                  style: opsListMetaStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One filter pill (44 high). Selected = accent fill, plus the label.
class OpsFilterChip extends StatelessWidget {
  const OpsFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    return Material(
      color: selected ? AppTheme.accentFill : AppTheme.segmentBg,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Center(
            widthFactor: 1,
            child: Text(
            label,
            style: GoogleFonts.onest(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: selected ? AppTheme.onAccent : AppTheme.text,
            ),
          ),
          ),
        ),
      ),
    );
  }
}

/// Flat label / value row with a 1px line. [stacked] puts long values under
/// the label.
class OpsInfoRow extends StatelessWidget {
  const OpsInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.stacked = false,
  });

  final String label;
  final String value;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    AppTheme.watch(context);
    final labelText = Text(
      label,
      style: GoogleFonts.onest(fontSize: 15, color: AppTheme.muted),
    );
    final valueText = Text(
      value,
      textAlign: stacked ? TextAlign.start : TextAlign.right,
      style: GoogleFonts.onest(
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w700,
        color: AppTheme.text,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: opsListCardDecoration(),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [labelText, const SizedBox(height: 4), valueText],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: labelText),
                const SizedBox(width: 12),
                Expanded(flex: 6, child: valueText),
              ],
            ),
    );
  }
}
