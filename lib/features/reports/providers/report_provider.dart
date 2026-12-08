import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../attachments/models/attachment_model.dart';
import '../../attachments/providers/attachment_provider.dart';
import '../../attachments/repositories/attachment_repository.dart';
import '../../auth/providers/auth_provider.dart';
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
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/institution_report_model.dart';
import '../repositories/report_repository.dart';
import '../services/pdf_report_generator.dart';

/// Workspace-scoped provider for archived PDF reports & report history.
class ReportProvider extends ChangeNotifier {
  static final ReportProvider _instance = ReportProvider._internal();
  factory ReportProvider() => _instance;

  ReportProvider._internal({ReportRepository? repository})
      : _repository = repository ?? ReportRepository();

  final ReportRepository _repository;

  String? _boundInstitutionId;
  List<InstitutionReport> _reports = const [];
  bool _isLoading = false;
  bool _isArchiving = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<InstitutionReport> get reports => _reports;
  bool get isLoading => _isLoading;
  bool get isArchiving => _isArchiving;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  Future<void> syncWithWorkspace(
    WorkspaceProvider workspace, {
    bool forceRefresh = false,
  }) async {
    final instId = workspace.activeInstitutionId;
    if (instId == null || !workspace.canView(AppModule.reports)) {
      if (_boundInstitutionId != null || _reports.isNotEmpty) {
        reset();
      }
      return;
    }

    if (!forceRefresh && _boundInstitutionId == instId && _hasLoaded) return;

    _boundInstitutionId = instId;
    if (!forceRefresh) {
      _reports = const [];
      _hasLoaded = false;
    }
    await load();
  }

  Future<void> load() async {
    _boundInstitutionId ??= WorkspaceProvider().activeInstitutionId;
    final instId = _boundInstitutionId;
    if (instId == null || !SupabaseService.isInitialized) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _reports = await _repository.fetchByInstitution(instId);
      _hasLoaded = true;
    } catch (e) {
      _errorMessage = AttachmentRepository.mapStorageError(e);
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Fetches optional institution logo bytes from private Storage for PDF branding.
  Future<Uint8List?> fetchInstitutionLogoBytes() async {
    final workspace = WorkspaceProvider();
    final attProvider = AttachmentProvider();
    if (!attProvider.hasLoaded || attProvider.items.isEmpty) {
      await attProvider.syncWithWorkspace(workspace);
    }
    final logo = attProvider.latestAssetForKind(AttachmentKind.logo);
    if (logo == null) return null;
    return attProvider.downloadAttachmentBytes(logo);
  }

  /// Ensures a verified snapshot exists in DB, builds PDF bytes (with logo & full ledger),
  /// uploads to private `reports` bucket, and inserts a versioned `institution_reports` row.
  Future<({bool success, String? message, InstitutionReport? report})>
      generateAndArchiveReport({
    required WorkspaceProvider workspace,
    bool finalize = false,
    String? customTitle,
  }) async {
    final inst = workspace.activeInstitution;
    final period = workspace.activePeriod;
    final user = AuthProvider().currentUser;
    final userId = user.id;
    if (inst == null || period == null || userId.isEmpty) {
      return (
        success: false,
        message: 'Select an active institution and reporting period first.',
        report: null,
      );
    }
    if (!workspace.canCreate(AppModule.reports)) {
      return (
        success: false,
        message: 'Your role does not permit generating or archiving reports.',
        report: null,
      );
    }

    _boundInstitutionId = inst.id;
    _isArchiving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final snapshotProvider = CalculationSnapshotProvider();
      CalculationSnapshot snapshot;
      if (period.status == 'closed' && snapshotProvider.savedSnapshot != null) {
        snapshot = snapshotProvider.savedSnapshot!;
      } else {
        final snapRes = await snapshotProvider.recomputeAndSaveSnapshot(workspace);
        if (!snapRes.success || snapRes.snapshot == null) {
          _errorMessage =
              snapRes.message ?? 'Could not compute verified snapshot.';
          _isArchiving = false;
          notifyListeners();
          return (
            success: false,
            message: _errorMessage,
            report: null,
          );
        }
        snapshot = snapRes.snapshot!;
      }

      final logoBytes = await fetchInstitutionLogoBytes();
      final attCount = AttachmentProvider().items.length;

      final pdfBytes = await PdfReportGenerator.generateFromWorkspaceSnapshot(
        institution: inst,
        period: period,
        snapshot: snapshot,
        logoBytes: logoBytes,
        generatedByLabel:
            user.fullName.isNotEmpty ? user.fullName : user.email,
        reportStatusLabel: finalize ? 'FINALIZED' : 'DRAFT AUDIT',
        evidenceAttachmentCount: attCount,
        vehicles: VehicleProvider().items,
        energy: EnergyProvider().items,
        generators: GeneratorProvider().items,
        lpg: LpgProvider().items,
        paper: PaperProvider().items,
        solar: SolarProvider().items,
        trees: TreeProvider().items,
        waste: WasteProvider().items,
      );

      final title = (customTitle != null && customTitle.trim().isNotEmpty)
          ? customTitle.trim()
          : '${inst.name} — ${period.name} Carbon Report';
      final safeInst = inst.name.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
      final safePer = period.name.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_');
      final fileName = 'CarbonTrack_${safeInst}_$safePer.pdf';

      final saved = await _repository.uploadAndArchiveReport(
        institution: inst,
        period: period,
        snapshot: snapshot,
        reportTitle: title,
        fileName: fileName,
        pdfBytes: pdfBytes,
        finalize: finalize,
        generatedBy: userId,
      );

      _reports = [saved, ..._reports];
      _hasLoaded = true;
      _isArchiving = false;
      notifyListeners();
      return (
        success: true,
        message: finalize
            ? 'Finalized report v${saved.versionNumber} archived to cloud.'
            : 'Draft report v${saved.versionNumber} saved to archive.',
        report: saved,
      );
    } catch (e) {
      final msg = AttachmentRepository.mapStorageError(e);
      _errorMessage = msg;
      _isArchiving = false;
      notifyListeners();
      return (success: false, message: msg, report: null);
    }
  }

