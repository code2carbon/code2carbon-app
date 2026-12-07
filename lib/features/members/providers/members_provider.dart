import 'package:flutter/foundation.dart';
import '../models/member_models.dart';
import '../repositories/member_repository.dart';
import '../services/member_service.dart';

/// State provider for managing institution members, invitations, and permissions.
class MembersProvider extends ChangeNotifier {
  final MemberRepository _repository;

  MembersProvider({MemberRepository? repository})
      : _repository = repository ?? MemberRepository();

  String? _institutionId;
  List<InstitutionMemberDetail> _members = const [];
  List<StaffInvitation> _invitations = const [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  List<InstitutionMemberDetail> get members => _members;
  List<StaffInvitation> get invitations => _invitations;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  Future<void> loadTeam({
    required String institutionId,
    required bool canManageInvites,
  }) async {
    if (_institutionId != institutionId) {
      _members = const [];
      _invitations = const [];
      _institutionId = institutionId;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _members = await _repository.fetchMembers(institutionId);
      if (canManageInvites) {
        _invitations = await _repository.fetchInvitations(institutionId);
      } else {
        _invitations = const [];
      }
    } catch (e) {
      _errorMessage = MemberService.mapErrorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<({bool success, String? inviteToken, String? message})> inviteStaff({
    required String institutionId,
    required String email,
    required String role,
    int expiresInDays = 7,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.createStaffInvitation(
        institutionId: institutionId,
        email: email,
        role: role,
        expiresInDays: expiresInDays,
      );
      _invitations = [created.invitation, ..._invitations];
      _isSubmitting = false;
      notifyListeners();
      return (
        success: true,
        inviteToken: created.inviteToken,
        message: 'Invitation created for ${created.invitation.email}.',
      );
    } catch (e) {
      final msg = MemberService.mapErrorMessage(e);
      _errorMessage = msg;
      _isSubmitting = false;
      notifyListeners();
      return (success: false, inviteToken: null, message: msg);
    }
  }

  Future<({bool success, String? message})> revokeInvitation({
    required String institutionId,
    required String invitationId,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      await _repository.revokeInvitation(invitationId);
      _invitations = await _repository.fetchInvitations(institutionId);
      _isSubmitting = false;
      notifyListeners();
      return (success: true, message: 'Invitation revoked.');
    } catch (e) {
      final msg = MemberService.mapErrorMessage(e);
      _isSubmitting = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<({bool success, String? message})> updateMember({
    required String institutionId,
    required String membershipId,
    String? role,
    String? status,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      await _repository.updateMember(
        membershipId: membershipId,
        role: role,
        status: status,
      );
      _members = await _repository.fetchMembers(institutionId);
      _isSubmitting = false;
      notifyListeners();
      return (success: true, message: 'Member updated.');
    } catch (e) {
      final msg = MemberService.mapErrorMessage(e);
      _isSubmitting = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<List<ModulePermission>> loadMemberMatrix({
    required String membershipId,
    required String role,
  }) async {
    final overrides =
        await _repository.fetchMemberPermissionOverrides(membershipId);
    return MemberService.buildEffectiveMatrix(
      role: role,
      overrides: overrides,
    );
  }

  Future<({bool success, String? message})> saveMemberPermissions({
    required String membershipId,
    required List<ModulePermission> matrix,
    required bool actorIsOwner,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      final toSave = actorIsOwner
          ? matrix
          : matrix.where((p) => p.module != AppModule.members).toList();
      await _repository.upsertMemberPermissionOverrides(
        membershipId: membershipId,
        permissions: toSave,
      );
      _isSubmitting = false;
      notifyListeners();
      return (success: true, message: 'Module permissions saved.');
    } catch (e) {
      final msg = MemberService.mapErrorMessage(e);
      _isSubmitting = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  Future<({bool success, String? message})> resetMemberPermissions({
    required String membershipId,
  }) async {
    _isSubmitting = true;
    notifyListeners();
    try {
      await _repository.clearMemberPermissionOverrides(membershipId);
      _isSubmitting = false;
      notifyListeners();
      return (success: true, message: 'Reset to role defaults.');
    } catch (e) {
      final msg = MemberService.mapErrorMessage(e);
      _isSubmitting = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }
}

