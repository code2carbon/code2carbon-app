import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../providers/members_provider.dart';
import '../services/member_service.dart';

/// Modal bottom sheet for an owner or admin to invite a staff member by email.
/// Displays the one-time server-generated token after creation so it can be copied and shared.
class InviteStaffDialog extends StatefulWidget {
  final String institutionId;
  final String actorRole;
  final MembersProvider membersProvider;

  const InviteStaffDialog({
    super.key,
    required this.institutionId,
    required this.actorRole,
    required this.membersProvider,
  });

  @override
  State<InviteStaffDialog> createState() => _InviteStaffDialogState();
}

class _InviteStaffDialogState extends State<InviteStaffDialog> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();

  late List<String> _allowedRoles;
  late String _selectedRole;
  int _expiresInDays = 7;
  bool _isSubmitting = false;
  String? _errorText;
  String? _createdToken;
  String? _createdEmail;

  @override
  void initState() {
    super.initState();
    _allowedRoles = MemberService.allowedInviteRolesFor(widget.actorRole);
    _selectedRole =
        _allowedRoles.contains('editor') ? 'editor' : _allowedRoles.first;
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorText = null;
    });

    final res = await widget.membersProvider.inviteStaff(
      institutionId: widget.institutionId,
      email: _emailCtrl.text.trim(),
      role: _selectedRole,
      expiresInDays: _expiresInDays,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (!res.success || res.inviteToken == null) {
      setState(() => _errorText = res.message);
      return;
    }

    setState(() {
      _createdToken = res.inviteToken;
      _createdEmail = _emailCtrl.text.trim().toLowerCase();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Invite Staff Member',
      subtitle: 'Only the invited email account can redeem this token',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_createdToken != null) ...[
            _CreatedTokenCard(
              email: _createdEmail ?? '',
              token: _createdToken!,
              onCopy: () async {
                await Clipboard.setData(ClipboardData(text: _createdToken!));
                if (!context.mounted) return;
                AppSnackBar.success(context, 'Invitation token copied.');
              },
              onDone: () => Navigator.pop(context),
            ),
          ] else ...[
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
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        _errorText!,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Form(
              key: _formKey,
              child: Column(
                children: [
                  AppTextField(
                    controller: _emailCtrl,
                    label: 'Staff Email Address',
                    requiredField: true,
                    hintText: 'staff@institution.edu',
                    prefixIcon: Icons.email_outlined,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    validator: MemberService.validateInviteEmail,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppDropdownField<String>(
                    label: 'Assigned Role',
                    value: _selectedRole,
                    prefixIcon: Icons.badge_outlined,
                    items: _allowedRoles.map((role) {
                      final desc = switch (role) {
                        'admin' => 'Admin (Manage team & records)',
                        'editor' => 'Editor (Create/update allowed modules)',
                        _ => 'Viewer (Read-only dashboard & ledgers)',
                      };
                      return DropdownMenuItem(
                        value: role,
                        child: Text(
                          desc,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedRole = val);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppDropdownField<int>(
                    label: 'Invitation Expiry',
                    value: _expiresInDays,
                    prefixIcon: Icons.schedule_outlined,
                    items: const [
                      DropdownMenuItem(value: 1, child: Text('1 day')),
                      DropdownMenuItem(value: 3, child: Text('3 days')),
                      DropdownMenuItem(value: 7, child: Text('7 days')),
                      DropdownMenuItem(value: 14, child: Text('14 days')),
                      DropdownMenuItem(value: 30, child: Text('30 days')),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _expiresInDays = val);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton.primary(
              label: 'Generate Invitation Token',
              icon: Icons.send_rounded,
              isLoading: _isSubmitting,
              onPressed: _submit,
            ),
          ],
        ],
      ),
    );
  }
}

class _CreatedTokenCard extends StatelessWidget {
  final String email;
  final String token;
  final VoidCallback onCopy;
  final VoidCallback onDone;

  const _CreatedTokenCard({
    required this.email,
    required this.token,
    required this.onCopy,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.primaryLight,
      borderColor: AppColors.primary.withValues(alpha: 0.3),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Invitation Ready for $email',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Copy and share this single-use token now. For security, only a SHA-256 hash is saved in the database so it cannot be viewed again later.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.primaryDark,
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.25),
              ),
            ),
            child: SelectableText(
              token,
              style: AppTypography.bodyMedium.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: AppButton.primary(
                  label: 'Copy Token',
                  icon: Icons.copy_rounded,
                  expand: true,
                  onPressed: onCopy,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppButton.outlined(
                label: 'Done',
                onPressed: onDone,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
