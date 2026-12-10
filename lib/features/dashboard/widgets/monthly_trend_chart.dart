import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../models/dashboard_data_model.dart';

class MonthlyTrendChart extends StatelessWidget {
  final List<MonthlyEmissionPoint> monthlyData;

  const MonthlyTrendChart({
    super.key,
    required this.monthlyData,
  });

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[];
    double maxVal = 0;
    double sum = 0;

    for (int i = 0; i < monthlyData.length; i++) {
      final y = monthlyData[i].emissionsTons;
      spots.add(FlSpot(i.toDouble(), y));
      if (y > maxVal) maxVal = y;
      sum += y;
    }

    final avg = monthlyData.isNotEmpty ? (sum / monthlyData.length) : 0.0;
    final chartMaxY = (maxVal * 1.25).ceilToDouble();
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Monthly Emissions Trend',
                      style: AppTypography.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      monthlyData.isEmpty
                          ? 'Period monthly trend · tCO₂e/mo'
                          : '${monthlyData.length} logged ${monthlyData.length == 1 ? 'month' : 'months'} · tCO₂e/mo',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AppBadge(
                label: 'Avg ${avg.toStringAsFixed(2)} t',
                icon: Icons.show_chart_rounded,
                tone: AppBadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          if (monthlyData.isEmpty)
            AppCard(
              backgroundColor: AppColors.cardBg,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.show_chart_rounded,
                    size: 28,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'No monthly activity logs recorded for this period yet.',
                    style: AppTypography.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 192,
              child: LineChart(
                duration:
                    disableMotion ? Duration.zero : AppDurations.stateChange,
                LineChartData(
                  minX: monthlyData.length == 1 ? -0.5 : 0,
                  maxX: monthlyData.length == 1
                      ? 0.5
                      : (monthlyData.length - 1).toDouble(),
                  minY: 0,
                  maxY: chartMaxY > 0 ? chartMaxY : 10,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: chartMaxY / 4 > 0 ? chartMaxY / 4 : 2.5,
                    getDrawingHorizontalLine: (_) => const FlLine(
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
                        reservedSize: 38,
                        interval: chartMaxY / 4 > 0 ? chartMaxY / 4 : 2.5,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            '${value.toInt()}t',
                            style: AppTypography.meta,
                          );
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        interval: monthlyData.length <= 6 ? 1 : 2,
                        getTitlesWidget: (value, meta) {
                          if (value != value.roundToDouble()) {
                            return const SizedBox.shrink();
                          }
                          final idx = value.toInt();
                          if (idx >= 0 && idx < monthlyData.length) {
                            return Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                monthlyData[idx].month,
                                style: AppTypography.meta,
                              ),
                            );
                          }
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(
                    enabled: true,
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => AppColors.dark,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final idx = spot.x.toInt();
                          final month = idx < monthlyData.length
                              ? monthlyData[idx].month
                              : '';
                          return LineTooltipItem(
                            '$month: ${spot.y.toStringAsFixed(2)} tCO₂e',
                            AppTypography.meta.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      curveSmoothness: 0.35,
                      color: AppColors.primary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(
                        show: true,
                        getDotPainter: (_, _, _, _) {
                          return FlDotCirclePainter(
                            radius: 3.5,
                            color: Colors.white,
                            strokeWidth: 2.2,
                            strokeColor: AppColors.primary,
                          );
                        },
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primary.withValues(alpha: 0.24),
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
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Container(
                width: 12,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Seasonal variance reflects campus academic session cycles',
                  style: AppTypography.meta,
                ),
              ),
            ],
          ),
        ],
      );
  }
}
