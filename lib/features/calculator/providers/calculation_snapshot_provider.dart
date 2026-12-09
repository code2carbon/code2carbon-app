import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../dashboard/providers/dashboard_provider.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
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
  bool _hasLoaded = false;
  bool _isRecomputing = false;
  String? _errorMessage;
  Timer? _autoSyncTimer;

  CalculationSnapshot? get savedSnapshot => _savedSnapshot;
  bool get includeStudentPaperBaseline => _includeStudentPaperBaseline;
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  bool get isRecomputing => _isRecomputing;
  String? get errorMessage => _errorMessage;

  /// Returns true once all category ledgers readable by the current role
  /// have completed their initial fetch for the active workspace & period.
  bool areCategoriesReady(WorkspaceProvider workspace) {
    if (!workspace.hasActiveWorkspace) return true;
    final checks = <bool>[
      !workspace.canView(AppModule.vehicles) || VehicleProvider().hasLoaded,
      !workspace.canView(AppModule.energy) || EnergyProvider().hasLoaded,
      !workspace.canView(AppModule.generators) || GeneratorProvider().hasLoaded,
      !workspace.canView(AppModule.lpg) || LpgProvider().hasLoaded,
      !workspace.canView(AppModule.paper) || PaperProvider().hasLoaded,
      !workspace.canView(AppModule.solar) || SolarProvider().hasLoaded,
      !workspace.canView(AppModule.trees) || TreeProvider().hasLoaded,
      !workspace.canView(AppModule.waste) || WasteProvider().hasLoaded,
    ];
    return checks.every((ready) => ready);
  }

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

  /// Returns the persisted DB snapshot while staggered category fetches are still
  /// settling so Net values never flicker negative/positive mid-load, then uses
  /// the live computation once all accessible categories are loaded.
  CalculationSnapshot stableLiveOrSavedSnapshot(WorkspaceProvider workspace) {
    if (workspace.hasActiveWorkspace &&
        !areCategoriesReady(workspace) &&
        _savedSnapshot != null) {
      return _savedSnapshot!;
    }
    return computeLiveSnapshot(workspace);
  }

  void setIncludeStudentPaperBaseline(
    bool include, {
    WorkspaceProvider? workspace,
  }) {
    if (_includeStudentPaperBaseline == include) return;
    _includeStudentPaperBaseline = include;
    notifyListeners();
    if (workspace != null) {
      scheduleAutoSync(workspace);
    }
  }

  Future<void> syncWithWorkspace(WorkspaceProvider workspace) async {
    final instId = workspace.activeInstitutionId;
    final periodId = workspace.activePeriodId;

    if (instId == null || periodId == null) {
      if (_boundInstitutionId != null ||
          _boundPeriodId != null ||
          _savedSnapshot != null ||
          _hasLoaded) {
        reset();
      }
      return;
    }

    if (_boundInstitutionId == instId &&
        _boundPeriodId == periodId &&
        (_hasLoaded || _isLoading)) {
      return;
    }

    _autoSyncTimer?.cancel();
    _boundInstitutionId = instId;
    _boundPeriodId = periodId;
    _savedSnapshot = null;
    _hasLoaded = false;
    await loadLatest();
  }

  Future<void> loadLatest() async {
    final targetInst = _boundInstitutionId;
    final targetPeriod = _boundPeriodId;
    if (targetInst == null ||
        targetPeriod == null ||
        !SupabaseService.isInitialized) {
      return;
    }
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repository.fetchLatest(
        institutionId: targetInst,
        reportingPeriodId: targetPeriod,
      );
      if (_boundInstitutionId != targetInst ||
          _boundPeriodId != targetPeriod) {
        return;
      }
      _savedSnapshot = fetched;
      _hasLoaded = true;
      if (fetched != null) {
        _includeStudentPaperBaseline = fetched.includeStudentPaperBaseline;
        DashboardProvider().updateCachedSnapshot(fetched);
      }
    } catch (e) {
      if (_boundInstitutionId == targetInst &&
          _boundPeriodId == targetPeriod) {
        _errorMessage = ActivityRepositoryBase.mapErrorMessage(e);
        _hasLoaded = true;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Schedules a debounced server-side `recompute_calculation_snapshot` sync after
  /// activity mutations so persisted snapshots and Dashboard stay in sync automatically.
  void scheduleAutoSync(WorkspaceProvider workspace) {
    final instId = workspace.activeInstitutionId;
    final period = workspace.activePeriod;
    if (!SupabaseService.isInitialized ||
        instId == null ||
        period == null ||
        period.status == 'closed' ||
        workspace.activeRole == 'viewer') {
      return;
    }

    _autoSyncTimer?.cancel();
    _autoSyncTimer = Timer(const Duration(milliseconds: 350), () {
      recomputeAndSaveSnapshot(workspace);
    });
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
      if (_boundInstitutionId == instId && _boundPeriodId == periodId) {
        _savedSnapshot = saved;
        _hasLoaded = true;
      }
      DashboardProvider().updateCachedSnapshot(saved);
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
    _autoSyncTimer?.cancel();
    _autoSyncTimer = null;
    _boundInstitutionId = null;
    _boundPeriodId = null;
    _savedSnapshot = null;
    _includeStudentPaperBaseline = true;
    _isLoading = false;
    _hasLoaded = false;
    _isRecomputing = false;
    _errorMessage = null;
    notifyListeners();
  }
}
