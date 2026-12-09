import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import 'eco_scene_graphic.dart';

class HeroBannerWidget extends StatelessWidget {
  final VoidCallback onExplore;
  final VoidCallback onMethodology;

  const HeroBannerWidget({
    super.key,
    required this.onExplore,
    required this.onMethodology,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Live Status Pill
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs + 1,
          ),
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.22),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.xs - 1),
              Flexible(
                child: Text(
                  'Institutional Sustainability Platform',
                  style: AppTypography.sectionBadge,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Hero Title
        RichText(
          text: TextSpan(
            style: AppTypography.displayLarge.copyWith(
              fontSize: 28,
              letterSpacing: -0.6,
              height: 1.2,
            ),
            children: const [
              TextSpan(text: 'Measure, Report &\n'),
              TextSpan(
                text: 'Reduce Carbon Emissions',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),

        // Subtitle
        Text(
          'Code2Carbon helps educational institutions measure, analyze, and report Scope 1, 2, and 3 greenhouse gas emissions using internationally recognized methodologies.',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Standard badges row
        const Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            _HeroBadge(label: 'ISO 14064-1'),
            _HeroBadge(label: 'GHG Protocol'),
            _HeroBadge(label: 'Scope 1 · 2 · 3'),
            _HeroBadge(label: 'CO₂e Reporting'),
          ],
        ),
        const SizedBox(height: AppSpacing.md + 2),

        // CTA Buttons — Placed above the illustration so actions are immediately visible
        LayoutBuilder(
          builder: (context, constraints) {
            final isNarrow = constraints.maxWidth < 330;
            final exploreBtn = AppButton.primary(
              label: 'Explore Platform',
              icon: Icons.arrow_forward_rounded,
              onPressed: onExplore,
            );
            final methodologyBtn = AppButton.outlined(
              label: 'Methodology',
              expand: true,
              onPressed: onMethodology,
            );

            if (isNarrow) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  exploreBtn,
                  const SizedBox(height: AppSpacing.sm),
                  methodologyBtn,
                ],
              );
            }

            return Row(
              children: [
                Expanded(flex: 3, child: exploreBtn),
                const SizedBox(width: AppSpacing.sm),
                Expanded(flex: 2, child: methodologyBtn),
              ],
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),

        // Animated Eco Scene
        const EcoSceneGraphic(),
      ],
    );
  }
}

class _HeroBadge extends StatelessWidget {
  final String label;

  const _HeroBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm - 2,
        vertical: AppSpacing.xxs + 1,
      ),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.primary,
            size: 14,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: AppTypography.meta.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
