import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import '../../../app/theme/app_colors.dart';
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
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Finalize Report Version?'),
          content: const Text(
            'Finalizing creates an immutable audit record stored in Supabase Storage. Finalized versions cannot be modified or overwritten.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Finalize & Archive'),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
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
      appBar: AppBar(
        title: const Text(
          'Accredited Carbon Report',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.dark,
        elevation: 1,
        actions: [
          if (hasWorkspace)
            IconButton(
              tooltip: 'Report History',
              icon: const Icon(Icons.history_rounded),
              onPressed: _openHistory,
            ),
          IconButton(
            tooltip: 'Share PDF',
            icon: const Icon(Icons.share_outlined),
            onPressed: () async {
              final pdfBytes = await _buildPdfBytes();
              await Printing.sharePdf(
                bytes: pdfBytes,
                filename: fileName,
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _reportProvider,
        builder: (context, _) {
          return Column(
            children: [
              if (_reportProvider.isArchiving)
                const LinearProgressIndicator(minHeight: 3),
              if (_archiveError != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  color: const Color(0xFFFEF2F2),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _archiveError!,
                          style: const TextStyle(
                            color: Color(0xFF991B1B),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () => setState(() => _archiveError = null),
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
              if (_archiveSuccess != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  color: const Color(0xFFECFDF5),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        color: AppColors.primaryDark,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _archiveSuccess!,
                          style: const TextStyle(
                            color: Color(0xFF065F46),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _openHistory,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primaryDark,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'View History',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 4),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () => setState(() => _archiveSuccess = null),
                        constraints: const BoxConstraints(),
                        padding: EdgeInsets.zero,
                      ),
                    ],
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
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _reportProvider.isArchiving
                                ? null
                                : () => _archiveReport(finalize: false),
                            icon: const Icon(Icons.save_outlined, size: 18),
                            label: const Text('Save Draft'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _reportProvider.isArchiving
                                ? null
                                : () => _archiveReport(finalize: true),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                            icon: const Icon(Icons.verified_outlined, size: 18),
                            label: const Text('Finalize Report'),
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
