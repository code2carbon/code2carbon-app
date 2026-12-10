import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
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

    AppBottomSheet.show<void>(
      context,
      builder: (_) => InviteStaffDialog(
        institutionId: instId,
        actorRole: actorRole,
        membersProvider: _membersProvider,
      ),
    );
  }

  void _openPermissions(InstitutionMemberDetail member, {bool readOnly = false}) {
    AppBottomSheet.show<void>(
      context,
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

    final confirmed = await AppConfirmDialog.show(
      context,
      title: deactivating ? 'Deactivate Member?' : 'Reactivate Member?',
      message: deactivating
          ? '${member.fullName} will immediately lose access to this institution. Historical activity records created by them are preserved.'
          : '${member.fullName} will regain ${member.role.toUpperCase()} access to this institution.',
      confirmLabel: deactivating ? 'Deactivate' : 'Reactivate',
      destructive: deactivating,
    );

    if (!confirmed || !mounted) return;
    final res = await _membersProvider.updateMember(
      institutionId: instId,
      membershipId: member.membershipId,
      status: deactivating ? 'inactive' : 'active',
    );
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Member updated.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Unable to update member.');
    }
  }

  Future<void> _changeRole(InstitutionMemberDetail member) async {
    final instId = _workspace.activeInstitutionId;
    if (instId == null) return;
    final isOwner = _workspace.activeRole == 'owner';
    final choices = isOwner
        ? const ['admin', 'editor', 'viewer']
        : const ['editor', 'viewer'];

    final nextRole = await AppBottomSheet.show<String>(
      context,
      builder: (ctx) => AppBottomSheet(
        title: 'Change Member Role',
        subtitle: member.fullName,
        scrollable: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (int i = 0; i < choices.length; i++) ...[
              _RoleChoiceCard(
                role: choices[i],
                selected: choices[i] == member.role,
                onTap: () => Navigator.pop(ctx, choices[i]),
              ),
              if (i < choices.length - 1) const SizedBox(height: AppSpacing.xs),
            ],
            const SizedBox(height: AppSpacing.md),
            AppButton.outlined(
              label: 'Cancel',
              expand: true,
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );

    if (nextRole == null || nextRole == member.role || !mounted) return;
    final res = await _membersProvider.updateMember(
      institutionId: instId,
      membershipId: member.membershipId,
      role: nextRole,
    );
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Role updated.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Unable to update role.');
    }
  }

  Future<void> _confirmRevokeInvite(StaffInvitation inv) async {
    final instId = _workspace.activeInstitutionId;
    if (instId == null) return;

    final confirmed = await AppConfirmDialog.show(
      context,
      title: 'Revoke Invitation?',
      message:
          'The pending invitation token for ${inv.email} will be permanently invalidated.',
      confirmLabel: 'Revoke',
      destructive: true,
    );

    if (!confirmed || !mounted) return;
    final res = await _membersProvider.revokeInvitation(
      institutionId: instId,
      invitationId: inv.id,
    );
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Invitation revoked.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Unable to revoke invitation.');
    }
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
    final hasWorkspace = _workspace.activeInstitutionId != null;
    final canInvite = _workspace.canManageMembers;

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Team & Permissions',
              style: AppTypography.titleMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (inst != null)
              Text(
                inst.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.meta.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        backgroundColor: AppColors.cardBg,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          if (hasWorkspace)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: AppIconButton(
                tooltip: 'Refresh team',
                icon: Icons.refresh_rounded,
                onPressed: _load,
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(49),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TabBar(
                controller: _tabController,
                labelColor: AppColors.primaryDark,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: AppTypography.labelLarge,
                unselectedLabelStyle: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                indicatorColor: AppColors.primary,
                indicatorWeight: 2.5,
                indicatorSize: TabBarIndicatorSize.label,
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: 'Members'),
                  Tab(text: 'Invitations'),
                ],
              ),
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.borderDivider,
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: hasWorkspace && canInvite
          ? FloatingActionButton.extended(
              onPressed: _openInviteDialog,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 20),
              label: Text('Invite Staff', style: AppTypography.button),
            )
          : null,
      body: !hasWorkspace
          ? const AppStateView.empty(
              icon: Icons.groups_outlined,
              title: 'Workspace Required',
              message:
                  'Select or create an institution workspace to manage team members, roles, and module permissions.',
            )
          : ListenableBuilder(
              listenable: _membersProvider,
              builder: (context, _) {
                if (_membersProvider.isLoading) {
                  return const AppStateView.loading(
                    title: 'Loading team directory...',
                  );
                }

                if (_membersProvider.errorMessage != null &&
                    _membersProvider.members.isEmpty) {
                  return AppStateView.error(
                    title: 'Unable to Load Team',
                    message: _membersProvider.errorMessage!,
                    onAction: _load,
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
      return const AppStateView.empty(
        icon: Icons.groups_outlined,
        title: 'No Team Members Found',
        message: 'Active members of this institution will appear here.',
      );
    }

    final activeCount = members.where((m) => m.isActive).length;
    final currentUserId = _auth.currentUser.id;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        96,
      ),
      itemCount: members.length + 1,
      separatorBuilder: (_, index) =>
          SizedBox(height: index == 0 ? AppSpacing.sm : AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _TeamDirectorySummaryBar(
            leading: '$activeCount active · ${members.length} total',
            trailing: 'Role & Module Access',
          );
        }

        final m = members[index - 1];
        final isMe = m.userId == currentUserId;
        final manageable = _canManageTarget(m);

        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.md - 2),
          borderColor: m.isActive
              ? AppColors.borderSubtle
              : AppColors.error.withValues(alpha: 0.35),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: m.isActive
                    ? AppColors.primaryLight
                    : AppColors.surfaceSubtle,
                child: Text(
                  m.fullName.isNotEmpty ? m.fullName[0].toUpperCase() : 'M',
                  style: AppTypography.labelLarge.copyWith(
                    color: m.isActive
                        ? AppColors.primaryDark
                        : AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isMe ? '${m.fullName} (You)' : m.fullName,
                          style: AppTypography.labelLarge,
                        ),
                        _RoleBadge(role: m.role, isActive: m.isActive),
                        if (!m.isActive)
                          const AppBadge(
                            label: 'INACTIVE',
                            tone: AppBadgeTone.error,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      m.email,
                      style: AppTypography.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (!m.isActive) ...[
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        'Access revoked — historical records preserved',
                        style: AppTypography.meta.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (manageable)
                PopupMenuButton<String>(
                  tooltip: 'Member actions',
                  icon: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppColors.textSecondary,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    side: const BorderSide(color: AppColors.borderSubtle),
                  ),
                  color: AppColors.cardBg,
                  elevation: 2,
                  onSelected: (action) {
                    if (action == 'perms') _openPermissions(m);
                    if (action == 'role') _changeRole(m);
                    if (action == 'toggle') _confirmToggleStatus(m);
                  },
                  itemBuilder: (_) => [
                    if (m.role != 'owner')
                      PopupMenuItem(
                        value: 'perms',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.tune_rounded,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text('Module Permissions', style: AppTypography.bodyMedium),
                          ],
                        ),
                      ),
                    if (m.role != 'owner')
                      PopupMenuItem(
                        value: 'role',
                        child: Row(
                          children: [
                            const Icon(
                              Icons.badge_outlined,
                              size: 18,
                              color: AppColors.textPrimary,
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Text('Change Role', style: AppTypography.bodyMedium),
                          ],
                        ),
                      ),
                    PopupMenuItem(
                      value: 'toggle',
                      child: Row(
                        children: [
                          Icon(
                            m.isActive
                                ? Icons.block_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 18,
                            color: m.isActive ? AppColors.error : AppColors.primary,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            m.isActive ? 'Deactivate Member' : 'Reactivate Member',
                            style: AppTypography.bodyMedium.copyWith(
                              color: m.isActive
                                  ? AppColors.error
                                  : AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                )
              else if (isMe && m.role != 'owner')
                AppIconButton(
                  tooltip: 'View my permissions',
                  icon: Icons.visibility_outlined,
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
      return const AppStateView.empty(
        icon: Icons.lock_outline_rounded,
        title: 'Admin Access Required',
        message:
            'Only Institution Owners and Admins can send or manage staff invitations.',
      );
    }

    final invites = _membersProvider.invitations;
    if (invites.isEmpty) {
      return AppStateView.empty(
        icon: Icons.mail_outline_rounded,
        title: 'No Invitations Yet',
        message:
            'Generate a single-use invitation token to invite staff into this workspace.',
        actionLabel: 'Invite Staff Member',
        onAction: _openInviteDialog,
      );
    }

    final fmt = DateFormat('dd MMM yyyy');
    final pendingCount = invites.where((i) => i.isPending).length;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        96,
      ),
      itemCount: invites.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _TeamDirectorySummaryBar(
            leading: '$pendingCount pending · ${invites.length} total',
            trailing: 'Single-Use Tokens',
          );
        }

        final inv = invites[index - 1];
        final canRevoke =
            inv.isPending &&
            (_workspace.activeRole == 'owner' ||
                (_workspace.activeRole == 'admin' && inv.role != 'admin'));

        return AppCard(
          padding: const EdgeInsets.all(AppSpacing.md - 2),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inv.email,
                      style: AppTypography.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xxs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _RoleBadge(role: inv.role, isActive: true),
                        _InviteStatusBadge(status: inv.status),
                        Text(
                          'Expires ${fmt.format(inv.expiresAt)}',
                          style: AppTypography.meta,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (canRevoke) ...[
                const SizedBox(width: AppSpacing.xs),
                TextButton(
                  onPressed: () => _confirmRevokeInvite(inv),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    minimumSize: const Size(44, 42),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                  child: Text(
                    'Revoke',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TeamDirectorySummaryBar extends StatelessWidget {
  final String leading;
  final String trailing;

  const _TeamDirectorySummaryBar({
    required this.leading,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.xxs,
        right: AppSpacing.xxs,
        bottom: AppSpacing.xxs,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              leading,
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            trailing,
            style: AppTypography.meta.copyWith(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleChoiceCard extends StatelessWidget {
  final String role;
  final bool selected;
  final VoidCallback onTap;

  const _RoleChoiceCard({
    required this.role,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final description = switch (role) {
      'admin' => 'Manage staff members, reports, and all emission ledgers',
      'editor' => 'Create and update entries in permitted calculator modules',
      _ => 'Read-only access to dashboards, ledgers, and reports',
    };

    return AppCard(
      onTap: onTap,
      backgroundColor: selected ? AppColors.primaryLight : AppColors.cardBg,
      borderColor: selected ? AppColors.primary : AppColors.borderSubtle,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      role.toUpperCase(),
                      style: AppTypography.labelLarge.copyWith(
                        color: selected
                            ? AppColors.primaryDark
                            : AppColors.textPrimary,
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: AppSpacing.xs),
                      const AppBadge(
                        label: 'CURRENT',
                        tone: AppBadgeTone.primary,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(description, style: AppTypography.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            size: 20,
            color: selected ? AppColors.primary : AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}

class _RoleBadge extends StatelessWidget {
  final String role;
  final bool isActive;

  const _RoleBadge({required this.role, required this.isActive});

  @override
  Widget build(BuildContext context) {
    final AppBadgeTone tone;
    if (!isActive) {
      tone = AppBadgeTone.neutral;
    } else if (role == 'owner') {
      tone = AppBadgeTone.primary;
    } else if (role == 'admin') {
      tone = AppBadgeTone.info;
    } else {
      tone = AppBadgeTone.neutral;
    }

    return AppBadge(label: role.toUpperCase(), tone: tone);
  }
}

class _InviteStatusBadge extends StatelessWidget {
  final String status;

  const _InviteStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final AppBadgeTone tone = switch (normalized) {
      'accepted' => AppBadgeTone.success,
      'pending' => AppBadgeTone.warning,
      'revoked' || 'expired' => AppBadgeTone.error,
      _ => AppBadgeTone.neutral,
    };

    return AppBadge(label: status.toUpperCase(), tone: tone);
  }
}
