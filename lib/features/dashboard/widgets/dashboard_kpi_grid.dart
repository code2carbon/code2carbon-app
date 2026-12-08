import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../models/dashboard_data_model.dart';

class DashboardKpiGrid extends StatelessWidget {
  final DashboardDataModel data;

  const DashboardKpiGrid({
    super.key,
    required this.data,
  });

  String _fmtTons(double v) =>
      v.abs() < 10 ? v.toStringAsFixed(2) : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final isNegative = data.totalNetTons < 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Net Footprint Hero Banner
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF064E3B), Color(0xFF047857), Color(0xFF10B981)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.primaryDark.withValues(alpha: 0.25),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.verified_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isNegative
                                ? 'NET CARBON SINK (NEGATIVE)'
                                : 'NET CARBON FOOTPRINT',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      data.periodLabel,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    _fmtTons(data.totalNetTons),
                    style: AppTypography.displayLarge.copyWith(
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      height: 1.0,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'tCO₂e',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(color: Colors.white.withValues(alpha: 0.25), height: 1),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _HeroMetricSub(
                    label: 'Gross Emissions',
                    value: '${_fmtTons(data.totalGrossTons)} t',
                  ),
                  _HeroMetricSub(
                    label: 'Clean Offsets',
                    value: '-${_fmtTons(data.totalOffsetsTons)} t',
                    isOffset: true,
                  ),
                  _HeroMetricSub(
                    label: 'Status',
                    value: data.auditStatus,
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Scope 1, 2, 3 Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.25,
          children: [
            _KpiTile(
              title: 'Gross CO₂e',
              value: '${_fmtTons(data.totalGrossTons)} t',
              yoyPct: data.grossYoyPct,
              hasComparison: data.hasComparison,
              comparisonLabel: data.comparisonLabel,
              badgeColor: AppColors.primary,
              icon: Icons.cloud_outlined,
            ),
            _KpiTile(
              title: 'Scope 1 (Direct)',
              value: '${_fmtTons(data.scope1Tons)} t',
              yoyPct: data.scope1YoyPct,
              hasComparison: data.hasComparison,
              comparisonLabel: data.comparisonLabel,
              badgeColor: AppColors.scope1,
              icon: Icons.local_fire_department_outlined,
            ),
            _KpiTile(
              title: 'Scope 2 (Energy)',
              value: '${_fmtTons(data.scope2Tons)} t',
              yoyPct: data.scope2YoyPct,
              hasComparison: data.hasComparison,
              comparisonLabel: data.comparisonLabel,
              badgeColor: AppColors.scope2,
              icon: Icons.bolt_outlined,
            ),
            _KpiTile(
              title: 'Scope 3 (Value Chain)',
              value: '${_fmtTons(data.scope3Tons)} t',
              yoyPct: data.scope3YoyPct,
              hasComparison: data.hasComparison,
              comparisonLabel: data.comparisonLabel,
              badgeColor: AppColors.scope3,
              icon: Icons.sync_alt_rounded,
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroMetricSub extends StatelessWidget {
  final String label;
  final String value;
  final bool isOffset;

  const _HeroMetricSub({
    required this.label,
    required this.value,
    this.isOffset = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.white.withValues(alpha: 0.8),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: isOffset ? const Color(0xFF6EE7B7) : Colors.white,
          ),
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

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: badgeColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        title,
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(icon, size: 16, color: badgeColor),
            ],
          ),
          Text(
            value,
            style: AppTypography.displaySmall.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
            ),
          ),
          if (hasComparison)
            Row(
              children: [
                Icon(
                  isDecrease
                      ? Icons.trending_down_rounded
                      : Icons.trending_up_rounded,
                  size: 14,
                  color: isDecrease
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${yoyPct.abs().toStringAsFixed(1)}% ${comparisonLabel ?? 'vs prev'}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isDecrease
                          ? const Color(0xFF10B981)
                          : const Color(0xFFEF4444),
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
              style: AppTypography.bodySmall.copyWith(
                fontSize: 10.5,
                color: AppColors.textMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
    );
  }
}
