import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../models/member_models.dart';
import '../providers/members_provider.dart';

/// Modal bottom sheet allowing Owner or Admin to configure module-level
/// View / Create / Update / Delete permissions for a team member.
class MemberPermissionsSheet extends StatefulWidget {
  final InstitutionMemberDetail member;
  final MembersProvider membersProvider;
  final bool actorIsOwner;
  final bool readOnly;

  const MemberPermissionsSheet({
    super.key,
    required this.member,
    required this.membersProvider,
    required this.actorIsOwner,
    this.readOnly = false,
  });

  @override
  State<MemberPermissionsSheet> createState() => _MemberPermissionsSheetState();
}

class _MemberPermissionsSheetState extends State<MemberPermissionsSheet> {
  List<ModulePermission> _matrix = const [];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorText = null;
    });
    try {
      final loaded = await widget.membersProvider.loadMemberMatrix(
        membershipId: widget.member.membershipId,
        role: widget.member.role,
      );
      if (!mounted) return;
      setState(() {
        _matrix = loaded;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = 'Unable to load module permissions.';
        _isLoading = false;
      });
    }
  }

  Future<void> _save() async {
    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final res = await widget.membersProvider.saveMemberPermissions(
      membershipId: widget.member.membershipId,
      matrix: _matrix,
      actorIsOwner: widget.actorIsOwner,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!res.success) {
      setState(() => _errorText = res.message);
      return;
    }

    Navigator.pop(context);
    AppSnackBar.success(context, res.message ?? 'Permissions saved.');
  }

  Future<void> _resetDefaults() async {
    setState(() {
      _isSaving = true;
      _errorText = null;
    });

    final res = await widget.membersProvider.resetMemberPermissions(
      membershipId: widget.member.membershipId,
    );
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!res.success) {
      setState(() => _errorText = res.message);
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final isOwnerTarget = widget.member.role == 'owner';
    final canEditAny = !widget.readOnly && !isOwnerTarget;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: Material(
        color: AppColors.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: AppSpacing.sheetPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.textMuted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Module Permissions',
                            style: AppTypography.titleMedium,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xxs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                widget.member.fullName,
                                style: AppTypography.bodySmall,
                              ),
                              AppBadge(
                                label: widget.member.role.toUpperCase(),
                                tone: isOwnerTarget
                                    ? AppBadgeTone.primary
                                    : (widget.member.role == 'admin'
                                        ? AppBadgeTone.info
                                        : AppBadgeTone.neutral),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    AppIconButton(
                      tooltip: 'Close',
                      icon: Icons.close_rounded,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                if (canEditAny) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: AppButton.text(
                      label: 'Reset Defaults',
                      icon: Icons.restart_alt_rounded,
                      onPressed: _isSaving ? null : _resetDefaults,
                    ),
                  ),
                ],
                const Divider(
                  height: AppSpacing.sm,
                  color: AppColors.borderDivider,
                ),
                if (widget.readOnly || isOwnerTarget) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: Text(
                            isOwnerTarget
                                ? 'Institution Owners have unrestricted access across all modules.'
                                : 'Read-only preview of your active module permissions.',
                            style: AppTypography.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                if (_errorText != null) ...[
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      _errorText!,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                ],
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: SingleChildScrollView(
                            child: AppStateView.loading(
                              title: 'Loading permissions...',
                            ),
                          ),
                        )
                      : (_errorText != null && _matrix.isEmpty)
                          ? AppStateView.error(
                              title: 'Permissions Unavailable',
                              message: _errorText!,
                              onAction: _load,
                            )
                          : ListView.separated(
                              itemCount: _matrix.length,
                              separatorBuilder: (_, _) => const Divider(
                                height: 1,
                                color: AppColors.borderDivider,
                              ),
                              itemBuilder: (context, index) {
                                final p = _matrix[index];
                                final isMembersRestricted =
                                    p.module == AppModule.members &&
                                    !widget.actorIsOwner;
                                final canEditRow =
                                    canEditAny && !isMembersRestricted;

                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: AppSpacing.sm,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              AppModule.labelFor(p.module),
                                              style: AppTypography.labelLarge,
                                            ),
                                          ),
                                          if (isMembersRestricted)
                                            const AppBadge(
                                              label: 'Owner Only',
                                              tone: AppBadgeTone.neutral,
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Wrap(
                                        spacing: AppSpacing.xs,
                                        runSpacing: AppSpacing.xxs + 2,
                                        children: [
                                          _PermChip(
                                            label: 'View',
                                            value: p.canView,
                                            enabled: canEditRow,
                                            onChanged: (v) => _updatePerm(
                                              index,
                                              p.copyWith(canView: v),
                                            ),
                                          ),
                                          _PermChip(
                                            label: 'Create',
                                            value: p.canCreate,
                                            enabled: canEditRow,
                                            onChanged: (v) => _updatePerm(
                                              index,
                                              p.copyWith(
                                                canCreate: v,
                                                canView: v ? true : p.canView,
                                              ),
                                            ),
                                          ),
                                          _PermChip(
                                            label: 'Update',
                                            value: p.canUpdate,
                                            enabled: canEditRow,
                                            onChanged: (v) => _updatePerm(
                                              index,
                                              p.copyWith(
                                                canUpdate: v,
                                                canView: v ? true : p.canView,
                                              ),
                                            ),
                                          ),
                                          _PermChip(
                                            label: 'Delete',
                                            value: p.canDelete,
                                            enabled: canEditRow,
                                            onChanged: (v) => _updatePerm(
                                              index,
                                              p.copyWith(
                                                canDelete: v,
                                                canView: v ? true : p.canView,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                ),
                if (canEditAny) ...[
                  const SizedBox(height: AppSpacing.sm),
                  AppButton.primary(
                    label: 'Save Module Permissions',
                    isLoading: _isSaving,
                    onPressed: _save,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _updatePerm(int index, ModulePermission updated) {
    setState(() {
      final next = List<ModulePermission>.from(_matrix);
      next[index] = updated;
      _matrix = next;
    });
  }
}

class _PermChip extends StatelessWidget {
  final String label;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  const _PermChip({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return FilterChip(
      label: Text(
        label,
        style: AppTypography.meta.copyWith(
          fontWeight: FontWeight.w600,
          color: value ? AppColors.primaryDark : AppColors.textSecondary,
        ),
      ),
      selected: value,
      onSelected: enabled ? onChanged : null,
      selectedColor: AppColors.primaryLight,
      checkmarkColor: AppColors.primaryDark,
      backgroundColor: AppColors.surfaceSubtle,
      side: BorderSide(
        color: value
            ? AppColors.primary.withValues(alpha: 0.35)
            : AppColors.borderSubtle,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      visualDensity: VisualDensity.compact,
    );
  }
}
