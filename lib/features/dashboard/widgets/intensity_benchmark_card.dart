import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../models/dashboard_data_model.dart';

class IntensityBenchmarkCard extends StatelessWidget {
  final DashboardDataModel data;
  final VoidCallback onOpenAuditSimulator;
  final VoidCallback onOpenCalculator;

  const IntensityBenchmarkCard({
    super.key,
    required this.data,
    required this.onOpenAuditSimulator,
    required this.onOpenCalculator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Intensity Benchmarks',
                      style: AppTypography.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Normalized per-capita & spatial metrics',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: AppBadge(
                  label: data.esgGrade,
                  icon: Icons.star_rounded,
                  tone: AppBadgeTone.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md + 2),

          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MetricBox(
                    icon: Icons.person_outline_rounded,
                    label: 'Per-Capita Carbon',
                    value: '${data.perCapitaTons.toStringAsFixed(2)} t',
                    subtitle: '${data.totalPopulation} total population',
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _MetricBox(
                    icon: Icons.apartment_rounded,
                    label: 'Spatial Density',
                    value: '${data.perSqmKg.toStringAsFixed(1)} kg',
                    subtitle:
                        '${data.builtUpAreaSqm.toStringAsFixed(0)} m² built area',
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md + 2),

          LayoutBuilder(
            builder: (context, constraints) {
              final stackButtons = constraints.maxWidth < 310;
              final esgBtn = AppButton.outlined(
                label: 'ESG Simulator',
                icon: Icons.verified_outlined,
                expand: true,
                onPressed: onOpenAuditSimulator,
              );
              final ledgerBtn = AppButton.primary(
                label: 'Ledger Math',
                icon: Icons.calculate_rounded,
                onPressed: onOpenCalculator,
              );

              if (stackButtons) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    esgBtn,
                    const SizedBox(height: AppSpacing.sm),
                    ledgerBtn,
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: esgBtn),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: ledgerBtn),
                ],
              );
            },
          ),
        ],
      );
  }
}

class _MetricBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color color;

  const _MetricBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.cardBg,
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: AppSpacing.xs - 2),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.meta.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.displaySmall.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: AppTypography.meta,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