  Future<({bool success, String? message})> finalizeReport(
    InstitutionReport report,
  ) async {
    final workspace = WorkspaceProvider();
    if (!workspace.canUpdate(AppModule.reports)) {
      return (
        success: false,
        message: 'Your role does not permit finalizing reports.',
      );
    }
    if (report.isFinalized) {
      return (
        success: false,
        message: 'Finalized reports are immutable.',
      );
    }

    _isArchiving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final updated = await _repository.finalizeReport(report);
      _reports = _reports.map((r) => r.id == report.id ? updated : r).toList();
      _isArchiving = false;
      notifyListeners();
      return (
        success: true,
        message: 'Report v${updated.versionNumber} finalized (now immutable).',
      );
    } catch (e) {
      final msg = AttachmentRepository.mapStorageError(e);
      _errorMessage = msg;
      _isArchiving = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<({bool success, String? url, String? message})> getDownloadUrl(
    InstitutionReport report,
  ) async {
    try {
      final url = await _repository.createSignedDownloadUrl(report);
      return (success: true, url: url, message: null);
    } catch (e) {
      return (
        success: false,
        url: null,
        message: AttachmentRepository.mapStorageError(e),
      );
    }
  }

  Future<({bool success, String? message})> deleteDraftReport(
    InstitutionReport report,
  ) async {
    final workspace = WorkspaceProvider();
    if (!workspace.canDelete(AppModule.reports)) {
      return (
        success: false,
        message: 'Your role does not permit deleting reports.',
      );
    }
    if (report.isFinalized) {
      return (
        success: false,
        message: 'Finalized reports cannot be deleted.',
      );
    }

    _isArchiving = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.deleteDraftReport(report);
      _reports = _reports.where((r) => r.id != report.id).toList();
      _isArchiving = false;
      notifyListeners();
      return (
        success: true,
        message: 'Draft report v${report.versionNumber} deleted.',
      );
    } catch (e) {
      final msg = AttachmentRepository.mapStorageError(e);
      _errorMessage = msg;
      _isArchiving = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  void reset() {
    _boundInstitutionId = null;
    _reports = const [];
    _isLoading = false;
    _isArchiving = false;
    _hasLoaded = false;
    _errorMessage = null;
    notifyListeners();
  }
}
