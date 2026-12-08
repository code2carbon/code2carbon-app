import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../models/calculation_snapshot_model.dart';
import '../providers/energy_provider.dart';
import '../providers/generator_provider.dart';
import '../providers/lpg_provider.dart';
import '../providers/paper_provider.dart';
import '../providers/solar_provider.dart';
import '../providers/tree_provider.dart';
import '../providers/vehicle_provider.dart';
import '../providers/waste_provider.dart';
import '../repositories/activity_repository_base.dart';
import '../repositories/calculation_snapshot_repository.dart';
import '../services/emission_calculation_service.dart';

/// Combines live workspace activity providers with persisted DB `calculation_snapshots`.
class CalculationSnapshotProvider extends ChangeNotifier {
  static final CalculationSnapshotProvider _instance =
      CalculationSnapshotProvider._internal();
  factory CalculationSnapshotProvider() => _instance;

  CalculationSnapshotProvider._internal({
    CalculationSnapshotRepository? repository,
  }) : _repository = repository ?? CalculationSnapshotRepository();

  final CalculationSnapshotRepository _repository;

  String? _boundInstitutionId;
  String? _boundPeriodId;
  CalculationSnapshot? _savedSnapshot;
  bool _includeStudentPaperBaseline = true;
  bool _isLoading = false;
  bool _isRecomputing = false;
  String? _errorMessage;

  CalculationSnapshot? get savedSnapshot => _savedSnapshot;
  bool get includeStudentPaperBaseline => _includeStudentPaperBaseline;
  bool get isLoading => _isLoading;
  bool get isRecomputing => _isRecomputing;
  String? get errorMessage => _errorMessage;

  /// Computes a live inventory snapshot across all 8 loaded category providers
  /// using the verified Phase 7 calculation methodology.
  CalculationSnapshot computeLiveSnapshot(WorkspaceProvider workspace) {
    final inst = workspace.activeInstitution;
    final instId = workspace.activeInstitutionId ?? '';
    final periodId = workspace.activePeriodId ?? '';

    return EmissionCalculationService.calculate(
      institutionId: instId,
      reportingPeriodId: periodId,
      institution: inst,
      vehicles: VehicleProvider().items,
      energy: EnergyProvider().items,
      generators: GeneratorProvider().items,
      lpg: LpgProvider().items,
      paper: PaperProvider().items,
      solar: SolarProvider().items,
      trees: TreeProvider().items,
      waste: WasteProvider().items,
      includeStudentPaperBaseline: _includeStudentPaperBaseline,
    );
  }

  void setIncludeStudentPaperBaseline(bool include) {
    if (_includeStudentPaperBaseline == include) return;
    _includeStudentPaperBaseline = include;
    notifyListeners();
  }

  Future<void> syncWithWorkspace(WorkspaceProvider workspace) async {
    final instId = workspace.activeInstitutionId;
    final periodId = workspace.activePeriodId;

    if (instId == null || periodId == null) {
      if (_boundInstitutionId != null ||
          _boundPeriodId != null ||
          _savedSnapshot != null) {
        reset();
      }
      return;
    }

    if (_boundInstitutionId == instId &&
        _boundPeriodId == periodId &&
        _savedSnapshot != null) {
      return;
    }

    _boundInstitutionId = instId;
    _boundPeriodId = periodId;
    _savedSnapshot = null;
    await loadLatest();
  }

  Future<void> loadLatest() async {
    final instId = _boundInstitutionId;
    final periodId = _boundPeriodId;
    if (instId == null || periodId == null || !SupabaseService.isInitialized) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repository.fetchLatest(
        institutionId: instId,
        reportingPeriodId: periodId,
      );
      _savedSnapshot = fetched;
      if (fetched != null) {
        _includeStudentPaperBaseline = fetched.includeStudentPaperBaseline;
      }
    } catch (e) {
      _errorMessage = ActivityRepositoryBase.mapErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<({bool success, String? message, CalculationSnapshot? snapshot})>
      recomputeAndSaveSnapshot(WorkspaceProvider workspace) async {
    final instId = workspace.activeInstitutionId;
    final periodId = workspace.activePeriodId;
    if (instId == null || periodId == null) {
      return (
        success: false,
        message: 'Select an active institution and reporting period first.',
        snapshot: null,
      );
    }
    if (workspace.activeRole == 'viewer') {
      return (
        success: false,
        message: 'Viewers have read-only access and cannot save snapshots.',
        snapshot: null,
      );
    }

    _isRecomputing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = await _repository.recompute(
        institutionId: instId,
        reportingPeriodId: periodId,
        includeStudentPaperBaseline: _includeStudentPaperBaseline,
      );
      _savedSnapshot = saved;
      _isRecomputing = false;
      notifyListeners();
      return (
        success: true,
        message:
            'Verified calculation snapshot saved (${saved.factorVersion} / ${saved.calculationVersion}).',
        snapshot: saved,
      );
    } catch (e) {
      final msg = ActivityRepositoryBase.mapErrorMessage(e);
      _errorMessage = msg;
      _isRecomputing = false;
      notifyListeners();
      return (success: false, message: msg, snapshot: null);
    }
  }

  void reset() {
    _boundInstitutionId = null;
    _boundPeriodId = null;
    _savedSnapshot = null;
    _includeStudentPaperBaseline = true;
    _isLoading = false;
    _isRecomputing = false;
    _errorMessage = null;
    notifyListeners();
  }
}

