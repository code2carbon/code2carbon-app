import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/constants/api_constants.dart';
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
          detail: 'Sign in and select a workspace to persist DB snapshots & evidence',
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
    final hasLogo = AttachmentProvider().latestAssetForKind(AttachmentKind.logo) != null;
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
            ? (_snapshotProvider.savedSnapshot ??
                _snapshotProvider.computeLiveSnapshot(_workspace))
            : null;

        final totalNum =
            hasWorkspace ? (snap?.netTons ?? 0.0) : CalculatorEngine().netTons;
        final benchmark = ApiConstants.peerBenchmarks[_selectedSector] ??
            (name: 'University Campus', value: 120.00);

        final diffPct = benchmark.value > 0
            ? ((totalNum - benchmark.value).abs() / benchmark.value * 100).round()
            : 0;
        final isBelow = totalNum <= benchmark.value;
        final indexText =
            isBelow ? '$diffPct% below benchmark' : '$diffPct% above benchmark';
        final indexColor = isBelow ? AppColors.success : AppColors.error;

        final checks = _buildChecks(snap);
        final passedCount = checks.where((c) => c.passed).length;

        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderSubtle,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.secondaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.verified_outlined,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ESG Audit Readiness & Verification',
                            style: AppTypography.titleMedium,
                          ),
                          Text(
                            hasWorkspace
                                ? 'Live check against Supabase records & snapshots'
                                : 'Guest Preview • ISO 14064-1 & GHG Protocol',
                            style: AppTypography.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.lightBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Peer Sector Benchmark Comparison',
                            style: AppTypography.labelLarge.copyWith(fontSize: 13),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            value: _selectedSector,
                            decoration: InputDecoration(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            items: ApiConstants.peerBenchmarks.entries.map((entry) {
                              return DropdownMenuItem<String>(
                                value: entry.key,
                                child: Text(
                                  '${entry.value.name} (${entry.value.value.toStringAsFixed(1)} tCO₂e)',
                                  style: AppTypography.bodyMedium,
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedSector = val);
                              }
                            },
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Verified Net Footprint',
                                    style: AppTypography.bodySmall,
                                  ),
                                  Text(
                                    '${totalNum.toStringAsFixed(2)} tCO₂e',
                                    style: AppTypography.titleMedium,
                                  ),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'Peer Variance',
                                    style: AppTypography.bodySmall,
                                  ),
                                  Text(
                                    indexText,
                                    style: AppTypography.titleMedium.copyWith(
                                      color: indexColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Audit Readiness Checklist',
                          style: AppTypography.titleMedium.copyWith(fontSize: 14),
                        ),
                        Text(
                          '$passedCount / ${checks.length} Passed',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: passedCount == checks.length
                                ? AppColors.primaryDark
                                : AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    for (final item in checks)
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: item.passed
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFFFBEB),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: item.passed
                                ? const Color(0xFFA7F3D0)
                                : const Color(0xFFFDE68A),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              item.passed
                                  ? Icons.check_circle_rounded
                                  : Icons.info_outline_rounded,
                              size: 20,
                              color: item.passed
                                  ? const Color(0xFF059669)
                                  : const Color(0xFFD97706),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: AppColors.dark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.detail,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                    if (_statusMessage != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _statusIsError
                              ? const Color(0xFFFEF2F2)
                              : const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _statusMessage!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _statusIsError
                                ? const Color(0xFF991B1B)
                                : const Color(0xFF065F46),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 16),

                    ElevatedButton.icon(
                      onPressed: _isRecomputing ? null : _runRealVerification,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: _isRecomputing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(Colors.white),
                              ),
                            )
                          : const Icon(Icons.sync_rounded),
                      label: Text(
                        _isRecomputing
                            ? 'Verifying & Syncing Snapshot...'
                            : (hasWorkspace
                                ? 'Verify & Recompute Cloud Snapshot'
                                : 'Inspect Guest Preview'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
