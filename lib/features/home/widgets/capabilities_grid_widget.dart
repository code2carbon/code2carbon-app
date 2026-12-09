import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import 'home_section_header.dart';

class CapabilitiesGridWidget extends StatelessWidget {
  const CapabilitiesGridWidget({super.key});

  static const _capabilities = [
    (
      title: 'Scope 1, 2 & 3 Tracking',
      desc:
          'Track direct combustion, purchased energy, and value-chain emissions across all GHG categories.',
      icon: Icons.timeline_rounded,
      color: AppColors.primary,
    ),
    (
      title: 'Automated Inventory',
      desc:
          'Activity data automatically flows into scope-classified inventories — no spreadsheets.',
      icon: Icons.auto_mode_rounded,
      color: AppColors.secondary,
    ),
    (
      title: 'Dashboard Analytics',
      desc:
          'Real-time KPIs, scope-wise breakdowns, monthly trends, and comparative benchmarking.',
      icon: Icons.bar_chart_rounded,
      color: AppColors.offset,
    ),
    (
      title: 'Report Generation',
      desc:
          'Generate audit-ready CO₂e reports aligned to ISO 14064-1 and ESG disclosure frameworks.',
      icon: Icons.description_outlined,
      color: Color(0xFF0D9488),
    ),
    (
      title: 'AI Recommendations',
      desc:
          'Context-aware reduction insights surfacing highest-impact decarbonization opportunities.',
      icon: Icons.lightbulb_outline_rounded,
      color: Color(0xFFD97706),
    ),
    (
      title: 'Institutional Governance',
      desc:
          'Role-based access, department-wise data ownership, and secure multi-campus audit trails.',
      icon: Icons.shield_outlined,
      color: Color(0xFF7C3AED),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeader(
          eyebrow: 'PLATFORM CAPABILITIES',
          title: 'Full Lifecycle Accounting',
          description:
              'Six purpose-built modules covering the full lifecycle — from data ingestion to standards-aligned reporting.',
        ),
        const SizedBox(height: AppSpacing.md + 2),

        // Intrinsic-height rows prevent card clipping when device font scales up
        for (int i = 0; i < _capabilities.length; i += 2) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _CapabilityCard(item: _capabilities[i])),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: _CapabilityCard(item: _capabilities[i + 1])),
              ],
            ),
          ),
          if (i + 2 < _capabilities.length) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _CapabilityCard extends StatelessWidget {
  final ({String title, String desc, IconData icon, Color color}) item;

  const _CapabilityCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm + 2),
            ),
            child: Icon(item.icon, color: item.color, size: 20),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item.title,
            style: AppTypography.labelLarge.copyWith(fontSize: 13.5),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            item.desc,
            style: AppTypography.bodySmall.copyWith(
              fontSize: 12,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
