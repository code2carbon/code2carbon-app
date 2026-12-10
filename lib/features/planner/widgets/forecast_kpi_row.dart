import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';

class ForecastKpiRow extends StatelessWidget {
  final double reductionTons;
  final double reductionPct;
  final double totalCapEx;
  final double avgPayback;

  const ForecastKpiRow({
    super.key,
    required this.reductionTons,
    required this.reductionPct,
    required this.totalCapEx,
    required this.avgPayback,
  });

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.compactSimpleCurrency();

    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: AppSpacing.sm,
      mainAxisSpacing: AppSpacing.sm,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.42,
      children: [
        _KpiCard(
          label: 'Planned Reduction',
          value: reductionTons.toStringAsFixed(2),
          unit: 'tCO₂e/yr',
          color: AppColors.primary,
        ),
        _KpiCard(
          label: 'Reduction Share',
          value: reductionPct.toStringAsFixed(0),
          unit: '%',
          color: AppColors.offset,
        ),
        _KpiCard(
          label: 'Cumulative CapEx',
          value: currency.format(totalCapEx),
          unit: 'USD',
          color: AppColors.textPrimary,
        ),
        _KpiCard(
          label: 'Est. Payback Period',
          value: avgPayback.toStringAsFixed(1),
          unit: 'years',
          color: AppColors.secondary,
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color color;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.cardBg,
      borderColor: AppColors.borderSubtle,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppTypography.meta.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: AppTypography.displaySmall.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 19,
                  ),
                ),
                const SizedBox(width: AppSpacing.xxs),
                Text(
                  unit,
                  style: AppTypography.meta.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
