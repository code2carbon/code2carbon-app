import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../calculator/models/calculation_snapshot_model.dart';
import '../../calculator/providers/calculation_snapshot_provider.dart';
import '../../calculator/providers/energy_provider.dart';
import '../../calculator/providers/generator_provider.dart';
import '../../calculator/providers/lpg_provider.dart';
import '../../calculator/providers/paper_provider.dart';
import '../../calculator/providers/solar_provider.dart';
import '../../calculator/providers/tree_provider.dart';
import '../../calculator/providers/vehicle_provider.dart';
import '../../calculator/providers/waste_provider.dart';
import '../../calculator/services/calculator_engine.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../models/initiative_model.dart';
import '../widgets/forecast_kpi_row.dart';
import '../widgets/initiative_card.dart';
import '../widgets/trajectory_chart_widget.dart';

class NetZeroPlannerScreen extends StatefulWidget {
  final double? currentBaselineTons;

  const NetZeroPlannerScreen({
    super.key,
    this.currentBaselineTons,
  });

  @override
  State<NetZeroPlannerScreen> createState() => _NetZeroPlannerScreenState();
}

class _NetZeroPlannerScreenState extends State<NetZeroPlannerScreen> {
  final Map<String, bool> _selectedOverrides = {};
  final _workspace = WorkspaceProvider();
  final _snapshotProvider = CalculationSnapshotProvider();

  void _toggleInitiative(String id, bool value) {
    setState(() {
      _selectedOverrides[id] = value;
    });
  }

  void _selectAll(List<InitiativeModel> list, bool select) {
    setState(() {
      for (final item in list) {
        _selectedOverrides[item.id] = select;
      }
    });
  }

  ({
    double baselineTons,
    String contextLabel,
    bool isGuest,
    CalculationSnapshot? snapshot,
  }) _resolveBaseline() {
    if (widget.currentBaselineTons != null) {
      return (
        baselineTons: widget.currentBaselineTons!,
        contextLabel: 'Custom Baseline',
        isGuest: false,
        snapshot: null,
      );
    }
    if (_workspace.hasActiveWorkspace) {
      final live = _snapshotProvider.computeLiveSnapshot(_workspace);
      final saved = _snapshotProvider.savedSnapshot;
      final effective = (live.grossEmissionsKg == 0 &&
              live.totalOffsetsKg == 0 &&
              saved != null)
          ? saved
          : live;
      final instName = _workspace.activeInstitution?.name ?? 'Workspace';
      final periodName = _workspace.activePeriod?.name ?? '';
      return (
        baselineTons: effective.netTons,
        contextLabel: periodName.isNotEmpty ? '$instName · $periodName' : instName,
        isGuest: false,
        snapshot: effective,
      );
    }

    final engine = CalculatorEngine();
    return (
      baselineTons: engine.netTons,
      contextLabel: 'Guest Preview (${engine.profile.name})',
      isGuest: true,
      snapshot: null,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _workspace,
        _snapshotProvider,
        VehicleProvider(),
        EnergyProvider(),
        GeneratorProvider(),
        LpgProvider(),
        PaperProvider(),
        SolarProvider(),
        TreeProvider(),
        WasteProvider(),
        CalculatorEngine(),
      ]),
      builder: (context, _) {
        final resolved = _resolveBaseline();
        final initiatives = resolved.snapshot != null
            ? InitiativeModel.fromSnapshot(
                resolved.snapshot!,
                selectedOverrides: _selectedOverrides,
              )
            : InitiativeModel.defaultInitiatives
                .map(
                  (d) => InitiativeModel(
                    id: d.id,
                    title: d.title,
                    description: d.description,
                    scopeLabel: d.scopeLabel,
                    scopeColor: d.scopeColor,
                    capEx: d.capEx,
                    paybackYears: d.paybackYears,
                    impactText: d.impactText,
                    savingsTons: d.savingsTons,
                    isSelected: _selectedOverrides[d.id] ?? d.isSelected,
                  ),
                )
                .toList();

        double totalSavings = 0;
        double totalCapEx = 0;
        double weightedPaybackSum = 0;

        for (final init in initiatives) {
          if (init.isSelected) {
            totalSavings += init.savingsTons;
            totalCapEx += init.capEx;
            weightedPaybackSum += init.capEx * init.paybackYears;
          }
        }

        final avgPayback =
            totalCapEx > 0 ? (weightedPaybackSum / totalCapEx) : 0.0;
        final baseline = resolved.baselineTons;
        final reductionPct =
            baseline > 0 ? (totalSavings / baseline) * 100 : 0.0;

        return Scaffold(
          backgroundColor: AppColors.lightBg,
          body: SingleChildScrollView(
            padding: AppSpacing.screenPadding,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Column(
                        children: [
                          Text(
                            'DECARBONIZATION PATHWAY',
                            style: AppTypography.sectionBadge,
                          ),
                          const SizedBox(height: AppSpacing.xxs + 2),
                          Text(
                            'Net-Zero Transition Hub',
                            style: AppTypography.displayMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          AppBadge(
                            label:
                                '${resolved.contextLabel} · Net Baseline: ${baseline.toStringAsFixed(2)} tCO₂e',
                            tone: resolved.isGuest
                                ? AppBadgeTone.warning
                                : AppBadgeTone.primary,
                            icon: resolved.isGuest
                                ? Icons.visibility_outlined
                                : Icons.verified_outlined,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            resolved.snapshot != null
                                ? 'What-if scenario planner: CO₂e reductions below are calculated directly from your current Scope 1, 2 & 3 category totals. CapEx budgets are reference estimates (local toggles only).'
                                : 'Toggle campus mitigation initiatives to model investment estimates and your 10-year emissions trajectory.',
                            style: AppTypography.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    ForecastKpiRow(
                      reductionTons: totalSavings,
                      reductionPct: reductionPct.clamp(0.0, 100.0),
                      totalCapEx: totalCapEx,
                      avgPayback: avgPayback,
                    ),
                    const Divider(
                      height: AppSpacing.xl + 4,
                      color: AppColors.borderDivider,
                    ),

                    TrajectoryChartWidget(
                      baselineTons: baseline,
                      totalSavingsTons: totalSavings,
                    ),
                    const Divider(
                      height: AppSpacing.xl + 4,
                      color: AppColors.borderDivider,
                    ),

                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Select Mitigation Initiatives',
                            style: AppTypography.displaySmall.copyWith(
                              fontSize: 17,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        AppButton.text(
                          label: 'All',
                          onPressed: () => _selectAll(initiatives, true),
                        ),
                        AppButton.text(
                          label: 'Clear',
                          onPressed: () => _selectAll(initiatives, false),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),

                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: initiatives.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final item = initiatives[index];
                        return InitiativeCard(
                          initiative: item,
                          onToggle: (val) => _toggleInitiative(item.id, val),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
