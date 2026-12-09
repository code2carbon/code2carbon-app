import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../providers/workspace_provider.dart';
import '../services/institution_service.dart';

/// Polished active-workspace context selector strip shown when signed in.
class WorkspaceContextBar extends StatelessWidget {
  final VoidCallback onOpenSwitcher;

  const WorkspaceContextBar({
    super.key,
    required this.onOpenSwitcher,
  });

  @override
  Widget build(BuildContext context) {
    final workspace = WorkspaceProvider();

    return ListenableBuilder(
      listenable: workspace,
      builder: (context, _) {
        final inst = workspace.activeInstitution;
        final period = workspace.activePeriod;
        if (inst == null) return const SizedBox.shrink();

        final subtitle = period != null
            ? '${period.name} · ${InstitutionService.displayTypeLabel(inst.institutionType)}'
            : (workspace.isLoading
                ? 'Loading reporting periods...'
                : InstitutionService.displayTypeLabel(inst.institutionType));

        return Material(
          color: AppColors.cardBg,
          child: InkWell(
            onTap: onOpenSwitcher,
            child: Container(
              constraints: const BoxConstraints(minHeight: 52),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      size: 18,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          inst.name,
                          style: AppTypography.labelLarge.copyWith(
                            fontSize: 13.5,
                            color: AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          subtitle,
                          style: AppTypography.meta.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  AppBadge(
                    label: (workspace.activeRole ?? 'member').toUpperCase(),
                    tone: AppBadgeTone.primary,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
