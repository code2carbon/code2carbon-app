import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../members/screens/team_management_screen.dart';
import '../providers/workspace_provider.dart';
import '../screens/institution_onboarding_screen.dart';
import '../services/institution_service.dart';

/// Modal sheet to inspect the active institution, switch institutions/periods,
/// refresh membership status, or create/join another institution.
class WorkspaceSwitcherSheet extends StatelessWidget {
  const WorkspaceSwitcherSheet({super.key});

  void _pushScreen(BuildContext context, Widget page) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    Navigator.pop(context);
    Navigator.push(
      context,
      PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) {
          if (disableMotion) return child;
          return FadeTransition(
            opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
            child: child,
          );
        },
        transitionDuration:
            disableMotion ? Duration.zero : AppDurations.transition,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final workspace = WorkspaceProvider();
    final dateFmt = DateFormat('MMM yyyy');

    return ListenableBuilder(
      listenable: workspace,
      builder: (context, _) {
        final active = workspace.activeInstitution;
        final activePeriod = workspace.activePeriod;
        final memberships = workspace.memberships;
        final isFetchingPeriods =
            workspace.isLoading ||
            (!workspace.hasLoadedOnce && workspace.periods.isEmpty);

        return AppBottomSheet(
          title: 'Institution Workspace',
          subtitle: 'Switch active institution or reporting period',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton.text(
                    label: workspace.isLoading ? 'Syncing...' : 'Refresh',
                    icon: Icons.refresh_rounded,
                    isLoading: workspace.isLoading,
                    onPressed: workspace.isLoading
                        ? null
                        : () => workspace.refreshWorkspace(),
                  ),
                ],
              ),

              if (active != null) ...[
                AppCard(
                  backgroundColor: AppColors.lightBg,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Icon(
                          Icons.apartment_rounded,
                          color: AppColors.primaryDark,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    active.name,
                                    style: AppTypography.titleMedium,
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                AppBadge(
                                  label: (workspace.activeRole ?? 'member')
                                      .toUpperCase(),
                                  tone: AppBadgeTone.primary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${InstitutionService.displayTypeLabel(active.institutionType)} · ${active.locationLabel}',
                              style: AppTypography.bodySmall,
                            ),
                            if (active.studentCount != null ||
                                active.builtUpArea != null) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xxs,
                                children: [
                                  if (active.studentCount != null)
                                    AppBadge(
                                      label: 'Students: ${active.studentCount}',
                                      icon: Icons.school_outlined,
                                      tone: AppBadgeTone.neutral,
                                    ),
                                  if (active.builtUpArea != null)
                                    AppBadge(
                                      label:
                                          '${active.builtUpArea!.toStringAsFixed(0)} m²',
                                      icon: Icons.square_foot_outlined,
                                      tone: AppBadgeTone.neutral,
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],

              Text(
                'Your Institutions (${memberships.length})',
                style: AppTypography.labelLarge,
              ),
              const SizedBox(height: AppSpacing.xs),

              if (memberships.isEmpty && !isFetchingPeriods)
                AppCard(
                  backgroundColor: AppColors.lightBg,
                  child: Text(
                    'No active institution memberships found.',
                    style: AppTypography.bodySmall,
                  ),
                )
              else
                for (final m in memberships) ...[
                  Builder(
                    builder: (context) {
                      final selected =
                          m.institutionId == workspace.activeInstitutionId;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: AppCard(
                          onTap: workspace.isLoading
                              ? null
                              : () => workspace.switchInstitution(m.institutionId),
                          backgroundColor: selected
                              ? AppColors.primaryLight
                              : AppColors.cardBg,
                          borderColor: selected
                              ? AppColors.primary
                              : AppColors.borderSubtle,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.sm,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.cardBg
                                      : AppColors.surfaceSubtle,
                                  borderRadius:
                                      BorderRadius.circular(AppRadius.sm),
                                ),
                                child: Icon(
                                  selected
                                      ? Icons.check_circle_rounded
                                      : Icons.domain_outlined,
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.textSecondary,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.institution?.name ?? 'Institution',
                                      style: AppTypography.labelLarge.copyWith(
                                        color: selected
                                            ? AppColors.primaryDark
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      '${m.role.toUpperCase()} · ${m.institution?.locationLabel ?? ''}',
                                      style: AppTypography.meta,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],

              const SizedBox(height: AppSpacing.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Reporting Period', style: AppTypography.labelLarge),
                  if (workspace.activeMembership?.isAdminOrOwner ?? false)
                    AppButton.text(
                      label: 'New Period',
                      icon: Icons.add_rounded,
                      onPressed: isFetchingPeriods
                          ? null
                          : () => _showCreatePeriodDialog(context, workspace),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),

              if (isFetchingPeriods)
                AppCard(
                  backgroundColor: AppColors.lightBg,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm + 2,
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          'Checking reporting periods...',
                          style: AppTypography.bodySmall,
                        ),
                      ),
                    ],
                  ),
                )
              else if (workspace.errorMessage != null && workspace.periods.isEmpty)
                AppCard(
                  backgroundColor: const Color(0xFFFDEDEC),
                  borderColor: AppColors.error.withValues(alpha: 0.35),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          workspace.errorMessage!,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      AppButton.text(
                        label: 'Retry',
                        onPressed: () => workspace.refreshWorkspace(),
                      ),
                    ],
                  ),
                )
              else if (workspace.periods.isEmpty)
                AppCard(
                  backgroundColor: const Color(0xFFFEF7EC),
                  borderColor: AppColors.warning.withValues(alpha: 0.4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_note_outlined,
                        color: AppColors.warning,
                        size: 18,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'No reporting period found yet. Create one (e.g. FY 2026-27) to start logging activities.',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                AppDropdownField<String>(
                  label: 'Active Period',
                  value: activePeriod?.id,
                  prefixIcon: Icons.date_range_outlined,
                  items: workspace.periods.map((p) {
                    return DropdownMenuItem<String>(
                      value: p.id,
                      child: Text(
                        '${p.name} (${dateFmt.format(p.startDate)} – ${dateFmt.format(p.endDate)})',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      workspace.switchReportingPeriod(val);
                    }
                  },
                ),

              const SizedBox(height: AppSpacing.md),
              AppButton.primary(
                label: workspace.canManageMembers
                    ? 'Team, Invites & Permissions'
                    : 'View Team Members',
                icon: Icons.groups_outlined,
                onPressed: () =>
                    _pushScreen(context, const TeamManagementScreen()),
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: AppButton.outlined(
                      label: 'Join with Invite',
                      icon: Icons.vpn_key_outlined,
                      onPressed: () => _pushScreen(
                        context,
                        const InstitutionOnboardingScreen(
                          allowClose: true,
                          initialTab: OnboardingTab.join,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: AppButton.outlined(
                      label: 'New Institution',
                      icon: Icons.add_business_outlined,
                      onPressed: () => _pushScreen(
                        context,
                        const InstitutionOnboardingScreen(allowClose: true),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showCreatePeriodDialog(
    BuildContext context,
    WorkspaceProvider workspace,
  ) async {
    final defaults = InstitutionService.defaultReportingPeriod();
    final nameCtrl = TextEditingController(text: defaults.name);
    var start = defaults.startDate;
    var end = defaults.endDate;
    String? errorText;
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Create Reporting Period'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                controller: nameCtrl,
                label: 'Period Name',
                hintText: 'e.g. FY 2026-27',
                requiredField: true,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppDatePickerField(
                label: 'Start Date',
                selectedDate: start,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: start,
                    firstDate: DateTime(2015),
                    lastDate: DateTime(2040),
                  );
                  if (picked != null) setDialogState(() => start = picked);
                },
              ),
              const SizedBox(height: AppSpacing.sm),
              AppDatePickerField(
                label: 'End Date',
                selectedDate: end,
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: end,
                    firstDate: DateTime(2015),
                    lastDate: DateTime(2040),
                  );
                  if (picked != null) setDialogState(() => end = picked);
                },
              ),
              if (errorText != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  errorText!,
                  style: AppTypography.bodySmall.copyWith(color: AppColors.error),
                ),
              ],
            ],
          ),
          actions: [
            AppButton.text(
              label: 'Cancel',
              onPressed: saving ? null : () => Navigator.pop(ctx),
            ),
            AppButton(
              label: 'Create',
              isLoading: saving,
              onPressed: saving
                  ? null
                  : () async {
                      setDialogState(() {
                        saving = true;
                        errorText = null;
                      });
                      final res = await workspace.createReportingPeriod(
                        name: nameCtrl.text.trim(),
                        startDate: start,
                        endDate: end,
                      );
                      if (!ctx.mounted) return;
                      if (res.success) {
                        Navigator.pop(ctx);
                        if (context.mounted) {
                          AppSnackBar.success(
                            context,
                            res.message ?? 'Reporting period created.',
                          );
                        }
                      } else {
                        setDialogState(() {
                          saving = false;
                          errorText = res.message;
                        });
                      }
                    },
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
  }
}
