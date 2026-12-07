import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
import '../../auth/providers/auth_provider.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../models/member_models.dart';
import '../providers/members_provider.dart';
import '../widgets/invite_staff_dialog.dart';
import '../widgets/member_permissions_sheet.dart';

/// Team directory, staff invitation management, member deactivation,
/// and module-level permission configuration screen for the active institution.
class TeamManagementScreen extends StatefulWidget {
  const TeamManagementScreen({super.key});

  @override
  State<TeamManagementScreen> createState() => _TeamManagementScreenState();
}

class _TeamManagementScreenState extends State<TeamManagementScreen>
    with SingleTickerProviderStateMixin {
  final _workspace = WorkspaceProvider();
  final _auth = AuthProvider();
  final _membersProvider = MembersProvider();
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _membersProvider.dispose();
    super.dispose();
  }

  void _load() {
    final instId = _workspace.activeInstitutionId;
    if (instId == null) return;
    _membersProvider.loadTeam(
      institutionId: instId,
      canManageInvites: _workspace.canManageMembers,
    );
  }

  void _openInviteDialog() {
    final instId = _workspace.activeInstitutionId;
    final actorRole = _workspace.activeRole;
    if (instId == null || actorRole == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => InviteStaffDialog(
        institutionId: instId,
        actorRole: actorRole,
        membersProvider: _membersProvider,
      ),
    );
  }

  void _openPermissions(InstitutionMemberDetail member, {bool readOnly = false}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MemberPermissionsSheet(
        member: member,
        membersProvider: _membersProvider,
        actorIsOwner: _workspace.activeRole == 'owner',
        readOnly: readOnly,
      ),
    );
  }

  Future<void> _confirmToggleStatus(InstitutionMemberDetail member) async {
    final instId = _workspace.activeInstitutionId;
    if (instId == null) return;
    final deactivating = member.isActive;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(deactivating ? 'Deactivate Member?' : 'Reactivate Member?'),
        content: Text(
          deactivating
              ? '${member.fullName} will immediately lose access to this institution. Historical activity records created by them are preserved.'
              : '${member.fullName} will regain ${member.role.toUpperCase()} access to this institution.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: deactivating ? AppColors.error : AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(deactivating ? 'Deactivate' : 'Reactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final res = await _membersProvider.updateMember(
      institutionId: instId,
      membershipId: member.membershipId,
      status: deactivating ? 'inactive' : 'active',
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Member updated.'),
        backgroundColor: res.success ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _changeRole(InstitutionMemberDetail member) async {
    final instId = _workspace.activeInstitutionId;
    if (instId == null) return;
    final isOwner = _workspace.activeRole == 'owner';
    final choices = isOwner
        ? const ['admin', 'editor', 'viewer']
        : const ['editor', 'viewer'];

    final nextRole = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text('Change Role for ${member.fullName}'),
        children: choices
            .map(
              (r) => SimpleDialogOption(
                onPressed: () => Navigator.pop(ctx, r),
                child: Text(
                  r.toUpperCase(),
                  style: TextStyle(
                    fontWeight:
                        r == member.role ? FontWeight.w800 : FontWeight.w500,
                    color: r == member.role ? AppColors.primary : AppColors.dark,
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );

    if (nextRole == null || nextRole == member.role || !mounted) return;
    final res = await _membersProvider.updateMember(
      institutionId: instId,
      membershipId: member.membershipId,
      role: nextRole,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Role updated.'),
        backgroundColor: res.success ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool _canManageTarget(InstitutionMemberDetail member) {
    final actorRole = _workspace.activeRole;
    if (actorRole == 'owner') {
      return member.userId != _auth.currentUser.id || !member.isOwner;
    }
    if (actorRole == 'admin') {
      return member.role == 'editor' || member.role == 'viewer';
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final inst = _workspace.activeInstitution;
    final canInvite = _workspace.canManageMembers;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Team & Permissions',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (inst != null)
              Text(
                inst.name,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.dark,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh team',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primaryDark,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'Members'),
            Tab(text: 'Invitations'),
          ],
        ),
      ),
      floatingActionButton: canInvite
          ? FloatingActionButton.extended(
              onPressed: _openInviteDialog,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Invite Staff'),
            )
          : null,
      body: ListenableBuilder(
        listenable: _membersProvider,
        builder: (context, _) {
          if (_membersProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_membersProvider.errorMessage != null &&
              _membersProvider.members.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _membersProvider.errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            );
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildMembersList(),
              _buildInvitationsList(canInvite),
            ],
          );
        },
      ),
    );
  }

  Widget _buildMembersList() {
    final members = _membersProvider.members;
    if (members.isEmpty) {
      return const Center(child: Text('No members found.'));
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: members.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final m = members[index];
        final isMe = m.userId == _auth.currentUser.id;
        final manageable = _canManageTarget(m);

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: m.isActive
                  ? AppColors.borderSubtle
                  : const Color(0xFFFECACA),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor:
                    m.isActive ? AppColors.primaryLight : const Color(0xFFF1F5F9),
                child: Text(
                  m.fullName.isNotEmpty ? m.fullName[0].toUpperCase() : 'M',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: m.isActive
                        ? AppColors.primaryDark
                        : AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            isMe ? '${m.fullName} (You)' : m.fullName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: AppColors.dark,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        _RoleBadge(role: m.role, isActive: m.isActive),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      m.email,
                      style: AppTypography.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!m.isActive)
                      const Text(
                        'Inactive — access revoked, historical records preserved',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              if (manageable)
                PopupMenuButton<String>(
                  onSelected: (action) {
                    if (action == 'perms') _openPermissions(m);
                    if (action == 'role') _changeRole(m);
                    if (action == 'toggle') _confirmToggleStatus(m);
                  },
                  itemBuilder: (_) => [
                    if (m.role != 'owner')
                      const PopupMenuItem(
                        value: 'perms',
                        child: Text('Module Permissions'),
                      ),
                    if (m.role != 'owner')
                      const PopupMenuItem(
                        value: 'role',
                        child: Text('Change Role'),
                      ),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Text(
                        m.isActive ? 'Deactivate Member' : 'Reactivate Member',
                        style: TextStyle(
                          color: m.isActive ? AppColors.error : AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                )
              else if (isMe && m.role != 'owner')
                IconButton(
                  tooltip: 'View my permissions',
                  icon: const Icon(Icons.visibility_outlined, size: 20),
                  onPressed: () => _openPermissions(m, readOnly: true),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInvitationsList(bool canInvite) {
    if (!canInvite) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Only Owners and Admins can send or manage staff invitations.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyMedium,
          ),
        ),
      );
    }

    final invites = _membersProvider.invitations;
    if (invites.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.mail_outline_rounded,
              size: 42,
              color: AppColors.textMuted,
            ),
            const SizedBox(height: 10),
            Text('No invitations yet.', style: AppTypography.bodyMedium),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _openInviteDialog,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text('Invite Staff Member'),
            ),
          ],
        ),
      );
    }

    final fmt = DateFormat('dd MMM yyyy');
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: invites.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final inv = invites[index];
        final canRevoke =
            inv.isPending &&
            (_workspace.activeRole == 'owner' ||
                (_workspace.activeRole == 'admin' && inv.role != 'admin'));

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inv.email,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: AppColors.dark,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Role: ${inv.role.toUpperCase()} • Status: ${inv.status.toUpperCase()} • Expires ${fmt.format(inv.expiresAt)}',
                      style: AppTypography.bodySmall.copyWith(fontSize: 11.5),
                    ),
                  ],
                ),
              ),
              if (canRevoke)
                TextButton(
                  onPressed: () async {
                    final instId = _workspace.activeInstitutionId;
                    if (instId == null) return;
                    await _membersProvider.revokeInvitation(
                      institutionId: instId,
                      invitationId: inv.id,
                    );
                  },
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  child: const Text('Revoke'),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;
  final bool isActive;

  const _RoleBadge({required this.role, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final bg = !isActive
        ? const Color(0xFFF1F5F9)
        : (role == 'owner'
            ? AppColors.primaryLight
            : (role == 'admin'
                ? AppColors.secondaryLight
                : const Color(0xFFF1F5F9)));
    final fg = !isActive
        ? AppColors.textMuted
        : (role == 'owner'
            ? AppColors.primaryDark
            : (role == 'admin' ? AppColors.secondary : AppColors.dark));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        role.toUpperCase(),
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: fg,
        ),
      ),
    );
  }
}

