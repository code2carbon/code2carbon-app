import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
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
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs,
          ),
          decoration: const BoxDecoration(
            color: AppColors.cardBg,
            border: Border(
              top: BorderSide(color: AppColors.borderSubtle, width: 1),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Line 1: Net Total prominently on a single compact line
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              'Net: ',
                              style: AppTypography.bodySmall.copyWith(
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
                              style: AppTypography.titleMedium.copyWith(
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                                color: isInitialSync
                                    ? AppColors.textSecondary
                                    : (isNegative
                                        ? AppColors.success
                                        : AppColors.textPrimary),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Line 2: Gross & Offset inline together (never wraps onto 3rd line)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text.rich(
                          TextSpan(
                            style: AppTypography.meta.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                            children: isInitialSync
                                ? const [
                                    TextSpan(text: 'Syncing gross & offsets...'),
                                  ]
                                : [
                                    TextSpan(
                                      text: 'Gross ${gross.toStringAsFixed(2)}t',
                                    ),
                                    const TextSpan(text: '  ·  '),
                                    TextSpan(
                                      text:
                                          '-${offsets.toStringAsFixed(2)}t offset',
                                      style: const TextStyle(
                                        color: AppColors.primaryDark,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                AppIconButton(
                  icon: Icons.ios_share_outlined,
                  tooltip: 'Export CSV',
                  onPressed: onExportCsv,
                ),
                const SizedBox(width: AppSpacing.xxs),
                FilledButton.icon(
                  onPressed: onOpenFinalTab,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  icon: const Icon(Icons.analytics_outlined, size: 16),
                  label: Text(
                    'View Summary',
                    style: AppTypography.labelMedium.copyWith(
                      color: Colors.white,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
