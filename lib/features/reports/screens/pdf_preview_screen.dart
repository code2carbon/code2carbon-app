import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../attachments/providers/attachment_provider.dart';
import '../../auth/providers/auth_provider.dart';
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
import '../../members/models/member_models.dart';
import '../providers/report_provider.dart';
import '../services/pdf_report_generator.dart';
import 'report_history_screen.dart';

class PdfPreviewScreen extends StatefulWidget {
  const PdfPreviewScreen({super.key});

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  final _workspace = WorkspaceProvider();
  final _snapshotProvider = CalculationSnapshotProvider();
  final _reportProvider = ReportProvider();
  final _engine = CalculatorEngine();
  String? _archiveError;
  String? _archiveSuccess;

  Future<Uint8List> _buildPdfBytes() async {
    if (_workspace.hasActiveWorkspace &&
        _workspace.activeInstitution != null &&
        _workspace.activePeriod != null) {
      final snap = _snapshotProvider.savedSnapshot ??
          _snapshotProvider.computeLiveSnapshot(_workspace);
      final logoBytes = await _reportProvider.fetchInstitutionLogoBytes();
      final user = AuthProvider().currentUser;

      return PdfReportGenerator.generateFromWorkspaceSnapshot(
        institution: _workspace.activeInstitution!,
        period: _workspace.activePeriod!,
        snapshot: snap,
        logoBytes: logoBytes,
        generatedByLabel:
            user.fullName.isNotEmpty ? user.fullName : user.email,
        reportStatusLabel: _snapshotProvider.savedSnapshot != null
            ? 'VERIFIED SNAPSHOT'
            : 'LIVE PREVIEW',
        evidenceAttachmentCount: AttachmentProvider().items.length,
        vehicles: VehicleProvider().items,
        energy: EnergyProvider().items,
        generators: GeneratorProvider().items,
        lpg: LpgProvider().items,
        paper: PaperProvider().items,
        solar: SolarProvider().items,
        trees: TreeProvider().items,
        waste: WasteProvider().items,
      );
    }
    return PdfReportGenerator.generateAccreditedReport(_engine);
  }

  Future<void> _archiveReport({required bool finalize}) async {
    setState(() {
      _archiveError = null;
      _archiveSuccess = null;
    });

    if (finalize) {
      final confirm = await AppConfirmDialog.show(
        context,
        title: 'Finalize Report Version?',
        message:
            'Finalizing creates an immutable audit record stored in Supabase Storage. Finalized versions cannot be modified or overwritten.',
        confirmLabel: 'Finalize & Archive',
      );
      if (!confirm || !mounted) return;
    }

    final res = await _reportProvider.generateAndArchiveReport(
      workspace: _workspace,
      finalize: finalize,
    );
    if (!mounted) return;
    if (!res.success) {
      setState(() => _archiveError = res.message);
      return;
    }

    setState(() {
      _archiveSuccess = res.message ?? 'Archived.';
    });
  }

  void _openHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ReportHistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasWorkspace = _workspace.hasActiveWorkspace;
    final canArchive = hasWorkspace && _workspace.canCreate(AppModule.reports);
    final rawName = hasWorkspace
        ? (_workspace.activeInstitution?.name ?? 'Institution')
        : _engine.profile.name;
    final fileName =
        'CarbonTrack_${rawName.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')}_Audit.pdf';

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: Text(
          'Accredited Carbon Report',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: AppColors.cardBg,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.borderSubtle),
        ),
        actions: [
          if (hasWorkspace)
            AppIconButton(
              tooltip: 'Report History',
              icon: Icons.history_rounded,
              color: AppColors.textPrimary,
              onPressed: _openHistory,
            ),
          AppIconButton(
            tooltip: 'Share PDF',
            icon: Icons.share_outlined,
            color: AppColors.textPrimary,
            onPressed: () async {
              final pdfBytes = await _buildPdfBytes();
              await Printing.sharePdf(
                bytes: pdfBytes,
                filename: fileName,
              );
            },
          ),
          const SizedBox(width: AppSpacing.xxs),
        ],
      ),
      body: ListenableBuilder(
        listenable: _reportProvider,
        builder: (context, _) {
          return Column(
            children: [
              if (_reportProvider.isArchiving)
                const LinearProgressIndicator(
                  minHeight: 3,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primaryLight,
                ),
              if (_archiveError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    0,
                  ),
                  child: AppCard(
                    backgroundColor: const Color(0xFFFDEDEC),
                    borderColor: const Color(0xFFF5B7B1),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.error,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            _archiveError!,
                            style: AppTypography.bodySmall.copyWith(
                              color: const Color(0xFFA93226),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        AppIconButton(
                          tooltip: 'Dismiss',
                          icon: Icons.close_rounded,
                          color: const Color(0xFFA93226),
                          onPressed: () => setState(() => _archiveError = null),
                        ),
                      ],
                    ),
                  ),
                ),
              if (_archiveSuccess != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    0,
                  ),
                  child: AppCard(
                    backgroundColor: AppColors.primaryLight,
                    borderColor: AppColors.primary.withValues(alpha: 0.35),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          color: AppColors.primaryDark,
                          size: 18,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            _archiveSuccess!,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        AppButton.text(
                          label: 'View History',
                          onPressed: _openHistory,
                        ),
                        AppIconButton(
                          tooltip: 'Dismiss',
                          icon: Icons.close_rounded,
                          color: AppColors.primaryDark,
                          onPressed: () =>
                              setState(() => _archiveSuccess = null),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: PdfPreview(
                  build: (format) => _buildPdfBytes(),
                  initialPageFormat: PdfPageFormat.a4,
                  allowPrinting: true,
                  allowSharing: true,
                  canChangePageFormat: false,
                  pdfFileName: fileName,
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: !canArchive
          ? null
          : ListenableBuilder(
              listenable: _reportProvider,
              builder: (context, _) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.cardBg,
                    border: Border(
                      top: BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: AppButton.outlined(
                            label: 'Save Draft',
                            icon: Icons.save_outlined,
                            expand: true,
                            onPressed: _reportProvider.isArchiving
                                ? null
                                : () => _archiveReport(finalize: false),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: AppButton.primary(
                            label: 'Finalize Report',
                            icon: Icons.verified_outlined,
                            onPressed: _reportProvider.isArchiving
                                ? null
                                : () => _archiveReport(finalize: true),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
