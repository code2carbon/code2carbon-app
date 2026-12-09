import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../models/dashboard_data_model.dart';

class EmissionSourcesBreakdown extends StatelessWidget {
  final List<EmissionCategoryItem> categories;

  const EmissionSourcesBreakdown({
    super.key,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Emission Hotspots', style: AppTypography.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      'Institutional carbon intensity ranked by source',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.scope1Light,
                  borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                ),
                child: const Icon(
                  Icons.local_fire_department_outlined,
                  color: AppColors.scope1,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md + 2),

          if (categories.isEmpty)
            AppCard(
              backgroundColor: AppColors.cardBg,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                'No emission sources logged yet for this reporting period.',
                style: AppTypography.bodySmall,
              ),
            )
          else
            for (int index = 0; index < categories.length; index++) ...[
              _HotspotItem(cat: categories[index]),
              if (index + 1 < categories.length)
                const SizedBox(height: AppSpacing.sm + 2),
            ],
        ],
      );
  }
}

class _HotspotItem extends StatelessWidget {
  final EmissionCategoryItem cat;

  const _HotspotItem({required this.cat});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: cat.scopeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(cat.icon, size: 17, color: cat.scopeColor),
            ),
            const SizedBox(width: AppSpacing.sm - 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cat.name,
                    style: AppTypography.labelLarge.copyWith(fontSize: 13.5),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${cat.tons < 10 ? cat.tons.toStringAsFixed(2) : cat.tons.toStringAsFixed(1)} tCO₂e · ${cat.percentage.toStringAsFixed(0)}% of total',
                    style: AppTypography.meta,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs + 2,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: cat.scopeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                cat.scope,
                style: AppTypography.meta.copyWith(
                  fontWeight: FontWeight.w700,
                  color: cat.scopeColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: LinearProgressIndicator(
            value: (cat.percentage / 100.0).clamp(0.0, 1.0),
            backgroundColor: AppColors.surfaceSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(cat.scopeColor),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}
