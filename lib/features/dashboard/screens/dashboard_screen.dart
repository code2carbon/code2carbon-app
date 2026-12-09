import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../calculator/providers/calculation_snapshot_provider.dart';
import '../../calculator/providers/energy_provider.dart';
import '../../calculator/providers/generator_provider.dart';
import '../../calculator/providers/lpg_provider.dart';
import '../../calculator/providers/paper_provider.dart';
import '../../calculator/providers/solar_provider.dart';
import '../../calculator/providers/tree_provider.dart';
import '../../calculator/providers/vehicle_provider.dart';
import '../../calculator/providers/waste_provider.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/dashboard_kpi_grid.dart';
import '../widgets/emission_sources_breakdown.dart';
import '../widgets/esg_audit_simulator_sheet.dart';
import '../widgets/intensity_benchmark_card.dart';
import '../widgets/monthly_trend_chart.dart';
import '../widgets/scope_donut_chart.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback onNavigateToCalculator;

  const DashboardScreen({
    super.key,
    required this.onNavigateToCalculator,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _workspace = WorkspaceProvider();
  final _dashboardProvider = DashboardProvider();
  final _snapshotProvider = CalculationSnapshotProvider();

  void _showEsgAuditModal() {
    AppBottomSheet.show<void>(
      context,
      builder: (context) => const EsgAuditSimulatorSheet(),
    );
  }

  Future<void> _refresh() async {
    if (_workspace.hasActiveWorkspace) {
      await _dashboardProvider.refresh(_workspace);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBg,
      body: ListenableBuilder(
        listenable: Listenable.merge([
          _workspace,
          _dashboardProvider,
          _snapshotProvider,
          VehicleProvider(),
          EnergyProvider(),
          GeneratorProvider(),
          LpgProvider(),
          PaperProvider(),
          SolarProvider(),
          TreeProvider(),
          WasteProvider(),
        ]),
        builder: (context, _) {
          final hasWorkspace = _workspace.hasActiveWorkspace;
          final data = _dashboardProvider.buildDashboardData(
            workspace: _workspace,
            snapshotProvider: _snapshotProvider,
          );

          final isLoadingInitial = hasWorkspace &&
              !_dashboardProvider.hasLoaded &&
              _dashboardProvider.isLoading;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.screenPadding,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Clean Screen Header
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: hasWorkspace
                                            ? AppColors.success
                                            : AppColors.secondary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs - 2),
                                    Flexible(
                                      child: Text(
                                        hasWorkspace
                                            ? 'LIVE INVENTORY DASHBOARD'
                                            : 'PREVIEW ANALYTICS DASHBOARD',
                                        style: AppTypography.sectionBadge,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xxs),
                                Text(
                                  'Carbon Intelligence Hub',
                                  style: AppTypography.displayMedium.copyWith(
                                    fontSize: 22,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  hasWorkspace
                                      ? '${data.institutionName} · ${data.periodLabel}'
                                      : 'ISO 14064-1 and GHG Protocol greenhouse gas overview.',
                                  style: hasWorkspace
                                      ? AppTypography.bodySmall.copyWith(
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primaryDark,
                                        )
                                      : AppTypography.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (hasWorkspace) ...[
                            const SizedBox(width: AppSpacing.xs),
                            AppIconButton(
                              icon: Icons.refresh_rounded,
                              tooltip: 'Refresh dashboard',
                              onPressed: _dashboardProvider.isLoading
                                  ? null
                                  : _refresh,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),

                      if (!hasWorkspace) ...[
                        AppCard(
                          backgroundColor: AppColors.primaryLight,
                          borderColor:
                              AppColors.primary.withValues(alpha: 0.22),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: AppColors.primaryDark,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  'Preview Mode: Showing sample metrics. Sign in and select an institution to view real Supabase analytics.',
                                  style: AppTypography.bodySmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primaryDark,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],

                      if (hasWorkspace &&
                          _dashboardProvider.errorMessage != null) ...[
                        AppCard(
                          backgroundColor: const Color(0xFFFDEDEC),
                          borderColor: AppColors.error.withValues(alpha: 0.35),
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.error,
                                size: 18,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  _dashboardProvider.errorMessage!,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              AppButton.text(
                                label: 'Retry',
                                onPressed: _refresh,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],

                      if (isLoadingInitial)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                          child: AppStateView.loading(
                            title: 'Loading dashboard analytics...',
                          ),
                        )
                      else ...[
                        if (hasWorkspace && data.isEmpty) ...[
                          AppStateView.empty(
                            icon: Icons.analytics_outlined,
                            title:
                                'No inventory records yet for ${data.periodLabel}',
                            message:
                                'Add emissions or clean offsets in the Calculator to populate live dashboard analytics.',
                            actionLabel: 'Open Calculator',
                            onAction: widget.onNavigateToCalculator,
                          ),
                          const SizedBox(height: AppSpacing.md),
                        ],

                        DashboardKpiGrid(data: data),
                        const _DashboardSectionDivider(),

                        ScopeDonutChart(data: data),
                        const _DashboardSectionDivider(),

                        MonthlyTrendChart(monthlyData: data.monthlyTrends),
                        const _DashboardSectionDivider(),

                        EmissionSourcesBreakdown(categories: data.categories),
                        const _DashboardSectionDivider(),

                        IntensityBenchmarkCard(
                          data: data,
                          onOpenAuditSimulator: _showEsgAuditModal,
                          onOpenCalculator: widget.onNavigateToCalculator,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DashboardSectionDivider extends StatelessWidget {
  const _DashboardSectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Divider(
        height: 1,
        thickness: 1,
        color: AppColors.borderDivider,
      ),
    );
  }
}
