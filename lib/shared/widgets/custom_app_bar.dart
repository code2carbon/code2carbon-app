import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import '../../features/auth/models/auth_user.dart';
import '../../features/auth/providers/auth_provider.dart';
import '../../features/institutions/providers/workspace_provider.dart';
import '../../features/institutions/widgets/workspace_switcher_sheet.dart';
import 'design_system.dart';

/// Top App Bar with crisp Code2Carbon wordmark and clean icon-only actions
/// for EcoBot and Assessor Profile / Sign In.
class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onOpenEcoBot;
  final VoidCallback? onOpenLogin;

  const CustomAppBar({
    super.key,
    this.onOpenEcoBot,
    this.onOpenLogin,
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

  void _showUserProfileSheet(BuildContext context, AuthUser user) {
    final workspace = WorkspaceProvider();
    AppBottomSheet.show<void>(
      context,
      builder: (ctx) => AppBottomSheet(
        title: 'Assessor Account',
        subtitle: 'Active session & institution role',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppCard(
              backgroundColor: AppColors.lightBg,
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      user.name.isNotEmpty ? user.name[0].toUpperCase() : 'A',
                      style: AppTypography.displaySmall.copyWith(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                user.name,
                                style: AppTypography.titleMedium,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xxs),
                            const Icon(
                              Icons.verified_rounded,
                              color: AppColors.primary,
                              size: 16,
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          workspace.activeInstitution?.name ?? user.institution,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          user.email.isNotEmpty
                              ? user.email
                              : 'Verified Assessor',
                          style: AppTypography.meta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppCard(
              backgroundColor: AppColors.primaryLight,
              borderColor: AppColors.primary.withValues(alpha: 0.2),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: AppColors.primaryDark,
                    size: 18,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      workspace.activeRole != null
                          ? 'Active Role: ${workspace.activeRole!.toUpperCase()}'
                          : 'Institutional Scope 1–3 Session Active',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (workspace.hasActiveWorkspace) ...[
              const SizedBox(height: AppSpacing.md),
              AppButton.primary(
                label: 'Switch Institution / Period',
                icon: Icons.apartment_rounded,
                onPressed: () {
                  Navigator.pop(ctx);
                  AppBottomSheet.show<void>(
                    context,
                    builder: (_) => const WorkspaceSwitcherSheet(),
                  );
                },
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            AppButton.outlined(
              label: 'Sign Out',
              icon: Icons.logout_rounded,
              onPressed: () async {
                await AuthProvider().signOut();
                WorkspaceProvider().reset();
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isVerySmall = screenWidth < 360;

    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: AppColors.cardBg,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 0,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, thickness: 1, color: AppColors.borderSubtle),
      ),
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: isVerySmall ? 32 : 35,
            height: isVerySmall ? 32 : 35,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(7),
              child: Image.asset(
                'assets/images/app_logo_512.png',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.eco_rounded,
                  color: AppColors.primary,
                  size: 19,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: RichText(
                text: TextSpan(
                  style: AppTypography.displaySmall.copyWith(
                    fontSize: isVerySmall ? 17.5 : 19.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                  children: const [
                    TextSpan(
                      text: 'Code2',
                      style: TextStyle(
                        color: Color(0xFF0F172A),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    TextSpan(
                      text: 'Carbon',
                      style: TextStyle(
                        color: Color(0xFF10B981),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (onOpenEcoBot != null)
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.xs),
            child: IconButton(
              tooltip: 'EcoBot Assistant',
              onPressed: onOpenEcoBot,
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
                fixedSize: const Size(34, 34),
                minimumSize: const Size(34, 34),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: const CircleBorder(),
              ),
              icon: const Icon(Icons.auto_awesome_rounded, size: 17),
            ),
          ),
        if (onOpenLogin != null)
          ListenableBuilder(
            listenable: AuthProvider(),
            builder: (context, _) {
              final auth = AuthProvider();
              final isLoggedIn = auth.isLoggedIn;
              final user = auth.currentUser;

              return Padding(
                padding: EdgeInsets.only(
                  right: isVerySmall ? AppSpacing.xs : AppSpacing.sm,
                ),
                child: IconButton(
                  tooltip: isLoggedIn ? 'Assessor Profile' : 'Sign In',
                  onPressed: () {
                    if (isLoggedIn) {
                      _showUserProfileSheet(context, user);
                    } else {
                      onOpenLogin!();
                    }
                  },
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: AppColors.textPrimary,
                    fixedSize: const Size(34, 34),
                    minimumSize: const Size(34, 34),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: const CircleBorder(
                      side: BorderSide(
                        color: AppColors.textPrimary,
                        width: 1.3,
                      ),
                    ),
                  ),
                  icon: Icon(
                    isLoggedIn
                        ? Icons.person_rounded
                        : Icons.person_outline_rounded,
                    size: 18,
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
