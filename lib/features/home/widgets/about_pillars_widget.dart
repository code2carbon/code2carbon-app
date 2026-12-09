import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import 'home_section_header.dart';

class AboutPillarsWidget extends StatelessWidget {
  const AboutPillarsWidget({super.key});

  static const _pillars = [
    (
      title: 'Institutional Data Collection',
      description:
          'Centralize electricity, diesel, petrol, LPG, water, paper, waste, refrigerant, and business-travel data from every department in one secure ledger.',
      icon: Icons.layers_outlined,
      color: AppColors.primary,
      bgColor: AppColors.primaryLight,
    ),
    (
      title: 'Standards-Based Assessment',
      description:
          'Convert activity data into precise CO₂e emissions using ISO 14064-1, GHG Protocol, IPCC guidelines, and government-published emission factors.',
      icon: Icons.track_changes_rounded,
      color: AppColors.secondary,
      bgColor: AppColors.secondaryLight,
    ),
    (
      title: 'Actionable Reporting',
      description:
          'Generate scope-wise carbon inventories, executive dashboards, and audit-ready reports aligned to net-zero and sustainability disclosure frameworks.',
      icon: Icons.insights_rounded,
      color: AppColors.offset,
      bgColor: AppColors.offsetLight,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeader(
          eyebrow: 'UNDERSTANDING EMISSIONS',
          title: 'Why Code2Carbon?',
          description:
              'Code2Carbon enables educational institutions to measure, analyze, and report greenhouse gas emissions in accordance with internationally recognized standards.',
        ),
        const SizedBox(height: AppSpacing.md + 2),
        for (int i = 0; i < _pillars.length; i++) ...[
          _PillarRow(pillar: _pillars[i]),
          if (i + 1 < _pillars.length) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _PillarRow extends StatelessWidget {
  final ({
    String title,
    String description,
    IconData icon,
    Color color,
    Color bgColor,
  }) pillar;

  const _PillarRow({required this.pillar});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: pillar.bgColor,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Icon(pillar.icon, color: pillar.color, size: 22),
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pillar.title,
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                pillar.description,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
