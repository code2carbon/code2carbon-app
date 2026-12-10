import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../models/initiative_model.dart';

class InitiativeCard extends StatelessWidget {
  final InitiativeModel initiative;
  final ValueChanged<bool> onToggle;

  const InitiativeCard({
    super.key,
    required this.initiative,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final currencyFormat = NumberFormat.currency(symbol: '\$', decimalDigits: 0);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final animDuration = disableAnim ? Duration.zero : AppDurations.feedback;

    return Material(
      color: initiative.isSelected
          ? AppColors.primaryLight.withValues(alpha: 0.35)
          : AppColors.cardBg,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: () => onToggle(!initiative.isSelected),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: AnimatedContainer(
          duration: animDuration,
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(
              color: initiative.isSelected
                  ? AppColors.primary
                  : AppColors.borderSubtle,
              width: initiative.isSelected ? 1.6 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(
                      top: 2,
                      right: AppSpacing.sm,
                    ),
                    child: AnimatedContainer(
                      duration: animDuration,
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: initiative.isSelected
                            ? AppColors.primary
                            : AppColors.cardBg,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: initiative.isSelected
                              ? AppColors.primary
                              : AppColors.textMuted,
                          width: 1.6,
                        ),
                      ),
                      child: initiative.isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                initiative.title,
                                style: AppTypography.titleMedium.copyWith(
                                  fontSize: 15,
                                  color: initiative.isSelected
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.xs,
                                vertical: AppSpacing.xxs,
                              ),
                              decoration: BoxDecoration(
                                color: initiative.scopeColor
                                    .withValues(alpha: 0.12),
                                borderRadius:
                                    BorderRadius.circular(AppRadius.sm),
                              ),
                              child: Text(
                                initiative.scopeLabel,
                                style: AppTypography.meta.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: initiative.scopeColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xxs + 2),
                        Text(
                          initiative.description,
                          style: AppTypography.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(
                height: AppSpacing.lg,
                color: AppColors.borderDivider,
              ),
              Row(
                children: [
                  Expanded(
                    child: _MetaItem(
                      label: 'Est. CapEx',
                      value: currencyFormat.format(initiative.capEx),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _MetaItem(
                      label: 'Payback',
                      value: '~${initiative.paybackYears.toStringAsFixed(1)} Yrs',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _MetaItem(
                      label: 'Impact',
                      value: initiative.impactText,
                      isHighlight: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isHighlight;

  const _MetaItem({
    required this.label,
    required this.value,
    this.isHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.meta,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            fontWeight: FontWeight.w700,
            color: isHighlight ? AppColors.primary : AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
