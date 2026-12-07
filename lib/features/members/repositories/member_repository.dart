import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/supabase_service.dart';
import '../models/member_models.dart';

/// Repository handling Supabase queries & RPCs for staff invitations,
/// institution member directory, deactivation, and module permissions.
class MemberRepository {
  SupabaseClient get _client {
    final client = SupabaseService.clientOrNull;
    if (client == null) {
      throw const AppException(
        'Supabase is not initialized. Check your connection configuration.',
      );
    }
    return client;
  }

  /// Fetches the effective module permission map for the active user in [institutionId].
  Future<Map<String, ModulePermission>> fetchMyModulePermissions(
    String institutionId,
  ) async {
    final rows = await _client.rpc(
      'get_my_module_permissions',
      params: {'p_institution_id': institutionId},
    );

    final map = <String, ModulePermission>{};
    for (final raw in (rows as List<dynamic>)) {
      final perm = ModulePermission.fromJson(raw as Map<String, dynamic>);
      if (perm.module.isNotEmpty) {
        map[perm.module] = perm;
      }
    }
    return map;
  }

  Future<List<InstitutionMemberDetail>> fetchMembers(
    String institutionId,
  ) async {
    final rows = await _client.rpc(
      'get_institution_members_details',
      params: {'p_institution_id': institutionId},
    );

    return (rows as List<dynamic>)
        .map(
          (e) => InstitutionMemberDetail.fromJson(e as Map<String, dynamic>),
        )
        .toList();
  }

  Future<List<StaffInvitation>> fetchInvitations(String institutionId) async {
    final rows = await _client
        .from('institution_invitations')
        .select(
          'id, institution_id, email, role, status, expires_at, accepted_at, created_at',
        )
        .eq('institution_id', institutionId)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map((e) => StaffInvitation.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<({StaffInvitation invitation, String inviteToken})>
      createStaffInvitation({
    required String institutionId,
    required String email,
    required String role,
    int expiresInDays = 7,
  }) async {
    final result = await _client.rpc(
      'create_staff_invitation',
      params: {
        'p_institution_id': institutionId,
        'p_email': email.trim().toLowerCase(),
        'p_role': role,
        'p_expires_in_days': expiresInDays,
      },
    );

    final map = result as Map<String, dynamic>;
    final invitation = StaffInvitation.fromJson(
      map['invitation'] as Map<String, dynamic>,
    );
    final token = (map['invite_token'] as String?) ?? '';
    return (invitation: invitation, inviteToken: token);
  }

  Future<void> revokeInvitation(String invitationId) async {
    await _client
        .from('institution_invitations')
        .update({'status': 'revoked'})
        .eq('id', invitationId);
  }

  Future<({String institutionId, String institutionName, String role})>
      acceptInvitation(String token) async {
    final result = await _client.rpc(
      'accept_institution_invitation',
      params: {'p_token': token.trim()},
    );

    final map = result as Map<String, dynamic>;
    final inst = map['institution'] as Map<String, dynamic>;
    final mem = map['membership'] as Map<String, dynamic>;
    return (
      institutionId: inst['id'] as String,
      institutionName: (inst['name'] as String?) ?? 'Institution',
      role: (mem['role'] as String?) ?? 'viewer',
    );
  }

  Future<List<PendingInviteNotice>> fetchMyPendingInvitations() async {
    final rows = await _client.rpc('get_my_pending_invitations');
    return (rows as List<dynamic>)
        .map((e) => PendingInviteNotice.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> updateMember({
    required String membershipId,
    String? role,
    String? status,
  }) async {
    final payload = <String, dynamic>{};
    if (role != null) payload['role'] = role;
    if (status != null) payload['status'] = status;
    if (payload.isEmpty) return;

    await _client
        .from('institution_members')
        .update(payload)
        .eq('id', membershipId);
  }

  Future<List<ModulePermission>> fetchMemberPermissionOverrides(
    String membershipId,
  ) async {
    final rows = await _client
        .from('institution_member_permissions')
        .select('module, can_view, can_create, can_update, can_delete')
        .eq('membership_id', membershipId);

    return (rows as List<dynamic>)
        .map((e) => ModulePermission.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> upsertMemberPermissionOverrides({
    required String membershipId,
    required List<ModulePermission> permissions,
  }) async {
    if (permissions.isEmpty) return;
    final payload = permissions.map((p) => p.toUpsertMap(membershipId)).toList();
    await _client
        .from('institution_member_permissions')
        .upsert(payload, onConflict: 'membership_id,module');
  }

  Future<void> clearMemberPermissionOverrides(String membershipId) async {
    await _client
        .from('institution_member_permissions')
        .delete()
        .eq('membership_id', membershipId);
  }
}

