import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../calculator/models/calculation_snapshot_model.dart';
import '../../calculator/providers/calculation_snapshot_provider.dart';
import '../../institutions/models/institution_model.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../models/dashboard_data_model.dart';
import '../repositories/dashboard_repository.dart';
import '../services/dashboard_mapper.dart';

/// Workspace-scoped provider supplying real DB/inventory analytics to `DashboardScreen`.
class DashboardProvider extends ChangeNotifier {
  static final DashboardProvider _instance = DashboardProvider._internal();
  factory DashboardProvider() => _instance;

  DashboardProvider._internal({DashboardRepository? repository})
      : _repository = repository ?? DashboardRepository();

  final DashboardRepository _repository;

  String? _boundInstitutionId;
  Map<String, CalculationSnapshot> _snapshotsByPeriod = const {};
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;
  Map<String, CalculationSnapshot> get snapshotsByPeriod => _snapshotsByPeriod;

  /// Updates the cached period snapshot immediately when CalculationSnapshotProvider
  /// loads or recomputes a snapshot, preventing stale cross-tab drift.
  void updateCachedSnapshot(CalculationSnapshot snapshot) {
    if (_boundInstitutionId != snapshot.institutionId) return;
    _snapshotsByPeriod = {
      ..._snapshotsByPeriod,
      snapshot.reportingPeriodId: snapshot,
    };
    notifyListeners();
  }

  Future<void> syncWithWorkspace(WorkspaceProvider workspace) async {
    final instId = workspace.activeInstitutionId;
    if (instId == null) {
      if (_boundInstitutionId != null ||
          _snapshotsByPeriod.isNotEmpty ||
          _hasLoaded) {
        reset();
      }
      return;
    }

    if (_boundInstitutionId == instId && (_hasLoaded || _isLoading)) {
      return;
    }

    _boundInstitutionId = instId;
    _snapshotsByPeriod = const {};
    _hasLoaded = false;
    await loadSnapshots();
  }

  Future<void> loadSnapshots() async {
    final targetInst = _boundInstitutionId;
    if (targetInst == null || !SupabaseService.isInitialized) return;
    if (_isLoading) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _repository.fetchSnapshotsByInstitution(targetInst);
      if (_boundInstitutionId != targetInst) return;
      _snapshotsByPeriod = fetched;
      _hasLoaded = true;
    } catch (e) {
      if (_boundInstitutionId == targetInst) {
        _errorMessage = e.toString();
        _hasLoaded = true;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh(WorkspaceProvider workspace) async {
    _boundInstitutionId = workspace.activeInstitutionId;
    await Future.wait([
      loadSnapshots(),
      CalculationSnapshotProvider().loadLatest(),
    ]);
  }

  /// Builds real dashboard metrics for the active workspace (or preview when logged out).
  DashboardDataModel buildDashboardData({
    required WorkspaceProvider workspace,
    required CalculationSnapshotProvider snapshotProvider,
  }) {
    if (!workspace.hasActiveWorkspace) {
      return DashboardDataModel.defaultData;
    }

    final activePeriod = workspace.activePeriod;
    final periodId = activePeriod?.id;

    final savedActive = snapshotProvider.savedSnapshot ??
        (periodId != null ? _snapshotsByPeriod[periodId] : null);
    final categoriesReady = snapshotProvider.areCategoriesReady(workspace);
    final live = snapshotProvider.computeLiveSnapshot(workspace);

    // Wait for all accessible category providers to finish before switching away from
    // the persisted DB snapshot so staggered network arrivals never swing Net up/down.
    final useSavedFallback = (!categoriesReady ||
            (live.grossEmissionsKg == 0 && live.totalOffsetsKg == 0)) &&
        savedActive != null;
    final effectiveSnapshot = useSavedFallback ? savedActive : live;

    final isPersistedAndSynced = savedActive != null &&
        (useSavedFallback ||
            (savedActive.netEmissionsKg - live.netEmissionsKg).abs() < 0.01);

    // Find immediately preceding reporting period for YoY / comparison metrics.
    final prev = _findPreviousPeriod(workspace.periods, activePeriod);
    final prevSnapshot = prev != null ? _snapshotsByPeriod[prev.id] : null;

    return DashboardMapper.fromSnapshot(
      snapshot: effectiveSnapshot,
      institution: workspace.activeInstitution,
      activePeriod: activePeriod,
      previousSnapshot: prevSnapshot,
      previousPeriodLabel: prev?.name,
      isPersistedSnapshot: isPersistedAndSynced,
    );
  }

  ReportingPeriod? _findPreviousPeriod(
    List<ReportingPeriod> periods,
    ReportingPeriod? activePeriod,
  ) {
    if (activePeriod == null || periods.length < 2) return null;
    final earlier = periods
        .where(
          (p) =>
              p.id != activePeriod.id &&
              p.endDate.isBefore(activePeriod.startDate),
        )
        .toList()
      ..sort((a, b) => b.endDate.compareTo(a.endDate));
    return earlier.isEmpty ? null : earlier.first;
  }

  void reset() {
    _boundInstitutionId = null;
    _snapshotsByPeriod = const {};
    _isLoading = false;
    _hasLoaded = false;
    _errorMessage = null;
    notifyListeners();
  }
}
