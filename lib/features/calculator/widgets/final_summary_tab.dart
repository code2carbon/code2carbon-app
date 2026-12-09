import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Snapshot updated.'),
        backgroundColor: res.success ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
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
        _engine,
      ]),
      builder: (context, _) {
        final hasWorkspace = _workspace.hasActiveWorkspace;
        final categoriesReady =
            _snapshotProvider.areCategoriesReady(_workspace);
        if (hasWorkspace && !categoriesReady && !_snapshotProvider.hasLoaded) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: CircularProgressIndicator(),
            ),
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
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF064E3B),
                    Color(0xFF047857),
                    Color(0xFF0D9488),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF064E3B).withValues(alpha: 0.15),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.eco_rounded, color: Colors.white, size: 18),
                          const SizedBox(width: 7),
                          Text(
                            isCarbonNegative
                                ? 'NET CARBON SINK (NEGATIVE)'
                                : 'NET CARBON FOOTPRINT',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: Colors.white.withValues(alpha: 0.9),
                            ),
                          ),
                        ],
                      ),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            institutionLabel,
                            style: GoogleFonts.inter(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
                        net.toStringAsFixed(2),
                        style: GoogleFonts.inter(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.0,
                          letterSpacing: -1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        hasWorkspace ? 'tCO₂e' : 'tCO₂e / yr',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.88),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${(net * 1000.0).toStringAsFixed(0)} kg CO₂e mathematical net balance',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Divider(color: Colors.white.withValues(alpha: 0.2), height: 1),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _StatColumn(
                        label: 'Gross Emissions',
                        value: '${gross.toStringAsFixed(2)} t',
                      ),
                      _StatColumn(
                        label: 'Clean Offsets',
                        value: '-${offsets.toStringAsFixed(2)} t',
                        color: const Color(0xFF6EE7B7),
                      ),
                      _StatColumn(
                        label: 'Per Capita',
                        value: '${perCapita.toStringAsFixed(2)} t/cap',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Itemized Scope Breakdown
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Inventory Scope Breakdown',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Audited GHG Protocol Scope Separation (v1.0.0)',
                    style: AppTypography.bodySmall,
                  ),
                  const SizedBox(height: 14),
                  _ScopeBreakdownRow(
                    title: 'Scope 1: Direct Combustion',
                    subtitle: 'Diesel Generators, LPG Kitchens, Fleet Fuel, Natural Gas',
                    tons: s1,
                    color: const Color(0xFFEA580C),
                    totalGross: gross,
                  ),
                  const Divider(height: 20, color: AppColors.borderDivider),
                  _ScopeBreakdownRow(
                    title: 'Scope 2: Purchased Electricity',
                    subtitle: 'Grid utilities & campus EVs (CEA Factor: 0.792)',
                    tons: s2,
                    color: const Color(0xFF2563EB),
                    totalGross: gross,
                  ),
                  const Divider(height: 20, color: AppColors.borderDivider),
                  _ScopeBreakdownRow(
                    title: 'Scope 3: Indirect Value Chain',
                    subtitle: 'Staff/Student Commuter, Department & Baseline Paper',
                    tons: s3,
                    color: const Color(0xFF7C3AED),
                    totalGross: gross,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (live != null) ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Category Totals (Active Period)',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _CategoryLine('Fleet & Vehicles', live.vehicleTons),
                    _CategoryLine('Electricity & Energy', live.energyTons),
                    _CategoryLine('Backup Generators', live.generatorTons),
                    _CategoryLine('LPG Dining & Mess', live.lpgTons),
                    _CategoryLine(
                      'Paper (Dept ${live.paperDeptTons.toStringAsFixed(2)}t + Students ${live.paperStudentBaselineTons.toStringAsFixed(2)}t)',
                      live.paperTons,
                    ),
                    const Divider(height: 16, color: AppColors.borderDivider),
                    _CategoryLine('Solar PV Offsets', -live.solarOffsetTons, isOffset: true),
                    _CategoryLine('Native Tree Sinks', -live.treeSinkTons, isOffset: true),
                    _CategoryLine('Waste Recycling', -live.wasteOffsetTons, isOffset: true),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Benchmarking Indicators
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Benchmarking Indicators',
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.dark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _IntensityBox(
                          icon: Icons.person_outline_rounded,
                          label: 'Per-Capita Carbon',
                          value: '${perCapita.toStringAsFixed(2)} t',
                          unit: 'CO₂e/person',
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _IntensityBox(
                          icon: Icons.square_foot_rounded,
                          label: 'Spatial Density',
                          value: '${perSqm.toStringAsFixed(1)} kg',
                          unit: 'CO₂e/m²',
                          color: const Color(0xFF059669),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Verified Calculation Snapshot Sync (replaces simulated AI stub)
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FF),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.verified_outlined,
                          color: Color(0xFF4F46E5),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Verified Calculation Snapshot',
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.dark,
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
                    const SizedBox(height: 10),
                    Material(
                      color: Colors.transparent,
                      child: SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        title: Text(
                          'Include Student Paper Baseline (0.75 kg/student/yr)',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.dark,
                          ),
                        ),
                        subtitle: Text(
                          'Disable if student exam/courseware reams are already entered in Paper logs.',
                          style: AppTypography.bodySmall.copyWith(fontSize: 11),
                        ),
                        value: _snapshotProvider.includeStudentPaperBaseline,
                        onChanged: _workspace.activeRole == 'viewer'
                            ? null
                            : (val) => _snapshotProvider
                                .setIncludeStudentPaperBaseline(
                                  val,
                                  workspace: _workspace,
                                ),
                      ),
                    ),
                    if (saved != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: hasUnsavedDelta
                              ? const Color(0xFFFFFBEB)
                              : const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: hasUnsavedDelta
                                ? const Color(0xFFFDE68A)
                                : const Color(0xFFBBF7D0),
                          ),
                        ),
                        child: Text(
                          hasUnsavedDelta
                              ? 'Inventory changed since last snapshot (${saved.netTons.toStringAsFixed(3)} t saved vs ${net.toStringAsFixed(3)} t live). Tap Recompute & Save to update.'
                              : 'Last persisted snapshot: ${saved.calculatedAt != null ? DateFormat('MMM d, yyyy · HH:mm').format(saved.calculatedAt!.toLocal()) : 'Saved'} · Net ${saved.netTons.toStringAsFixed(3)} tCO₂e (${saved.factorVersion})',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: hasUnsavedDelta
                                ? const Color(0xFF92400E)
                                : const Color(0xFF166534),
                          ),
                        ),
                      ),
                    ],
                    if (_snapshotProvider.errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _snapshotProvider.errorMessage!,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: (_snapshotProvider.isRecomputing ||
                                _workspace.activePeriod == null ||
                                _workspace.activeRole == 'viewer')
                            ? null
                            : _recomputeAndSaveSnapshot,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          backgroundColor: const Color(0xFF2563EB),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        icon: _snapshotProvider.isRecomputing
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.cloud_done_outlined, size: 18),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _snapshotProvider.isRecomputing
                                ? 'Computing Snapshot...'
                                : 'Recompute & Save Verified Snapshot',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.w600,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Accredited PDF Report Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: Color(0xFF059669),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Accredited Multi-Page PDF',
                              style: GoogleFonts.inter(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: AppColors.dark,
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
                  const SizedBox(height: 10),
                  Text(
                    'Export an audit-ready multi-page report with verified certificates, vector charts, hotspot bars, and IPCC methodology disclosures.',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF64748B),
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: widget.onOpenPdfReport,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Preview & Print Official PDF Report',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (hasWorkspace) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ReportHistoryScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.history_rounded, size: 18),
                        label: const Text('View Archived Report History'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 30),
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
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: const Color(0xFF334155),
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            '${tons.toStringAsFixed(3)} t',
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isOffset ? const Color(0xFF059669) : AppColors.dark,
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
          style: GoogleFonts.inter(
            fontSize: 10.5,
            color: Colors.white.withValues(alpha: 0.75),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: color,
          ),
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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.dark,
                  ),
                ),
              ],
            ),
            Text(
              '${tons.toStringAsFixed(2)} t (${pct.toStringAsFixed(0)}%)',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(subtitle, style: AppTypography.bodySmall.copyWith(fontSize: 11)),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: (pct / 100.0).clamp(0.0, 1.0),
            backgroundColor: const Color(0xFFF1F5F9),
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 5,
          ),
        ),
      ],
    );
  }
}

class _IntensityBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String unit;
  final Color color;

  const _IntensityBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.unit,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: color),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF475569),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.dark,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            unit,
            style: GoogleFonts.inter(
              fontSize: 10,
              color: const Color(0xFF94A3B8),
            ),
          ),
        ],
      ),
    );
  }
}
