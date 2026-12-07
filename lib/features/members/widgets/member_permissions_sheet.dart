import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Permissions saved.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderSubtle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Module Permissions',
                      style: AppTypography.titleMedium,
                    ),
                    Text(
                      '${widget.member.fullName} (${widget.member.role.toUpperCase()})',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              if (!widget.readOnly && widget.member.role != 'owner')
                TextButton(
                  onPressed: _isSaving ? null : _resetDefaults,
                  child: const Text('Reset Defaults'),
                ),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _errorText!,
                style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    itemCount: _matrix.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final p = _matrix[index];
                      final isMembersRestricted =
                          p.module == AppModule.members && !widget.actorIsOwner;
                      final canEditRow = !widget.readOnly &&
                          widget.member.role != 'owner' &&
                          !isMembersRestricted;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppModule.labelFor(p.module),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: AppColors.dark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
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
          if (!widget.readOnly && widget.member.role != 'owner') ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                      ),
                    )
                  : const Text(
                      'Save Module Permissions',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ],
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
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: value ? AppColors.primaryDark : AppColors.textSecondary,
        ),
      ),
      selected: value,
      onSelected: enabled ? onChanged : null,
      selectedColor: AppColors.primaryLight,
      checkmarkColor: AppColors.primaryDark,
      backgroundColor: const Color(0xFFF8FAFC),
      visualDensity: VisualDensity.compact,
    );
  }
}

