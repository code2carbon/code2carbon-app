import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../models/dashboard_data_model.dart';

class DashboardKpiGrid extends StatelessWidget {
  final DashboardDataModel data;

  const DashboardKpiGrid({
    super.key,
    required this.data,
  });

  String _fmtTons(double v) => v.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final isNegative = data.totalNetTons < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Net Footprint Hero Banner (restrained two-stop green, zero drop shadow)
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.primaryDark, AppColors.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppRadius.xl),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(
                      Icons.verified_rounded,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      isNegative
                          ? 'NET CARBON SINK (NEGATIVE)'
                          : 'NET CARBON FOOTPRINT',
                      style: AppTypography.sectionBadge.copyWith(
                        color: Colors.white.withValues(alpha: 0.92),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm - 2,
                      vertical: AppSpacing.xxs,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: Text(
                      data.periodLabel,
                      style: AppTypography.meta.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        _fmtTons(data.totalNetTons),
                        style: AppTypography.displayLarge.copyWith(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    'tCO₂e',
                    style: AppTypography.titleMedium.copyWith(
                      color: Colors.white.withValues(alpha: 0.88),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm + 2),
              Divider(color: Colors.white.withValues(alpha: 0.22), height: 1),
              const SizedBox(height: AppSpacing.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: _HeroMetricSub(
                      label: 'Gross Emissions',
                      value: '${_fmtTons(data.totalGrossTons)} t',
                    ),
                  ),
                  Expanded(
                    child: _HeroMetricSub(
                      label: 'Clean Offsets',
                      value: '-${_fmtTons(data.totalOffsetsTons)} t',
                      isOffset: true,
                    ),
                  ),
                  Expanded(
                    child: _HeroMetricSub(
                      label: 'Status',
                      value: data.auditStatus,
                      alignEnd: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: AppSpacing.md),

        // Scope KPI 2x2 Intrinsic Rows (never clips on large system font scale)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _KpiTile(
                  title: 'Gross CO₂e',
                  value: '${_fmtTons(data.totalGrossTons)} t',
                  yoyPct: data.grossYoyPct,
                  hasComparison: data.hasComparison,
                  comparisonLabel: data.comparisonLabel,
                  badgeColor: AppColors.primary,
                  icon: Icons.cloud_outlined,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _KpiTile(
                  title: 'Scope 1 (Direct)',
                  value: '${_fmtTons(data.scope1Tons)} t',
                  yoyPct: data.scope1YoyPct,
                  hasComparison: data.hasComparison,
                  comparisonLabel: data.comparisonLabel,
                  badgeColor: AppColors.scope1,
                  icon: Icons.local_fire_department_outlined,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _KpiTile(
                  title: 'Scope 2 (Energy)',
                  value: '${_fmtTons(data.scope2Tons)} t',
                  yoyPct: data.scope2YoyPct,
                  hasComparison: data.hasComparison,
                  comparisonLabel: data.comparisonLabel,
                  badgeColor: AppColors.scope2,
                  icon: Icons.bolt_outlined,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _KpiTile(
                  title: 'Scope 3 (Chain)',
                  value: '${_fmtTons(data.scope3Tons)} t',
                  yoyPct: data.scope3YoyPct,
                  hasComparison: data.hasComparison,
                  comparisonLabel: data.comparisonLabel,
                  badgeColor: AppColors.scope3,
                  icon: Icons.sync_alt_rounded,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroMetricSub extends StatelessWidget {
  final String label;
  final String value;
  final bool isOffset;
  final bool alignEnd;

  const _HeroMetricSub({
    required this.label,
    required this.value,
    this.isOffset = false,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.meta.copyWith(
            color: Colors.white.withValues(alpha: 0.8),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.labelMedium.copyWith(
            color: isOffset ? const Color(0xFF86EFAC) : Colors.white,
            fontWeight: FontWeight.w700,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _KpiTile extends StatelessWidget {
  final String title;
  final String value;
  final double yoyPct;
  final bool hasComparison;
  final String? comparisonLabel;
  final Color badgeColor;
  final IconData icon;

  const _KpiTile({
    required this.title,
    required this.value,
    required this.yoyPct,
    required this.hasComparison,
    this.comparisonLabel,
    required this.badgeColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDecrease = yoyPct <= 0;
    final trendColor = isDecrease ? AppColors.success : AppColors.error;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: badgeColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.xs - 2),
              Expanded(
                child: Text(
                  title,
                  style: AppTypography.meta.copyWith(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.xxs),
              Icon(icon, size: 17, color: badgeColor),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.displaySmall.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs - 2),
          if (hasComparison)
            Row(
              children: [
                Icon(
                  isDecrease
                      ? Icons.trending_down_rounded
                      : Icons.trending_up_rounded,
                  size: 15,
                  color: trendColor,
                ),
                const SizedBox(width: AppSpacing.xxs),
                Expanded(
                  child: Text(
                    '${yoyPct.abs().toStringAsFixed(1)}% ${comparisonLabel ?? 'vs prev'}',
                    style: AppTypography.meta.copyWith(
                      fontWeight: FontWeight.w600,
                      color: trendColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          else
            Text(
              'Active period baseline',
              style: AppTypography.meta,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}
