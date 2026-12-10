import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../models/dashboard_data_model.dart';

class ScopeDonutChart extends StatefulWidget {
  final DashboardDataModel data;

  const ScopeDonutChart({
    super.key,
    required this.data,
  });

  @override
  State<ScopeDonutChart> createState() => _ScopeDonutChartState();
}

class _ScopeDonutChartState extends State<ScopeDonutChart> {
  int _touchedIndex = -1;

  void _toggleSlice(int idx) {
    setState(() {
      _touchedIndex = _touchedIndex == idx ? -1 : idx;
    });
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.data.scope1Tons +
        widget.data.scope2Tons +
        widget.data.scope3Tons;
    final s1Pct = total > 0 ? (widget.data.scope1Tons / total * 100) : 0.0;
    final s2Pct = total > 0 ? (widget.data.scope2Tons / total * 100) : 0.0;
    final s3Pct = total > 0 ? (widget.data.scope3Tons / total * 100) : 0.0;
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
                    Text('Emissions by Scope', style: AppTypography.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      'Share of total gross tCO₂e',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const AppBadge(
                label: 'GHG Protocol',
                tone: AppBadgeTone.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // Donut Chart + Center Total
          SizedBox(
            height: 184,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  duration: disableMotion
                      ? Duration.zero
                      : AppDurations.stateChange,
                  PieChartData(
                    pieTouchData: PieTouchData(
                      touchCallback: (FlTouchEvent event, pieTouchResponse) {
                        setState(() {
                          if (!event.isInterestedForInteractions ||
                              pieTouchResponse == null ||
                              pieTouchResponse.touchedSection == null) {
                            _touchedIndex = -1;
                            return;
                          }
                          _touchedIndex = pieTouchResponse
                              .touchedSection!.touchedSectionIndex;
                        });
                      },
                    ),
                    borderData: FlBorderData(show: false),
                    sectionsSpace: 3,
                    centerSpaceRadius: 56,
                    sections: total <= 0
                        ? [
                            PieChartSectionData(
                              color: AppColors.surfaceSubtle,
                              value: 1,
                              title: '0%',
                              radius: 26,
                              titleStyle: AppTypography.meta.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ]
                        : [
                            PieChartSectionData(
                              color: AppColors.scope1,
                              value: widget.data.scope1Tons,
                              title: '${s1Pct.toStringAsFixed(0)}%',
                              radius: _touchedIndex == 0 ? 32 : 26,
                              titleStyle: AppTypography.meta.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            PieChartSectionData(
                              color: AppColors.scope2,
                              value: widget.data.scope2Tons,
                              title: '${s2Pct.toStringAsFixed(0)}%',
                              radius: _touchedIndex == 1 ? 32 : 26,
                              titleStyle: AppTypography.meta.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            PieChartSectionData(
                              color: AppColors.scope3,
                              value: widget.data.scope3Tons,
                              title: '${s3Pct.toStringAsFixed(0)}%',
                              radius: _touchedIndex == 2 ? 32 : 26,
                              titleStyle: AppTypography.meta.copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 96),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${total.toStringAsFixed(2)} t',
                          style: AppTypography.displaySmall.copyWith(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      'Gross Total',
                      style: AppTypography.meta,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.md + 2),

          // Interactive Scope Legend (tappable + readable typography)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _ScopeLegendTile(
                    name: 'Scope 1',
                    desc: 'Direct',
                    tons: widget.data.scope1Tons,
                    pct: s1Pct,
                    color: AppColors.scope1,
                    isSelected: _touchedIndex == 0,
                    onTap: () => _toggleSlice(0),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _ScopeLegendTile(
                    name: 'Scope 2',
                    desc: 'Electricity',
                    tons: widget.data.scope2Tons,
                    pct: s2Pct,
                    color: AppColors.scope2,
                    isSelected: _touchedIndex == 1,
                    onTap: () => _toggleSlice(1),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: _ScopeLegendTile(
                    name: 'Scope 3',
                    desc: 'Indirect',
                    tons: widget.data.scope3Tons,
                    pct: s3Pct,
                    color: AppColors.scope3,
                    isSelected: _touchedIndex == 2,
                    onTap: () => _toggleSlice(2),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
  }
}

class _ScopeLegendTile extends StatelessWidget {
  final String name;
  final String desc;
  final double tons;
  final double pct;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _ScopeLegendTile({
    required this.name,
    required this.desc,
    required this.tons,
    required this.pct,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected
          ? color.withValues(alpha: 0.1)
          : AppColors.cardBg,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs + 2,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: isSelected ? color : AppColors.borderSubtle,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      name,
                      style: AppTypography.meta.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '${tons.toStringAsFixed(2)} t (${pct.toStringAsFixed(0)}%)',
                  style: AppTypography.meta.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
              Text(
                desc,
                style: AppTypography.meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
