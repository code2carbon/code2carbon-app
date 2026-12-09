import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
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
import '../services/workspace_csv_exporter.dart';
import '../widgets/docked_summary_bar.dart';
import '../widgets/energy_ledger_widget.dart';
import '../widgets/final_summary_tab.dart';
import '../widgets/generator_ledger_widget.dart';
import '../widgets/institution_profile_card.dart';
import '../widgets/lpg_ledger_widget.dart';
import '../widgets/paper_ledger_widget.dart';
import '../widgets/solar_offset_widget.dart';
import '../widgets/tree_offset_widget.dart';
import '../widgets/vehicle_ledger_widget.dart';
import '../widgets/waste_offset_widget.dart';

class CalculatorScreen extends StatefulWidget {
  final VoidCallback onOpenPdfReport;

  const CalculatorScreen({
    super.key,
    required this.onOpenPdfReport,
  });

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  int _selectedCategoryIndex = 0;
  final ScrollController _scrollController = ScrollController();

  final List<({String label, IconData icon})> _categories = const [
    (label: 'Profile', icon: Icons.apartment_rounded),
    (label: 'Vehicles', icon: Icons.directions_car_rounded),
    (label: 'Energy', icon: Icons.bolt_rounded),
    (label: 'Generators', icon: Icons.electrical_services_rounded),
    (label: 'LPG', icon: Icons.outdoor_grill_rounded),
    (label: 'Paper', icon: Icons.menu_book_rounded),
    (label: 'Solar', icon: Icons.solar_power_rounded),
    (label: 'Trees', icon: Icons.park_rounded),
    (label: 'Waste', icon: Icons.recycling_rounded),
    (label: 'Summary', icon: Icons.analytics_rounded),
  ];

  void _onCategorySelected(int index) {
    setState(() {
      _selectedCategoryIndex = index;
    });
    if (_scrollController.hasClients) {
      final disableMotion = MediaQuery.disableAnimationsOf(context);
      if (disableMotion) {
        _scrollController.jumpTo(0);
      } else {
        _scrollController.animateTo(
          0,
          duration: AppDurations.transition,
          curve: Curves.easeOut,
        );
      }
    }
  }

  void _exportCsv() {
    final workspace = WorkspaceProvider();
    final String csvData;
    final String subject;

    if (workspace.hasActiveWorkspace &&
        workspace.activeInstitution != null &&
        workspace.activePeriod != null) {
      final snapProvider = CalculationSnapshotProvider();
      final snap = snapProvider.areCategoriesReady(workspace)
          ? snapProvider.computeLiveSnapshot(workspace)
          : (snapProvider.savedSnapshot ??
              snapProvider.computeLiveSnapshot(workspace));
      csvData = WorkspaceCsvExporter.generateCsv(
        institution: workspace.activeInstitution!,
        period: workspace.activePeriod!,
        snapshot: snap,
        vehicles: VehicleProvider().items,
        energy: EnergyProvider().items,
        generators: GeneratorProvider().items,
        lpg: LpgProvider().items,
        paper: PaperProvider().items,
        solar: SolarProvider().items,
        trees: TreeProvider().items,
        waste: WasteProvider().items,
      );
      subject =
          '${workspace.activeInstitution!.name} - ${workspace.activePeriod!.name} Carbon Ledger.csv';
    } else {
      csvData = CalculatorEngine().generateCsvReport();
      subject = 'CarbonTrack Institutional Assessment Ledger.csv';
    }

    Share.share(csvData, subject: subject);
  }

