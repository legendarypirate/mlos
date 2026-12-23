import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:skyradio/color/color.dart';

import '../data/operations_models.dart';

Color typeColor(String type, {bool overdue = false}) {
  if (overdue) return const Color(0xFFEF4444);
  if (type == 'combined') return const Color(0xFFF97316);
  if (type == 'short') return const Color(0xFF10B981);
  return const Color(0xFF3B82F6);
}

class TypeBadge extends StatelessWidget {
  const TypeBadge({super.key, required this.type, this.overdue = false});

  final String type;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final color = typeColor(type, overdue: overdue);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        overdue ? 'Хугацаа хэтэрсэн' : projectTypeLabel(type),
        style: GoogleFonts.nunito(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

const kOpsListPadding = EdgeInsets.fromLTRB(16, 8, 16, 20);
const kOpsListSeparator = 6.0;
const kOpsCardPadding = EdgeInsets.symmetric(horizontal: 10, vertical: 8);
const kOpsCardRadius = 10.0;

BoxDecoration opsListCardDecoration() => BoxDecoration(
      color: AppTheme.cardBg,
      borderRadius: BorderRadius.circular(kOpsCardRadius),
      border: Border.all(color: AppTheme.borderColor),
    );

TextStyle opsListTitleStyle() => GoogleFonts.nunito(
      fontSize: 14,
      fontWeight: FontWeight.w800,
      color: AppTheme.darkText,
    );

TextStyle opsListMetaStyle({FontWeight fontWeight = FontWeight.w600}) =>
    GoogleFonts.nunito(
      fontSize: 11,
      fontWeight: fontWeight,
      color: AppTheme.mutedText,
    );

ButtonStyle get opsCompactFilledStyle => FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      minimumSize: const Size(0, 30),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w700),
    );

ButtonStyle get opsCompactOutlinedStyle => OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      minimumSize: const Size(0, 30),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      textStyle: GoogleFonts.nunito(fontSize: 11, fontWeight: FontWeight.w700),
    );

class OpsMetric extends StatelessWidget {
  const OpsMetric({super.key, required this.label, required this.value, this.dense = false});

  final String label;
  final String value;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 8 : 10,
        vertical: dense ? 6 : 8,
      ),
      decoration: BoxDecoration(
        color: AppTheme.screenBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: GoogleFonts.nunito(
              fontSize: dense ? 9 : 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: AppTheme.mutedText,
            ),
          ),
          SizedBox(height: dense ? 2 : 4),
          Text(
            value,
            style: GoogleFonts.nunito(
              fontSize: dense ? 12 : 13,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkText,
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.folder_open_rounded, size: 42, color: AppTheme.mutedText),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkText,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.mutedText,
                ),
              ),
            ],
          ],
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.mutedText,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              TextButton(onPressed: onRetry, child: const Text('Дахин оролдох')),
            ],
          ],
        ),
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
    final overdue = isOverdue(project.endDate);
    final color = typeColor(project.type, overdue: overdue);
    return Material(
      color: AppTheme.cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                constraints: const BoxConstraints(minHeight: 120),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.horizontal(
                    left: Radius.circular(16),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          TypeBadge(type: project.type),
                          if (overdue) TypeBadge(type: project.type, overdue: true),
                          Text(
                            project.contractNo,
                            style: GoogleFonts.nunito(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.mutedText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        project.name,
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        project.description ?? 'Тайлбар байхгүй',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.nunito(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.mutedText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OpsMetric(
                              label: 'Гэрээт хэмжээ',
                              value: formatTonnes(project.contractedVolume),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OpsMetric(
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
                              style: GoogleFonts.nunito(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.mutedText,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.local_shipping_outlined,
                            size: 14,
                            color: AppTheme.mutedText,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Техник ${project.count.equipmentPool}',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.mutedText,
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
}
