import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:share_plus/share_plus.dart';
import '../../../app/theme/app_colors.dart';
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
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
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
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        size: 17,
                        color: Color(0xFFB45309),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Read-only access for $sectionLabel (${(workspace.activeRole ?? 'viewer').toUpperCase()}).',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
              // Elegant, eye-friendly pill category nav
              Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: List.generate(_categories.length, (index) {
                      final cat = _categories[index];
                      final isSelected = _selectedCategoryIndex == index;
                      return Padding(
                        padding: const EdgeInsets.only(right: 6.0),
                        child: InkWell(
                          onTap: () => _onCategorySelected(index),
                          borderRadius: BorderRadius.circular(20),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  cat.icon,
                                  size: 14,
                                  color: isSelected
                                      ? Colors.white
                                      : const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  cat.label,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white
                                        : const Color(0xFF475569),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),

              // Thin divider
              Container(height: 1, color: AppColors.borderDivider),

              // Scrollable active content
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                  child: activeContent,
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
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: Color(0xFFFEF2F2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_person_rounded,
              color: AppColors.error,
              size: 32,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '$moduleLabel Access Restricted',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.dark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Your current workspace role (${role.toUpperCase()}) or custom module permissions do not permit viewing $moduleLabel.',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