  String? _moduleForTab(int index) {
    switch (index) {
      case 1:
        return AppModule.vehicles;
      case 2:
        return AppModule.energy;
      case 3:
        return AppModule.generators;
      case 4:
        return AppModule.lpg;
      case 5:
        return AppModule.paper;
      case 6:
        return AppModule.solar;
      case 7:
        return AppModule.trees;
      case 8:
        return AppModule.waste;
      case 9:
        return AppModule.reports;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final workspace = WorkspaceProvider();
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return ListenableBuilder(
      listenable: workspace,
      builder: (context, _) {
        final activeModule = _moduleForTab(_selectedCategoryIndex);
        final canViewModule =
            activeModule == null || workspace.canView(activeModule);
        final isReadOnlyModule = workspace.hasActiveWorkspace &&
            (workspace.activeRole == 'viewer' ||
                (activeModule != null &&
                    !workspace.canCreate(activeModule) &&
                    !workspace.canUpdate(activeModule)));

        Widget activeContent;
        if (!canViewModule) {
          activeContent = _RestrictedModuleCard(
            moduleLabel: AppModule.labelFor(activeModule),
            role: workspace.activeRole ?? 'member',
          );
        } else {
          switch (_selectedCategoryIndex) {
            case 0:
              activeContent = const InstitutionProfileCard();
              break;
            case 1:
              activeContent = const VehicleLedgerWidget();
              break;
            case 2:
              activeContent = const EnergyLedgerWidget();
              break;
            case 3:
              activeContent = const GeneratorLedgerWidget();
              break;
            case 4:
              activeContent = const LpgLedgerWidget();
              break;
            case 5:
              activeContent = const PaperLedgerWidget();
              break;
            case 6:
              activeContent = const SolarOffsetWidget();
              break;
            case 7:
              activeContent = const TreeOffsetWidget();
              break;
            case 8:
              activeContent = const WasteOffsetWidget();
              break;
            case 9:
            default:
              activeContent = FinalSummaryTab(
                onOpenPdfReport: widget.onOpenPdfReport,
              );
              break;
          }

          if (isReadOnlyModule) {
            final sectionLabel = activeModule == null
                ? 'Institution Profile'
                : AppModule.labelFor(activeModule);
            activeContent = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  backgroundColor: const Color(0xFFFFFBEB),
                  borderColor: AppColors.warning.withValues(alpha: 0.45),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.sm,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 18,
                        color: Color(0xFFB45309),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'Read-only access for $sectionLabel (${(workspace.activeRole ?? 'viewer').toUpperCase()}).',
                          style: AppTypography.bodySmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                ExcludeFocus(
                  child: AbsorbPointer(
                    child: Opacity(
                      opacity: 0.85,
                      child: activeContent,
                    ),
                  ),
                ),
              ],
            );
          }
        }

        return Scaffold(
          backgroundColor: AppColors.lightBg,
          body: Column(
            children: [
              // Horizontal category strip on clean white header with green active pill
              Container(
                color: AppColors.cardBg,
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  child: Row(
                    children: List.generate(_categories.length, (index) {
                      final cat = _categories[index];
                      final isSelected = _selectedCategoryIndex == index;
                      return Padding(
                        padding: const EdgeInsets.only(right: AppSpacing.xs),
                        child: Material(
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          child: InkWell(
                            onTap: () => _onCategorySelected(index),
                            borderRadius: BorderRadius.circular(AppRadius.xl),
                            child: AnimatedContainer(
                              duration: disableMotion
                                  ? Duration.zero
                                  : AppDurations.feedback,
                              constraints: const BoxConstraints(minHeight: 38),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm + 2,
                                vertical: AppSpacing.xs,
                              ),
                              decoration: BoxDecoration(
                                borderRadius:
                                    BorderRadius.circular(AppRadius.xl),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.borderSubtle,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    cat.icon,
                                    size: 16,
                                    color: isSelected
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: AppSpacing.xs - 2),
                                  Text(
                                    cat.label,
                                    style: AppTypography.labelMedium.copyWith(
                                      fontSize: 12.5,
                                      color: isSelected
                                          ? Colors.white
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),

              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.borderDivider,
              ),

              // Scrollable active content
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: AppSpacing.screenPadding,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: activeContent,
                    ),
                  ),
                ),
              ),

              // Sticky docked summary footer
              DockedSummaryBar(
                onOpenFinalTab: () => _onCategorySelected(9),
                onExportCsv: _exportCsv,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RestrictedModuleCard extends StatelessWidget {
  final String moduleLabel;
  final String role;

  const _RestrictedModuleCard({
    required this.moduleLabel,
    required this.role,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Color(0xFFFDEDEC),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_person_rounded,
              color: AppColors.error,
              size: 28,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '$moduleLabel Access Restricted',
            style: AppTypography.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            'Your current workspace role (${role.toUpperCase()}) or custom module permissions do not permit viewing $moduleLabel.',
            style: AppTypography.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
