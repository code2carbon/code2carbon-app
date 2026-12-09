import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/energy_activity_model.dart';
import '../repositories/activity_repository_base.dart';
import '../repositories/energy_repository.dart';
import 'calculation_snapshot_provider.dart';

/// Workspace-scoped provider for `energy_activities` CRUD with permission checks.
class EnergyProvider extends ChangeNotifier {
  static final EnergyProvider _instance = EnergyProvider._internal();
  factory EnergyProvider() => _instance;

  EnergyProvider._internal({EnergyRepository? repository})
      : _repository = repository ?? EnergyRepository();

  final EnergyRepository _repository;

  String? _boundInstitutionId;
  String? _boundPeriodId;
  List<EnergyActivity> _items = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<EnergyActivity> get items => _items;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  double get totalMonthlyTons =>
      _items.fold(0.0, (sum, item) => sum + item.monthlyTons);

  double get totalMonthlyKwh =>
      _items.fold(0.0, (sum, item) => sum + item.monthlyConsumptionKwh);

  Future<void> syncWithWorkspace(WorkspaceProvider workspace) async {
    final instId = workspace.activeInstitutionId;
    final periodId = workspace.activePeriodId;

    if (instId == null ||
        periodId == null ||
        !workspace.canView(AppModule.energy)) {
      if (_boundInstitutionId != null ||
          _boundPeriodId != null ||
          _items.isNotEmpty ||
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

    _boundInstitutionId = instId;
    _boundPeriodId = periodId;
    _items = const [];
    _hasLoaded = false;
    await load();
  }

  Future<void> load() async {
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
      final fetched = await _repository.fetchByPeriod(
        institutionId: targetInst,
        reportingPeriodId: targetPeriod,
      );
      if (_boundInstitutionId != targetInst ||
          _boundPeriodId != targetPeriod) {
        return;
      }
      _items = fetched;
      _hasLoaded = true;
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

  Future<({bool success, String? message})> createEnergy(
    EnergyActivityInput input,
  ) async {
    final sourceErr = EnergyActivityInput.validateSource(input.energySource);
    if (sourceErr != null) {
      return (success: false, message: sourceErr);
    }

    final workspace = WorkspaceProvider();
    final userId = AuthProvider().currentUser.id;
    final instId = workspace.activeInstitutionId;
    final periodId = workspace.activePeriodId;

    if (instId == null || periodId == null || userId.isEmpty) {
      return (
        success: false,
        message: 'Select an active institution and reporting period first.',
      );
    }
    if (!workspace.canCreate(AppModule.energy)) {
      return (
        success: false,
        message: 'Your role does not permit creating energy records.',
      );
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.create(
        institutionId: instId,
        reportingPeriodId: periodId,
        userId: userId,
        input: input,
      );
      _items = [created, ..._items];
      _isSaving = false;
      notifyListeners();
      CalculationSnapshotProvider().scheduleAutoSync(workspace);
      return (success: true, message: 'Energy meter record saved to database.');
    } catch (e) {
      final msg = ActivityRepositoryBase.mapErrorMessage(e);
      _errorMessage = msg;
      _isSaving = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<({bool success, String? message})> updateEnergy({
    required String id,
    required EnergyActivityInput input,
  }) async {
    final sourceErr = EnergyActivityInput.validateSource(input.energySource);
    if (sourceErr != null) {
      return (success: false, message: sourceErr);
    }

    final workspace = WorkspaceProvider();
    final instId = workspace.activeInstitutionId;
    if (instId == null) {
      return (success: false, message: 'No active institution workspace.');
    }
    if (!workspace.canUpdate(AppModule.energy)) {
      return (
        success: false,
        message: 'Your role does not permit updating energy records.',
      );
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.update(
        id: id,
        institutionId: instId,
        input: input,
      );
      _items = _items.map((item) => item.id == id ? updated : item).toList();
      _isSaving = false;
      notifyListeners();
      CalculationSnapshotProvider().scheduleAutoSync(workspace);
      return (success: true, message: 'Energy meter record updated.');
    } catch (e) {
      final msg = ActivityRepositoryBase.mapErrorMessage(e);
      _errorMessage = msg;
      _isSaving = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<({bool success, String? message})> deleteEnergy(String id) async {
    final workspace = WorkspaceProvider();
    final instId = workspace.activeInstitutionId;
    if (instId == null) {
      return (success: false, message: 'No active institution workspace.');
    }
    if (!workspace.canDelete(AppModule.energy)) {
      return (
        success: false,
        message: 'Your role does not permit deleting energy records.',
      );
    }

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.delete(id: id, institutionId: instId);
      _items = _items.where((item) => item.id != id).toList();
      _isSaving = false;
      notifyListeners();
      CalculationSnapshotProvider().scheduleAutoSync(workspace);
      return (success: true, message: 'Energy meter record deleted.');
    } catch (e) {
      final msg = ActivityRepositoryBase.mapErrorMessage(e);
      _errorMessage = msg;
      _isSaving = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  void reset() {
    _boundInstitutionId = null;
    _boundPeriodId = null;
    _items = const [];
    _isLoading = false;
    _isSaving = false;
    _hasLoaded = false;
    _errorMessage = null;
    notifyListeners();
  }
}

