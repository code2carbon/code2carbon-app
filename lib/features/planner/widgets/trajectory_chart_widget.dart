import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';

class TrajectoryChartWidget extends StatelessWidget {
  final double baselineTons;
  final double totalSavingsTons;

  const TrajectoryChartWidget({
    super.key,
    required this.baselineTons,
    required this.totalSavingsTons,
  });

  @override
  Widget build(BuildContext context) {
    // Generate 10-year projection data (2026 to 2036)
    final List<FlSpot> bauSpots = [];
    final List<FlSpot> decarbSpots = [];

    double currentBau = baselineTons > 0 ? baselineTons : 0.0;
    bauSpots.add(FlSpot(0, currentBau));
    decarbSpots.add(FlSpot(0, currentBau));

    double maxY = currentBau;

    for (int t = 1; t <= 10; t++) {
      currentBau = currentBau * 1.015; // +1.5% YoY BAU expansion
      bauSpots.add(FlSpot(t.toDouble(), currentBau));

      final phaseFactor = (t * 0.2).clamp(0.0, 1.0);
      final currentDec =
          (currentBau - (totalSavingsTons * phaseFactor)).clamp(0.0, double.infinity);
      decarbSpots.add(FlSpot(t.toDouble(), currentDec));

      if (currentBau > maxY) maxY = currentBau;
    }

    final chartMaxY = (maxY * 1.15).ceilToDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Icon(
                Icons.show_chart_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '10-Year Decarbonization Trajectory',
                    style: AppTypography.titleMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Projected pathway vs. Business-As-Usual (BAU) (+1.5%/yr)',
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        if (baselineTons <= 0)
          AppCard(
            backgroundColor: AppColors.cardBg,
            borderColor: AppColors.borderSubtle,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.xl,
            ),
            child: Column(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    baselineTons < 0
                        ? Icons.eco_rounded
                        : Icons.insights_outlined,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  baselineTons < 0
                      ? 'Your campus is already Net Carbon Negative (${baselineTons.toStringAsFixed(2)} tCO₂e).'
                      : 'Log emission activities in the Calculator to model your real 10-year BAU vs. Net-Zero trajectory.',
                  style: AppTypography.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          )
        else
          SizedBox(
            height: 204,
            child: LineChart(
              LineChartData(
                minX: 0,
                maxX: 10,
                minY: 0,
                maxY: chartMaxY > 0 ? chartMaxY : 100,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: chartMaxY / 4 > 0 ? chartMaxY / 4 : 25,
                  getDrawingHorizontalLine: (value) => const FlLine(
                    color: AppColors.borderDivider,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 42,
                      interval: chartMaxY / 4 > 0 ? chartMaxY / 4 : 25,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          '${value.toInt()}t',
                          style: AppTypography.meta.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 26,
                      interval: 2,
                      getTitlesWidget: (value, meta) {
                        final year = 2026 + value.toInt();
                        return Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.xxs),
                          child: Text(
                            '$year',
                            style: AppTypography.meta.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineTouchData: LineTouchData(
                  enabled: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final year = 2026 + spot.x.toInt();
                        final isBau = spot.barIndex == 0;
                        return LineTooltipItem(
                          isBau
                              ? 'BAU ($year): ${spot.y.toStringAsFixed(1)}t'
                              : 'Decarb ($year): ${spot.y.toStringAsFixed(1)}t',
                          AppTypography.meta.copyWith(
                            color: isBau ? AppColors.error : AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
                lineBarsData: [
                  LineChartBarData(
                    spots: bauSpots,
                    isCurved: true,
                    dashArray: [6, 4],
                    color: AppColors.error,
                    barWidth: 2.5,
                    dotData: const FlDotData(show: false),
                  ),
                  LineChartBarData(
                    spots: decarbSpots,
                    isCurved: true,
                    color: AppColors.primary,
                    barWidth: 3.5,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          AppColors.primary.withValues(alpha: 0.25),
                          AppColors.primary.withValues(alpha: 0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.xs,
          children: const [
            _LegendItem(
              label: 'BAU baseline (+1.5%/yr)',
              color: AppColors.error,
              isDashed: true,
            ),
            _LegendItem(
              label: 'Projected Decarbonization',
              color: AppColors.primary,
              isDashed: false,
            ),
          ],
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final String label;
  final Color color;
  final bool isDashed;

  const _LegendItem({
    required this.label,
    required this.color,
    required this.isDashed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isDashed)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 6, height: 3, color: color),
              const SizedBox(width: 2),
              Container(width: 6, height: 3, color: color),
            ],
          )
        else
          Container(
            width: 14,
            height: 3,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        const SizedBox(width: AppSpacing.xxs + 2),
        Text(
          label,
          style: AppTypography.meta.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
