import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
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
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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
              _dashboardProvider.isLoading &&
              !_dashboardProvider.hasLoaded &&
              data.isEmpty;

          return RefreshIndicator(
            onRefresh: _refresh,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Section Header
                  Center(
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: Color(0xFF10B981),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              hasWorkspace
                                  ? 'LIVE INVENTORY DASHBOARD'
                                  : 'PREVIEW ANALYTICS DASHBOARD',
                              style: AppTypography.sectionBadge,
                            ),
                            if (hasWorkspace) ...[
                              const SizedBox(width: 6),
                              IconButton(
                                onPressed: _dashboardProvider.isLoading
                                    ? null
                                    : _refresh,
                                icon: const Icon(Icons.refresh_rounded, size: 18),
                                tooltip: 'Refresh dashboard',
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Carbon Intelligence Hub',
                          style: AppTypography.displayMedium.copyWith(fontSize: 22),
                        ),
                        const SizedBox(height: 6),
                        if (hasWorkspace)
                          Text(
                            '${data.institutionName} · ${data.periodLabel}',
                            style: AppTypography.bodySmall.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Container(
                          width: 48,
                          height: 3,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppColors.primary, AppColors.secondary],
                            ),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Institutional greenhouse gas accounting aligned with ISO 14064-1 and GHG Protocol Standards.',
                          style: AppTypography.bodyMedium,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (!hasWorkspace) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FDF4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFBBF7D0)),
                      ),
                      child: const Text(
                        'Preview Mode: Showing sample metrics. Sign in and select an institution to view real Supabase analytics.',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF166534),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (hasWorkspace && _dashboardProvider.errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded,
                              color: AppColors.error, size: 18),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _dashboardProvider.errorMessage!,
                              style: const TextStyle(
                                color: Color(0xFF991B1B),
                                fontSize: 12.5,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: _refresh,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  if (isLoadingInitial)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    if (hasWorkspace && data.isEmpty) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.analytics_outlined,
                                size: 32, color: AppColors.primary),
                            const SizedBox(height: 8),
                            Text(
                              'No inventory records yet for ${data.periodLabel}',
                              style: AppTypography.titleMedium.copyWith(fontSize: 15),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Add emissions or clean offsets in the Calculator to populate live dashboard analytics.',
                              style: AppTypography.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: widget.onNavigateToCalculator,
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.calculate_outlined, size: 18),
                              label: const Text('Open Calculator'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // KPI Grid with Net Footprint Hero
                    DashboardKpiGrid(data: data),
                    const SizedBox(height: 20),

                    // Scope Share Donut & Breakdown
                    ScopeDonutChart(data: data),
                    const SizedBox(height: 20),

                    // Monthly Trend Chart
                    MonthlyTrendChart(monthlyData: data.monthlyTrends),
                    const SizedBox(height: 20),

                    // Emission Sources Breakdown
                    EmissionSourcesBreakdown(categories: data.categories),
                    const SizedBox(height: 20),

                    // Intensity Benchmarks & ESG Simulator Button
                    IntensityBenchmarkCard(
                      data: data,
                      onOpenAuditSimulator: _showEsgAuditModal,
                      onOpenCalculator: widget.onNavigateToCalculator,
                    ),
                  ],
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
