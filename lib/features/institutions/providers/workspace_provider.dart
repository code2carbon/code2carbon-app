import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../members/models/member_models.dart';
import '../../members/repositories/member_repository.dart';
import '../../members/services/member_service.dart';
import '../models/institution_model.dart';
import '../repositories/institution_repository.dart';
import '../services/institution_service.dart';

/// Active institution and reporting period workspace state (`ChangeNotifier`).
/// Preserves selected workspace IDs across navigation and restarts, enforces
/// strict institution isolation on switch, and detects inactive memberships.
class WorkspaceProvider extends ChangeNotifier {
  static final WorkspaceProvider _instance = WorkspaceProvider._internal();
  factory WorkspaceProvider() => _instance;

  WorkspaceProvider._internal({
    InstitutionService? service,
    MemberRepository? memberRepository,
  })  : _service = service ?? InstitutionService(),
        _memberRepository = memberRepository ?? MemberRepository();

  final InstitutionService _service;
  final MemberRepository _memberRepository;

  String? _boundUserId;
  List<InstitutionMembership> _memberships = const [];
  InstitutionMembership? _activeMembership;
  List<ReportingPeriod> _periods = const [];
  ReportingPeriod? _activePeriod;
  Map<String, ModulePermission> _modulePermissions = const {};

  bool _isLoading = false;
  bool _isCreating = false;
  bool _hasLoadedOnce = false;
  String? _errorMessage;
  String? _deactivationMessage;

  List<InstitutionMembership> get memberships => _memberships;
  InstitutionMembership? get activeMembership => _activeMembership;
  Institution? get activeInstitution => _activeMembership?.institution;
  List<ReportingPeriod> get periods => _periods;
  ReportingPeriod? get activePeriod => _activePeriod;

  String? get activeInstitutionId => _activeMembership?.institutionId;
  String? get activePeriodId => _activePeriod?.id;
  String? get activeRole => _activeMembership?.role;
  Map<String, ModulePermission> get modulePermissions => _modulePermissions;

  bool get canManageMembers =>
      activeRole == 'owner' ||
      activeRole == 'admin' ||
      canCreate(AppModule.members) ||
      canUpdate(AppModule.members);

  bool get canInviteAdmin => activeRole == 'owner';

  bool canView(String module) {
    if (!hasActiveWorkspace) return true;
    final perm = _modulePermissions[module];
    if (perm != null) return perm.canView;
    return MemberService.defaultPermissionForRole(
      activeRole ?? 'viewer',
      module,
    ).canView;
  }

  bool canCreate(String module) {
    if (!hasActiveWorkspace) return true;
    if (activeRole == 'viewer') return false;
    final perm = _modulePermissions[module];
    if (perm != null) return perm.canCreate;
    return MemberService.defaultPermissionForRole(
      activeRole ?? 'viewer',
      module,
    ).canCreate;
  }

  bool canUpdate(String module) {
    if (!hasActiveWorkspace) return true;
    if (activeRole == 'viewer') return false;
    final perm = _modulePermissions[module];
    if (perm != null) return perm.canUpdate;
    return MemberService.defaultPermissionForRole(
      activeRole ?? 'viewer',
      module,
    ).canUpdate;
  }

  bool canDelete(String module) {
    if (!hasActiveWorkspace) return true;
    if (activeRole == 'viewer') return false;
    final perm = _modulePermissions[module];
    if (perm != null) return perm.canDelete;
    return MemberService.defaultPermissionForRole(
      activeRole ?? 'viewer',
      module,
    ).canDelete;
  }

  bool get isLoading => _isLoading;
  bool get isCreating => _isCreating;
  bool get hasLoadedOnce => _hasLoadedOnce;
  bool get hasActiveWorkspace => _activeMembership != null;
  bool get needsOnboarding =>
      _boundUserId != null && _hasLoadedOnce && !_isLoading && _memberships.isEmpty;
  String? get errorMessage => _errorMessage;
  String? get deactivationMessage => _deactivationMessage;

  /// Synchronizes workspace state with the current authenticated user.
  Future<void> syncWithAuth(AuthProvider auth) async {
    if (!auth.isLoggedIn || auth.currentUser.id.isEmpty) {
      reset();
      return;
    }

    final userId = auth.currentUser.id;
    if (_boundUserId == userId && (_hasLoadedOnce || _isLoading)) {
      return;
    }

    _boundUserId = userId;
    await refreshWorkspace();
  }

