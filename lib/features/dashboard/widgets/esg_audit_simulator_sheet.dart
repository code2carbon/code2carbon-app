import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/api_constants.dart';
import '../../../shared/widgets/design_system.dart';
import '../../attachments/models/attachment_model.dart';
import '../../attachments/providers/attachment_provider.dart';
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
import '../../reports/providers/report_provider.dart';

class _AuditCheckItem {
  final String title;
  final String detail;
  final bool passed;

  const _AuditCheckItem({
    required this.title,
    required this.detail,
    required this.passed,
  });
}

/// Real ISO 14064-1 & GHG Protocol Readiness & Verification Sheet.
/// Uses saved Supabase workspace state, attachments, and snapshots when signed in,
/// and falls back cleanly to `CalculatorEngine` only in guest preview mode.
class EsgAuditSimulatorSheet extends StatefulWidget {
  const EsgAuditSimulatorSheet({super.key});

  @override
  State<EsgAuditSimulatorSheet> createState() => _EsgAuditSimulatorSheetState();
}

class _EsgAuditSimulatorSheetState extends State<EsgAuditSimulatorSheet> {
  final _workspace = WorkspaceProvider();
  final _snapshotProvider = CalculationSnapshotProvider();
  bool _isRecomputing = false;
  String? _statusMessage;
  bool _statusIsError = false;
  String _selectedSector = 'university';

  Future<void> _runRealVerification() async {
    if (!_workspace.hasActiveWorkspace) {
      setState(() {
        _statusIsError = false;
        _statusMessage =
            'Guest preview inspected from local calculator entries. Sign in to verify & persist snapshots.';
      });
      return;
    }

    setState(() {
      _isRecomputing = true;
      _statusMessage = null;
      _statusIsError = false;
    });

    final res = await _snapshotProvider.recomputeAndSaveSnapshot(_workspace);
    if (!mounted) return;

    setState(() {
      _isRecomputing = false;
      _statusIsError = !res.success;
      _statusMessage = res.success
          ? 'Verified calculation snapshot persisted to Supabase (${res.snapshot?.factorVersion ?? 'v1.0.0'}).'
          : (res.message ?? 'Verification check failed.');
    });
  }

