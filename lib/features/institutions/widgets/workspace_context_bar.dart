import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../providers/workspace_provider.dart';

/// Compact active-workspace banner displayed above screens when signed in.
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

        return Material(
          color: const Color(0xFFF0FDF4),
          child: InkWell(
            onTap: onOpenSwitcher,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.apartment_rounded,
                    size: 16,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      period != null ? '${inst.name} · ${period.name}' : inst.name,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      (workspace.activeRole ?? 'member').toUpperCase(),
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.unfold_more_rounded,
                    size: 16,
                    color: AppColors.primaryDark,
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

