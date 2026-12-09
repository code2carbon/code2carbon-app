import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';

class StandardsGridWidget extends StatelessWidget {
  const StandardsGridWidget({super.key});

  static const _standards = [
    (
      title: 'ISO 14064-1',
      subtitle: 'GHG quantification & reporting standard',
      icon: Icons.verified_user_outlined,
      color: AppColors.primary,
    ),
    (
      title: 'GHG Protocol',
      subtitle: 'Corporate accounting & reporting standard',
      icon: Icons.public_rounded,
      color: Color(0xFF0D9488),
    ),
    (
      title: 'IPCC Guidelines',
      subtitle: 'National GHG inventory methodologies',
      icon: Icons.analytics_outlined,
      color: AppColors.secondary,
    ),
    (
      title: 'Govt. Factors',
      subtitle: 'Regionally verified CO₂e coefficients',
      icon: Icons.assignment_turned_in_outlined,
      color: Color(0xFF7C3AED),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Text(
            'BUILT ON INTERNATIONALLY TRUSTED STANDARDS',
            style: AppTypography.sectionBadge,
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Intrinsic-height paired rows avoid fixed-aspect clipping on large font scales
        for (int i = 0; i < _standards.length; i += 2) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _StandardCard(item: _standards[i])),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: _StandardCard(item: _standards[i + 1])),
              ],
            ),
          ),
          if (i + 2 < _standards.length) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _StandardCard extends StatelessWidget {
  final ({String title, String subtitle, IconData icon, Color color}) item;

  const _StandardCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.xs),
            decoration: BoxDecoration(
              color: item.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.sm + 2),
            ),
            child: Icon(
              item.icon,
              color: item.color,
              size: 20,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            item.title,
            style: AppTypography.labelLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 3),
          Text(
            item.subtitle,
            style: AppTypography.bodySmall.copyWith(fontSize: 12),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
