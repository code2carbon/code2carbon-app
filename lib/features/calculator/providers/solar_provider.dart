import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/solar_activity_model.dart';
import '../repositories/activity_repository_base.dart';
import '../repositories/solar_repository.dart';

/// Workspace-scoped provider for `solar_activities` CRUD with permission checks.
class SolarProvider extends ChangeNotifier {
  static final SolarProvider _instance = SolarProvider._internal();
  factory SolarProvider() => _instance;

  SolarProvider._internal({SolarRepository? repository})
      : _repository = repository ?? SolarRepository();

  final SolarRepository _repository;

  String? _boundInstitutionId;
  String? _boundPeriodId;
  List<SolarActivity> _items = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<SolarActivity> get items => _items;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  double get totalMonthlyOffsetTons =>
      _items.fold(0.0, (sum, item) => sum + item.monthlyOffsetTons);

  Future<void> syncWithWorkspace(WorkspaceProvider workspace) async {
    final instId = workspace.activeInstitutionId;
    final periodId = workspace.activePeriodId;

    if (instId == null ||
        periodId == null ||
        !workspace.canView(AppModule.solar)) {
      if (_boundInstitutionId != null ||
          _boundPeriodId != null ||
          _items.isNotEmpty) {
        reset();
      }
      return;
    }

    if (_boundInstitutionId == instId &&
        _boundPeriodId == periodId &&
        _hasLoaded) {
      return;
    }

    _boundInstitutionId = instId;
    _boundPeriodId = periodId;
    _items = const [];
    _hasLoaded = false;
    await load();
  }

  Future<void> load() async {
    final instId = _boundInstitutionId;
    final periodId = _boundPeriodId;
    if (instId == null || periodId == null || !SupabaseService.isInitialized) {
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _items = await _repository.fetchByPeriod(
        institutionId: instId,
        reportingPeriodId: periodId,
      );
      _hasLoaded = true;
    } catch (e) {
      _errorMessage = ActivityRepositoryBase.mapErrorMessage(e);
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<({bool success, String? message})> createSolar(
    SolarActivityInput input,
  ) async {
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
    if (!workspace.canCreate(AppModule.solar)) {
      return (
        success: false,
        message: 'Your role does not permit creating solar PV records.',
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
      return (success: true, message: 'Solar PV record saved to database.');
    } catch (e) {
      final msg = ActivityRepositoryBase.mapErrorMessage(e);
      _errorMessage = msg;
      _isSaving = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<({bool success, String? message})> updateSolar({
    required String id,
    required SolarActivityInput input,
  }) async {
    final workspace = WorkspaceProvider();
    final instId = workspace.activeInstitutionId;
    if (instId == null) {
      return (success: false, message: 'No active institution workspace.');
    }
    if (!workspace.canUpdate(AppModule.solar)) {
      return (
        success: false,
        message: 'Your role does not permit updating solar PV records.',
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
      return (success: true, message: 'Solar PV record updated.');
    } catch (e) {
      final msg = ActivityRepositoryBase.mapErrorMessage(e);
      _errorMessage = msg;
      _isSaving = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<({bool success, String? message})> deleteSolar(String id) async {
    final workspace = WorkspaceProvider();
    final instId = workspace.activeInstitutionId;
    if (instId == null) {
      return (success: false, message: 'No active institution workspace.');
    }
    if (!workspace.canDelete(AppModule.solar)) {
      return (
        success: false,
        message: 'Your role does not permit deleting solar PV records.',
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
      return (success: true, message: 'Solar PV record deleted.');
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

