import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../reports/screens/report_history_screen.dart';
import '../models/calculation_snapshot_model.dart';
import '../providers/calculation_snapshot_provider.dart';
import '../providers/energy_provider.dart';
import '../providers/generator_provider.dart';
import '../providers/lpg_provider.dart';
import '../providers/paper_provider.dart';
import '../providers/solar_provider.dart';
import '../providers/tree_provider.dart';
import '../providers/vehicle_provider.dart';
import '../providers/waste_provider.dart';
import '../services/calculator_engine.dart';

class FinalSummaryTab extends StatefulWidget {
  final VoidCallback onOpenPdfReport;

  const FinalSummaryTab({
    super.key,
    required this.onOpenPdfReport,
  });

  @override
  State<FinalSummaryTab> createState() => _FinalSummaryTabState();
}

class _FinalSummaryTabState extends State<FinalSummaryTab> {
  final _engine = CalculatorEngine();
  final _workspace = WorkspaceProvider();
  final _snapshotProvider = CalculationSnapshotProvider();

  Future<void> _recomputeAndSaveSnapshot() async {
    final res = await _snapshotProvider.recomputeAndSaveSnapshot(_workspace);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Snapshot updated.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to update snapshot.');
    }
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
        _engine,
      ]),
      builder: (context, _) {
        final hasWorkspace = _workspace.hasActiveWorkspace;
        final categoriesReady =
            _snapshotProvider.areCategoriesReady(_workspace);
        if (hasWorkspace && !categoriesReady && !_snapshotProvider.hasLoaded) {
          return const AppStateView.loading(
            title: 'Syncing verified carbon totals...',
          );
        }
        final CalculationSnapshot? live = hasWorkspace
            ? _snapshotProvider.stableLiveOrSavedSnapshot(_workspace)
            : null;
        final saved = hasWorkspace ? _snapshotProvider.savedSnapshot : null;

        final institutionLabel = hasWorkspace
            ? '${_workspace.activeInstitution?.name ?? 'Institution'} · ${_workspace.activePeriod?.name ?? 'Period'}'
            : _engine.profile.name;

        final double gross = live?.grossTons ?? _engine.grossTons;
        final double offsets = live?.offsetsTons ?? _engine.totalCleanOffsetsTons;
        final double net = live?.netTons ?? _engine.netTons;
        final double s1 = live?.scope1Tons ?? _engine.totalScope1Tons;
        final double s2 = live?.scope2Tons ?? _engine.totalScope2Tons;
        final double s3 = live?.scope3Tons ?? _engine.totalScope3Tons;
        final double perCapita = live?.perCapitaTons ?? _engine.perCapitaTons;
        final double perSqm = live?.perSqmKg ?? _engine.perSqmKg;
        final bool isCarbonNegative = net < 0;
        final bool hasUnsavedDelta = hasWorkspace &&
            categoriesReady &&
            live != null &&
            saved != null &&
            (saved.netTons - live.netTons).abs() > 0.001;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Net Footprint Hero
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: AppColors.heroGreenGradient,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.eco_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          isCarbonNegative
                              ? 'NET CARBON SINK (NEGATIVE)'
                              : 'NET CARBON FOOTPRINT',
                          style: AppTypography.meta.copyWith(
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.7,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm - 2,
                            vertical: AppSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            institutionLabel,
                            style: AppTypography.meta.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          net.toStringAsFixed(2),
                          style: AppTypography.displayLarge.copyWith(
                            fontSize: 34,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.0,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          hasWorkspace ? 'tCO₂e' : 'tCO₂e / yr',
                          style: AppTypography.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Colors.white.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    '${(net * 1000.0).toStringAsFixed(0)} kg CO₂e mathematical net balance',
                    style: AppTypography.meta.copyWith(
                      color: Colors.white.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Divider(
                    color: Colors.white.withValues(alpha: 0.2),
                    height: 1,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: _StatColumn(
                          label: 'Gross Emissions',
                          value: '${gross.toStringAsFixed(2)} t',
                        ),
                      ),
                      Expanded(
                        child: _StatColumn(
                          label: 'Clean Offsets',
                          value: '-${offsets.toStringAsFixed(2)} t',
                          color: const Color(0xFFA7F3D0),
                        ),
                      ),
                      Expanded(
                        child: _StatColumn(
                          label: 'Per Capita',
                          value: '${perCapita.toStringAsFixed(2)} t/cap',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Benchmarking Indicators (crisp 2-col KPI tiles)
            Text(
              'Benchmarking Indicators',
              style: AppTypography.displaySmall.copyWith(fontSize: 17),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: _IntensityTile(
                    icon: Icons.person_outline_rounded,
                    label: 'Per-Capita Carbon',
                    value: '${perCapita.toStringAsFixed(2)} t',
                    unit: 'CO₂e / person',
                    color: AppColors.scope2,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _IntensityTile(
                    icon: Icons.square_foot_rounded,
                    label: 'Spatial Density',
                    value: '${perSqm.toStringAsFixed(1)} kg',
                    unit: 'CO₂e / m²',
                    color: AppColors.offset,
                  ),
                ),
              ],
            ),
            const Divider(
              height: AppSpacing.xl + 4,
              color: AppColors.borderDivider,
            ),

            // Inventory Scope Breakdown (open canvas)
            Text(
              'Inventory Scope Breakdown',
              style: AppTypography.displaySmall.copyWith(fontSize: 17),
            ),
            const SizedBox(height: 2),
            Text(
              'Audited GHG Protocol Scope Separation (v1.0.0)',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            _ScopeBreakdownRow(
              title: 'Scope 1: Direct Combustion',
              subtitle: 'Diesel Generators, LPG Kitchens, Fleet Fuel, Natural Gas',
              tons: s1,
              color: AppColors.scope1,
              totalGross: gross,
            ),
            const Divider(
              height: AppSpacing.lg,
              color: AppColors.borderDivider,
            ),
            _ScopeBreakdownRow(
              title: 'Scope 2: Purchased Electricity',
              subtitle: 'Grid utilities & campus EVs (CEA Factor: 0.792)',
              tons: s2,
              color: AppColors.scope2,
              totalGross: gross,
            ),
            const Divider(
              height: AppSpacing.lg,
              color: AppColors.borderDivider,
            ),
            _ScopeBreakdownRow(
              title: 'Scope 3: Indirect Value Chain',
              subtitle: 'Staff/Student Commuter, Department & Baseline Paper',
              tons: s3,
              color: AppColors.scope3,
              totalGross: gross,
            ),

            if (live != null) ...[
              const Divider(
                height: AppSpacing.xl + 4,
                color: AppColors.borderDivider,
              ),
              Text(
                'Category Totals (Active Period)',
                style: AppTypography.displaySmall.copyWith(fontSize: 17),
              ),
              const SizedBox(height: AppSpacing.sm),
              _CategoryLine('Fleet & Vehicles', live.vehicleTons),
              _CategoryLine('Electricity & Energy', live.energyTons),
              _CategoryLine('Backup Generators', live.generatorTons),
              _CategoryLine('LPG Dining & Mess', live.lpgTons),
              _CategoryLine(
                'Paper (Dept ${live.paperDeptTons.toStringAsFixed(2)}t + Students ${live.paperStudentBaselineTons.toStringAsFixed(2)}t)',
                live.paperTons,
              ),
              const Divider(
                height: AppSpacing.md,
                color: AppColors.borderDivider,
              ),
              _CategoryLine(
                'Solar PV Offsets',
                -live.solarOffsetTons,
                isOffset: true,
              ),
              _CategoryLine(
                'Native Tree Sinks',
                -live.treeSinkTons,
                isOffset: true,
              ),
              _CategoryLine(
                'Waste Recycling',
                -live.wasteOffsetTons,
                isOffset: true,
              ),
            ],

            const Divider(
              height: AppSpacing.xl + 4,
              color: AppColors.borderDivider,
            ),

            // Verified Calculation Snapshot Sync (open canvas)
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.secondaryLight,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: const Icon(
                    Icons.verified_outlined,
                    color: AppColors.secondary,
                    size: 19,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verified Calculation Snapshot',
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        hasWorkspace
                            ? 'Server-side PostgreSQL aggregation (calc-v1.0.0)'
                            : 'Sign in to an institution to persist snapshots',
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (hasWorkspace) ...[
              const SizedBox(height: AppSpacing.xs),
              AppSwitchTile(
                title: 'Include Student Paper Baseline (0.75 kg/student/yr)',
                subtitle:
                    'Disable if student exam/courseware reams are already entered in Paper logs.',
                value: _snapshotProvider.includeStudentPaperBaseline,
                onChanged: _workspace.activeRole == 'viewer'
                    ? null
                    : (val) =>
                        _snapshotProvider.setIncludeStudentPaperBaseline(
                          val,
                          workspace: _workspace,
                        ),
              ),
              if (saved != null) ...[
                const SizedBox(height: AppSpacing.xs),
                AppCard(
                  backgroundColor: hasUnsavedDelta
                      ? const Color(0xFFFEF7EC)
                      : AppColors.primaryLight,
                  borderColor: hasUnsavedDelta
                      ? const Color(0xFFF9E1B4)
                      : AppColors.primary.withValues(alpha: 0.3),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Text(
                    hasUnsavedDelta
                        ? 'Inventory changed since last snapshot (${saved.netTons.toStringAsFixed(3)} t saved vs ${net.toStringAsFixed(3)} t live). Tap Recompute & Save to update.'
                        : 'Last persisted snapshot: ${saved.calculatedAt != null ? DateFormat('MMM d, yyyy · HH:mm').format(saved.calculatedAt!.toLocal()) : 'Saved'} · Net ${saved.netTons.toStringAsFixed(3)} tCO₂e (${saved.factorVersion})',
                    style: AppTypography.meta.copyWith(
                      fontWeight: FontWeight.w600,
                      color: hasUnsavedDelta
                          ? const Color(0xFF9C6818)
                          : AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
              if (_snapshotProvider.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _snapshotProvider.errorMessage!,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AppButton.secondary(
                label: _snapshotProvider.isRecomputing
                    ? 'Computing Snapshot...'
                    : 'Recompute & Save Verified Snapshot',
                icon: Icons.cloud_done_outlined,
                isLoading: _snapshotProvider.isRecomputing,
                expand: true,
                onPressed: (_snapshotProvider.isRecomputing ||
                        _workspace.activePeriod == null ||
                        _workspace.activeRole == 'viewer')
                    ? null
                    : _recomputeAndSaveSnapshot,
              ),
            ],

            const Divider(
              height: AppSpacing.xl + 4,
              color: AppColors.borderDivider,
            ),

            // Accredited PDF Report Section (open canvas)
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
                    Icons.picture_as_pdf_rounded,
                    color: AppColors.primary,
                    size: 19,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Accredited Multi-Page PDF',
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Audit-ready ISO 14064 report',
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Export an audit-ready multi-page report with verified certificates, vector charts, hotspot bars, and IPCC methodology disclosures.',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton.primary(
              label: 'Preview & Print Official PDF Report',
              icon: Icons.download_rounded,
              onPressed: widget.onOpenPdfReport,
            ),
            if (hasWorkspace) ...[
              const SizedBox(height: AppSpacing.xs),
              AppButton.outlined(
                label: 'View Archived Report History',
                icon: Icons.history_rounded,
                expand: true,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ReportHistoryScreen(),
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
          ],
        );
      },
    );
  }
}

class _CategoryLine extends StatelessWidget {
  final String label;
  final double tons;
  final bool isOffset;

  const _CategoryLine(this.label, this.tons, {this.isOffset = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            '${tons.toStringAsFixed(3)} t',
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w700,
              color: isOffset ? AppColors.offset : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _StatColumn({
    required this.label,
    required this.value,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.meta.copyWith(
            color: Colors.white.withValues(alpha: 0.78),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            fontWeight: FontWeight.w700,
            color: color,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

class _ScopeBreakdownRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final double tons;
  final Color color;
  final double totalGross;

  const _ScopeBreakdownRow({
    required this.title,
    required this.subtitle,
    required this.tons,
    required this.color,
    required this.totalGross,
  });

  @override
  Widget build(BuildContext context) {
    final pct = totalGross > 0 ? (tons / totalGross * 100) : 0.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text(
              '${tons.toStringAsFixed(2)} t (${pct.toStringAsFixed(0)}%)',
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: AppTypography.meta.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (pct / 100.0).clamp(0.0, 1.0),
            backgroundColor: AppColors.surfaceSubtle,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}

class _IntensityTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color color;

  const _IntensityTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.cardBg,
      borderColor: AppColors.borderSubtle,
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: AppSpacing.xxs + 2),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.meta.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            value,
            style: AppTypography.displaySmall.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            unit,
            style: AppTypography.meta,
          ),
        ],
      ),
    );
  }
}