  /// Loads active memberships for the current user and refreshes active workspace data.
  Future<void> refreshWorkspace() async {
    final userId = _boundUserId;
    if (userId == null || !SupabaseService.isInitialized) return;

    final previousInstitutionId = _activeMembership?.institutionId;
    final previousInstitutionName = _activeMembership?.institution?.name;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final fetched = await _service.loadActiveMemberships(userId);
      _memberships = fetched;
      _hasLoadedOnce = true;

      if (fetched.isEmpty) {
        _activeMembership = null;
        _periods = const [];
        _activePeriod = null;
        _modulePermissions = const {};
        if (previousInstitutionId != null) {
          _deactivationMessage =
              'Your access to ${previousInstitutionName ?? 'the previous institution'} is no longer active.';
        }
        _isLoading = false;
        notifyListeners();
        return;
      }

      // Check if previously active institution became inactive/removed
      if (previousInstitutionId != null &&
          !fetched.any((m) => m.institutionId == previousInstitutionId)) {
        _deactivationMessage =
            'Your membership for ${previousInstitutionName ?? 'that institution'} became inactive.';
        _activeMembership = null;
        _periods = const [];
        _activePeriod = null;
        _modulePermissions = const {};
      }

      // Restore saved preference or pick first active membership
      final savedInstId = await _readPreferredInstitutionId(userId);
      final targetId = (_activeMembership != null &&
              fetched.any((m) => m.institutionId == _activeMembership!.institutionId))
          ? _activeMembership!.institutionId
          : savedInstId;

      final selected = fetched.firstWhere(
        (m) => m.institutionId == targetId,
        orElse: () => fetched.first,
      );

      await _activateMembership(selected, userId);
    } catch (e) {
      _errorMessage = InstitutionService.mapErrorMessage(e);
      _hasLoadedOnce = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Switches the active institution workspace and loads only that institution's periods.
  Future<void> switchInstitution(String institutionId) async {
    final userId = _boundUserId;
    if (userId == null) return;

    final match = _memberships.where((m) => m.institutionId == institutionId).toList();
    if (match.isEmpty) {
      _errorMessage = 'Selected institution membership is not active.';
      notifyListeners();
      return;
    }

    // Clear previous institution state immediately to guarantee no cross-tenant bleed
    _activeMembership = null;
    _periods = const [];
    _activePeriod = null;
    _modulePermissions = const {};
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _activateMembership(match.first, userId);
    } catch (e) {
      _errorMessage = InstitutionService.mapErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> switchReportingPeriod(String periodId) async {
    final match = _periods.where((p) => p.id == periodId).toList();
    if (match.isEmpty) return;
    _activePeriod = match.first;
    final instId = _activeMembership?.institutionId;
    if (instId != null) {
      await _savePreferredPeriodId(instId, periodId);
    }
    notifyListeners();
  }

  /// Updates the active institution metadata in `public.institutions` (Owners/Admins only).
  Future<({bool success, String? message})> updateActiveInstitution(
    Institution updated,
  ) async {
    final membership = _activeMembership;
    if (membership == null) {
      return (success: false, message: 'No active institution workspace.');
    }
    if (!membership.isAdminOrOwner) {
      return (
        success: false,
        message: 'Only Institution Owners and Admins can edit institution details.',
      );
    }

    final nameErr =
        InstitutionService.validateRequiredName(updated.name, label: 'Institution name');
    if (nameErr != null) {
      return (success: false, message: nameErr);
    }
    final emailErr =
        InstitutionService.validateOptionalEmail(updated.contactEmail);
    if (emailErr != null) {
      return (success: false, message: emailErr);
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final saved = await InstitutionRepository().updateInstitution(updated);
      final updatedMembership = InstitutionMembership(
        id: membership.id,
        institutionId: membership.institutionId,
        userId: membership.userId,
        role: membership.role,
        status: membership.status,
        joinedAt: membership.joinedAt,
        institution: saved,
      );
      _activeMembership = updatedMembership;
      _memberships = _memberships
          .map((m) => m.id == updatedMembership.id ? updatedMembership : m)
          .toList();
      _isLoading = false;
      notifyListeners();
      return (success: true, message: 'Institution profile updated.');
    } catch (e) {
      final msg = InstitutionService.mapErrorMessage(e);
      _errorMessage = msg;
      _isLoading = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<({bool success, String? message})> createReportingPeriod({
    required String name,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final userId = _boundUserId;
    final membership = _activeMembership;
    if (userId == null || membership == null) {
      return (success: false, message: 'No active institution workspace.');
    }
    if (!membership.isAdminOrOwner) {
      return (
        success: false,
        message: 'Only Owners and Admins can create reporting periods.',
      );
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _service.createReportingPeriod(
        institutionId: membership.institutionId,
        userId: userId,
        name: name,
        startDate: startDate,
        endDate: endDate,
      );
      _periods = [created, ..._periods];
      _activePeriod = created;
      await _savePreferredPeriodId(membership.institutionId, created.id);
      _isLoading = false;
      notifyListeners();
      return (
        success: true,
        message: 'Reporting period "${created.name}" created and activated.',
      );
    } catch (e) {
      final msg = InstitutionService.mapErrorMessage(e);
      _errorMessage = msg;
      _isLoading = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  /// Creates a new institution (user becomes owner via DB trigger), creates its initial
  /// reporting period, and activates it as the current workspace.
  Future<({bool success, String? message})> createInstitution(
    CreateInstitutionInput input,
  ) async {
    final userId = _boundUserId;
    if (userId == null) {
      return (success: false, message: 'You must sign in before creating an institution.');
    }

    _isCreating = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _service.createInstitution(
        input: input,
        userId: userId,
      );

      await _savePreferredInstitutionId(userId, created.institution.id);
      await _savePreferredPeriodId(created.institution.id, created.period.id);

      final fetched = await _service.loadActiveMemberships(userId);
      _memberships = fetched;
      _hasLoadedOnce = true;

      final active = fetched.firstWhere(
        (m) => m.institutionId == created.institution.id,
        orElse: () => InstitutionMembership(
          id: '',
          institutionId: created.institution.id,
          userId: userId,
          role: 'owner',
          status: 'active',
          institution: created.institution,
        ),
      );

      await _activateMembership(active, userId);
      _isCreating = false;
      notifyListeners();
      return (
        success: true,
        message: 'Created ${created.institution.name} and set as active workspace.',
      );
    } catch (e) {
      final msg = InstitutionService.mapErrorMessage(e);
      _errorMessage = msg;
      _isCreating = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<({bool success, String? message})> acceptInvitationAndActivate(
    String token,
  ) async {
    final userId = _boundUserId;
    if (userId == null) {
      return (
        success: false,
        message: 'You must sign in before accepting an invitation.',
      );
    }

    final tokenErr = MemberService.validateInviteToken(token);
    if (tokenErr != null) {
      return (success: false, message: tokenErr);
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final accepted = await _memberRepository.acceptInvitation(token);
      await _savePreferredInstitutionId(userId, accepted.institutionId);
      await refreshWorkspace();
      return (
        success: true,
        message:
            'Joined ${accepted.institutionName} as ${accepted.role.toUpperCase()}.',
      );
    } catch (e) {
      final msg = MemberService.mapErrorMessage(e);
      _errorMessage = msg;
      _isLoading = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<List<PendingInviteNotice>> loadPendingInvitationsForUser() async {
    if (_boundUserId == null || !SupabaseService.isInitialized) {
      return const [];
    }
    try {
      return await _memberRepository.fetchMyPendingInvitations();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _activateMembership(
    InstitutionMembership membership,
    String userId,
  ) async {
    _activeMembership = membership;
    await _savePreferredInstitutionId(userId, membership.institutionId);

    try {
      _modulePermissions = await _memberRepository.fetchMyModulePermissions(
        membership.institutionId,
      );
    } catch (_) {
      _modulePermissions = const {};
    }

    final periods = await _service.loadReportingPeriods(membership.institutionId);
    _periods = periods;

    if (periods.isEmpty) {
      _activePeriod = null;
      return;
    }

    final savedPeriodId = await _readPreferredPeriodId(membership.institutionId);
    final selectedPeriod = periods.firstWhere(
      (p) => p.id == savedPeriodId,
      orElse: () => periods.firstWhere(
        (p) => p.status == 'active',
        orElse: () => periods.first,
      ),
    );
    _activePeriod = selectedPeriod;
    await _savePreferredPeriodId(membership.institutionId, selectedPeriod.id);
  }

  void clearDeactivationMessage() {
    if (_deactivationMessage != null) {
      _deactivationMessage = null;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void reset() {
    _boundUserId = null;
    _memberships = const [];
    _activeMembership = null;
    _periods = const [];
    _activePeriod = null;
    _modulePermissions = const {};
    _isLoading = false;
    _isCreating = false;
    _hasLoadedOnce = false;
    _errorMessage = null;
    _deactivationMessage = null;
    notifyListeners();
  }

  Future<String?> _readPreferredInstitutionId(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('active_institution_id_$userId');
    } catch (_) {
      return null;
    }
  }

  Future<void> _savePreferredInstitutionId(String userId, String instId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('active_institution_id_$userId', instId);
    } catch (_) {}
  }

  Future<String?> _readPreferredPeriodId(String institutionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('active_period_id_$institutionId');
    } catch (_) {
      return null;
    }
  }

  Future<void> _savePreferredPeriodId(
    String institutionId,
    String periodId,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('active_period_id_$institutionId', periodId);
    } catch (_) {}
  }
}

