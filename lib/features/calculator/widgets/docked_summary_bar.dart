import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../app/theme/app_colors.dart';
import '../../institutions/providers/workspace_provider.dart';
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

class DockedSummaryBar extends StatelessWidget {
  final VoidCallback onOpenFinalTab;
  final VoidCallback onExportCsv;

  const DockedSummaryBar({
    super.key,
    required this.onOpenFinalTab,
    required this.onExportCsv,
  });

  @override
  Widget build(BuildContext context) {
    final engine = CalculatorEngine();
    final workspace = WorkspaceProvider();
    final snapshotProvider = CalculationSnapshotProvider();

    return ListenableBuilder(
      listenable: Listenable.merge([
        workspace,
        snapshotProvider,
        VehicleProvider(),
        EnergyProvider(),
        GeneratorProvider(),
        LpgProvider(),
        PaperProvider(),
        SolarProvider(),
        TreeProvider(),
        WasteProvider(),
        engine,
      ]),
      builder: (context, _) {
        final bool isInitialSync = workspace.hasActiveWorkspace &&
            !snapshotProvider.areCategoriesReady(workspace) &&
            !snapshotProvider.hasLoaded;

        final double gross;
        final double offsets;
        final double net;

        if (workspace.hasActiveWorkspace) {
          final live = snapshotProvider.stableLiveOrSavedSnapshot(workspace);
          gross = live.grossTons;
          offsets = live.offsetsTons;
          net = live.netTons;
        } else {
          gross = engine.grossTons;
          offsets = engine.totalCleanOffsetsTons;
          net = engine.netTons;
        }

        final isNegative = net < 0;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border(
              top: BorderSide(
                color: AppColors.borderSubtle.withValues(alpha: 0.8),
                width: 1,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _MiniTag(
                            label: isInitialSync
                                ? 'Gross Syncing...'
                                : 'Gross ${gross.toStringAsFixed(2)}t',
                            bgColor: const Color(0xFFF1F5F9),
                            textColor: const Color(0xFF475569),
                          ),
                          const SizedBox(width: 6),
                          _MiniTag(
                            label: isInitialSync
                                ? 'Offsets ...'
                                : '-${offsets.toStringAsFixed(2)}t offset',
                            bgColor: const Color(0xFFF0FDF4),
                            textColor: const Color(0xFF16A34A),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              'Net: ',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              isInitialSync
                                  ? 'Syncing...'
                                  : (workspace.hasActiveWorkspace
                                      ? '${net.toStringAsFixed(2)} tCO₂e'
                                      : '${net.toStringAsFixed(2)} tCO₂e/yr'),
                              style: GoogleFonts.inter(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: isInitialSync
                                    ? AppColors.textSecondary
                                    : (isNegative
                                        ? const Color(0xFF059669)
                                        : const Color(0xFF0F172A)),
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.ios_share_outlined,
                        size: 18,
                        color: Color(0xFF475569),
                      ),
                      tooltip: 'Export CSV',
                      onPressed: onExportCsv,
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: onOpenFinalTab,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F172A),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 8.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.analytics_outlined, size: 15),
                      label: Text(
                        'View Summary',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniTag extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _MiniTag({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}
