import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';

class StatsOverviewWidget extends StatelessWidget {
  const StatsOverviewWidget({super.key});

  static const _stats = [
    (value: '3', label: 'Emission Scopes Covered'),
    (value: '20+', label: 'Emission Categories'),
    (value: '100%', label: 'Standards Based'),
    (value: '24/7', label: 'Data Access'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md + 2,
        vertical: AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        children: [
          Text(
            'PLATFORM AT A GLANCE',
            style: AppTypography.sectionBadge.copyWith(
              color: const Color(0xFF86EFAC),
            ),
          ),
          const SizedBox(height: AppSpacing.xs - 2),
          Text(
            'Built for institutional scale',
            style: AppTypography.displaySmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),

          for (int i = 0; i < _stats.length; i += 2) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _StatTile(stat: _stats[i])),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: _StatTile(stat: _stats[i + 1])),
                ],
              ),
            ),
            if (i + 2 < _stats.length) const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final ({String value, String label}) stat;

  const _StatTile({required this.stat});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.md - 2,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              stat.value,
              style: AppTypography.displayMedium.copyWith(
                color: const Color(0xFF86EFAC),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            stat.label,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