  List<_AuditCheckItem> _buildChecks(CalculationSnapshot? snap) {
    if (!_workspace.hasActiveWorkspace) {
      final engine = CalculatorEngine();
      final totalEntries = engine.vehicles.length +
          engine.energyRows.length +
          engine.generators.length +
          engine.lpgRows.length +
          engine.paperDeptRows.length +
          engine.solarRows.length +
          engine.treeRows.length +
          engine.wasteRows.length;
      return [
        _AuditCheckItem(
          title: 'Guest Preview Scope Coverage',
          detail: '$totalEntries activity entries across Scope 1-3 & offsets',
          passed: totalEntries > 0,
        ),
        _AuditCheckItem(
          title: 'Institutional Boundary',
          detail:
              '${engine.profile.name} • Population: ${engine.profile.totalPopulation}',
          passed: engine.profile.totalPopulation > 0,
        ),
        const _AuditCheckItem(
          title: 'Cloud Snapshot & Evidence Persistence',
          detail:
              'Sign in and select a workspace to persist DB snapshots & evidence',
          passed: false,
        ),
      ];
    }

    final inst = _workspace.activeInstitution;
    final period = _workspace.activePeriod;
    final hasBoundary = inst != null &&
        period != null &&
        (inst.totalPopulation ?? 0) > 0 &&
        (inst.builtUpArea ?? 0) > 0;

    final activityCount = VehicleProvider().items.length +
        EnergyProvider().items.length +
        GeneratorProvider().items.length +
        LpgProvider().items.length +
        PaperProvider().items.length +
        SolarProvider().items.length +
        TreeProvider().items.length +
        WasteProvider().items.length;

    final attachments = AttachmentProvider().items;
    final hasLogo =
        AttachmentProvider().latestAssetForKind(AttachmentKind.logo) != null;
    final hasSavedSnap = _snapshotProvider.savedSnapshot != null;
    final reports = ReportProvider().reports;

    return [
      _AuditCheckItem(
        title: 'Organizational Boundary & Period',
        detail: inst != null && period != null
            ? '${inst.name} (${period.name}) • Pop: ${inst.totalPopulation ?? 0}, Area: ${(inst.builtUpArea ?? 0).toStringAsFixed(0)} m2'
            : 'Complete institution population & built-up area fields',
        passed: hasBoundary,
      ),
      _AuditCheckItem(
        title: 'Activity Ledgers & Emission Math',
        detail:
            '$activityCount Supabase records logged • Gross: ${(snap?.grossTons ?? 0).toStringAsFixed(2)} tCO2e',
        passed: activityCount > 0,
      ),
      _AuditCheckItem(
        title: 'Supporting Evidence & Institute Logo',
        detail:
            '${attachments.length} file(s) in private Storage • Institute logo: ${hasLogo ? 'Uploaded' : 'Not uploaded'}',
        passed: attachments.isNotEmpty,
      ),
      _AuditCheckItem(
        title: 'Verified Snapshot & Archived Reports',
        detail:
            'DB Snapshot: ${hasSavedSnap ? 'Synced' : 'Needs recompute'} • Archived Reports: ${reports.length}',
        passed: hasSavedSnap,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _workspace,
        _snapshotProvider,
        AttachmentProvider(),
        ReportProvider(),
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
        final hasWorkspace = _workspace.hasActiveWorkspace;
        final CalculationSnapshot? snap = hasWorkspace
            ? _snapshotProvider.stableLiveOrSavedSnapshot(_workspace)
            : null;

        final totalNum =
            hasWorkspace ? (snap?.netTons ?? 0.0) : CalculatorEngine().netTons;
        final benchmark = ApiConstants.peerBenchmarks[_selectedSector] ??
            (name: 'University Campus', value: 120.00);

        final diffPct = benchmark.value > 0
            ? ((totalNum - benchmark.value).abs() / benchmark.value * 100)
                .round()
            : 0;
        final isBelow = totalNum <= benchmark.value;
        final indexText =
            isBelow ? '$diffPct% below benchmark' : '$diffPct% above benchmark';
        final indexColor = isBelow ? AppColors.success : AppColors.error;

        final checks = _buildChecks(snap);
        final passedCount = checks.where((c) => c.passed).length;

        return AppBottomSheet(
          title: 'ESG Audit Readiness & Verification',
          subtitle: hasWorkspace
              ? 'Live check against Supabase records & snapshots'
              : 'Guest Preview · ISO 14064-1 & GHG Protocol',
          scrollable: false,
          child: Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              children: [
                // Peer Sector Benchmark Card
              AppCard(
                backgroundColor: AppColors.lightBg,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppDropdownField<String>(
                      label: 'Peer Sector Benchmark Comparison',
                      prefixIcon: Icons.compare_arrows_rounded,
                      value: _selectedSector,
                      items: ApiConstants.peerBenchmarks.entries.map((entry) {
                        return DropdownMenuItem<String>(
                          value: entry.key,
                          child: Text(
                            '${entry.value.name} (${entry.value.value.toStringAsFixed(1)} tCO₂e)',
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() => _selectedSector = val);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Verified Net Footprint',
                                style: AppTypography.bodySmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${totalNum.toStringAsFixed(2)} tCO₂e',
                                style: AppTypography.titleMedium,
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Peer Variance',
                                style: AppTypography.bodySmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                indexText,
                                style: AppTypography.titleMedium.copyWith(
                                  color: indexColor,
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.end,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),

              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Audit Readiness Checklist',
                      style: AppTypography.labelLarge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    fit: FlexFit.loose,
                    child: AppBadge(
                      label: '$passedCount / ${checks.length} Passed',
                      tone: passedCount == checks.length
                          ? AppBadgeTone.success
                          : AppBadgeTone.neutral,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),

              for (final item in checks) ...[
                AppCard(
                  backgroundColor: item.passed
                      ? AppColors.primaryLight
                      : const Color(0xFFFFFBEB),
                  borderColor: item.passed
                      ? AppColors.primary.withValues(alpha: 0.25)
                      : AppColors.warning.withValues(alpha: 0.45),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        item.passed
                            ? Icons.check_circle_rounded
                            : Icons.info_outline_rounded,
                        size: 20,
                        color: item.passed
                            ? AppColors.success
                            : AppColors.warning,
                      ),
                      const SizedBox(width: AppSpacing.sm - 2),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.title,
                              style: AppTypography.labelLarge.copyWith(
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.detail,
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],

              if (_statusMessage != null) ...[
                const SizedBox(height: AppSpacing.xs),
                AppCard(
                  backgroundColor: _statusIsError
                      ? const Color(0xFFFDEDEC)
                      : AppColors.primaryLight,
                  borderColor: _statusIsError
                      ? AppColors.error.withValues(alpha: 0.35)
                      : AppColors.primary.withValues(alpha: 0.3),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Text(
                    _statusMessage!,
                    style: AppTypography.bodySmall.copyWith(
                      fontWeight: FontWeight.w600,
                      color: _statusIsError
                          ? AppColors.error
                          : AppColors.primaryDark,
                    ),
                  ),
                ),
              ],

              const SizedBox(height: AppSpacing.md),

              AppButton.primary(
                label: _isRecomputing
                    ? 'Verifying & Syncing Snapshot...'
                    : (hasWorkspace
                        ? 'Verify & Recompute Cloud Snapshot'
                        : 'Inspect Guest Preview'),
                icon: Icons.sync_rounded,
                isLoading: _isRecomputing,
                onPressed: _runRealVerification,
              ),
              ],
            ),
          ),
        );
      },
    );
  }
}
