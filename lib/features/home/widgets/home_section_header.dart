import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';

/// Shared lightweight section heading used across Home Hub content blocks.
class HomeSectionHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String? description;
  final Color accentEndColor;

  const HomeSectionHeader({
    super.key,
    required this.eyebrow,
    required this.title,
    this.description,
    this.accentEndColor = AppColors.secondary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(eyebrow, style: AppTypography.sectionBadge),
        const SizedBox(height: AppSpacing.xs - 2),
        Text(
          title,
          style: AppTypography.displayMedium.copyWith(fontSize: 22),
        ),
        const SizedBox(height: AppSpacing.xs),
        Container(
          width: 40,
          height: 3,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, accentEndColor],
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        if (description != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            description!,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}

