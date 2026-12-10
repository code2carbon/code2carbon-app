import 'package:flutter/material.dart';
import '../core/services/android_permissions_service.dart';
import '../features/attachments/providers/attachment_provider.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/auth/widgets/auth_modal_sheet.dart';
import '../features/auth/widgets/set_new_password_sheet.dart';
import '../features/calculator/providers/calculation_snapshot_provider.dart';
import '../features/calculator/providers/energy_provider.dart';
import '../features/calculator/providers/generator_provider.dart';
import '../features/calculator/providers/lpg_provider.dart';
import '../features/calculator/providers/paper_provider.dart';
import '../features/calculator/providers/solar_provider.dart';
import '../features/calculator/providers/tree_provider.dart';
import '../features/calculator/providers/vehicle_provider.dart';
import '../features/calculator/providers/waste_provider.dart';
import '../features/calculator/screens/calculator_screen.dart';
import '../features/chatbot/widgets/ecobot_chat_drawer.dart';
import '../features/dashboard/providers/dashboard_provider.dart';
import '../features/dashboard/screens/dashboard_screen.dart';
import '../features/dashboard/widgets/esg_audit_simulator_sheet.dart';
import '../features/home/screens/home_screen.dart';
import '../features/institutions/providers/workspace_provider.dart';
import '../features/institutions/screens/institution_onboarding_screen.dart';
import '../features/institutions/widgets/workspace_context_bar.dart';
import '../features/institutions/widgets/workspace_switcher_sheet.dart';
import '../features/members/models/member_models.dart';
import '../features/members/screens/team_management_screen.dart';
import '../features/planner/screens/net_zero_planner_screen.dart';
import '../features/reports/providers/report_provider.dart';
import '../features/reports/screens/pdf_preview_screen.dart';
import '../features/reports/screens/report_history_screen.dart';
import '../shared/widgets/custom_app_bar.dart';
import '../shared/widgets/design_system.dart';
import 'theme/app_colors.dart';
import 'theme/app_spacing.dart';
import 'theme/app_typography.dart';

class MainNavigationShell extends StatefulWidget {
  const MainNavigationShell({super.key});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;
  final _authProvider = AuthProvider();
  final _workspaceProvider = WorkspaceProvider();
  bool _recoverySheetShown = false;
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _authProvider.addListener(_onAuthStateUpdated);
    _workspaceProvider.addListener(_onWorkspaceUpdated);
    if (_workspaceProvider.hasActiveWorkspace) {
      _onWorkspaceUpdated();
    }
    _initSessionAndWorkspace();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AndroidPermissionsService.requestStartupPermissionsIfNeeded();
    });
  }

  Future<void> _initSessionAndWorkspace() async {
    await _authProvider.init();
    await _workspaceProvider.syncWithAuth(_authProvider);
    if (mounted && _workspaceProvider.hasActiveWorkspace) {
      _onWorkspaceUpdated();
    }
  }

  @override
  void dispose() {
    _authProvider.removeListener(_onAuthStateUpdated);
    _workspaceProvider.removeListener(_onWorkspaceUpdated);
    super.dispose();
  }

  void _onWorkspaceUpdated() {
    if (!mounted) return;
    VehicleProvider().syncWithWorkspace(_workspaceProvider);
    EnergyProvider().syncWithWorkspace(_workspaceProvider);
    GeneratorProvider().syncWithWorkspace(_workspaceProvider);
    LpgProvider().syncWithWorkspace(_workspaceProvider);
    PaperProvider().syncWithWorkspace(_workspaceProvider);
    SolarProvider().syncWithWorkspace(_workspaceProvider);
    TreeProvider().syncWithWorkspace(_workspaceProvider);
    WasteProvider().syncWithWorkspace(_workspaceProvider);
    CalculationSnapshotProvider().syncWithWorkspace(_workspaceProvider);
    DashboardProvider().syncWithWorkspace(_workspaceProvider);
    AttachmentProvider().syncWithWorkspace(_workspaceProvider);
    ReportProvider().syncWithWorkspace(_workspaceProvider);
    final deactivated = _workspaceProvider.deactivationMessage;
    if (deactivated != null) {
      _workspaceProvider.clearDeactivationMessage();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        AppSnackBar.error(context, deactivated);
      });
    }
  }

  void _onAuthStateUpdated() {
    if (!mounted) return;
    _workspaceProvider.syncWithAuth(_authProvider);
    final linkErr = _authProvider.recoveryLinkError;
    if (linkErr != null) {
      _authProvider.clearRecoveryLinkError();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        AppSnackBar.error(context, linkErr);
      });
    }

    if (_authProvider.pendingPasswordRecovery && !_recoverySheetShown) {
      _recoverySheetShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await AppBottomSheet.show<void>(
          context,
          builder: (context) => const SetNewPasswordSheet(),
        );
        _recoverySheetShown = false;
      });
    }
  }

  void _onTabTapped(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
    });
  }

  Future<void> _pushScreen(Widget screen) async {
    if (_isNavigating) return;
    _isNavigating = true;
    final disableMotion = MediaQuery.disableAnimationsOf(context);
    try {
      await Navigator.push<void>(
        context,
        PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => screen,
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
    } finally {
      _isNavigating = false;
    }
  }

  void _openPdfPreview() {
    if (_workspaceProvider.hasActiveWorkspace &&
        !_workspaceProvider.canView(AppModule.reports)) {
      AppSnackBar.error(context, 'Your role does not allow viewing reports.');
      return;
    }
    _pushScreen(const PdfPreviewScreen());
  }

  void _openTeamManagement() {
    _pushScreen(const TeamManagementScreen());
  }

  void _openReportHistory() {
    if (_workspaceProvider.hasActiveWorkspace &&
        !_workspaceProvider.canView(AppModule.reports)) {
      AppSnackBar.error(context, 'Your role does not allow viewing reports.');
      return;
    }
    _pushScreen(const ReportHistoryScreen());
  }

  void _showEcoBotModal() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const EcoBotChatDrawer(),
    );
  }

  void _showLoginDialog() {
    AppBottomSheet.show<void>(
      context,
      builder: (context) => const AuthModalSheet(),
    );
  }

  void _showEsgAuditModal() {
    AppBottomSheet.show<void>(
      context,
      builder: (context) => const EsgAuditSimulatorSheet(),
    );
  }

  void _showWorkspaceSwitcher() {
    AppBottomSheet.show<void>(
      context,
      builder: (context) => const WorkspaceSwitcherSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_authProvider, _workspaceProvider]),
      builder: (context, _) {
        final isLoggedIn = _authProvider.isLoggedIn;
        final isCheckingWorkspace = isLoggedIn &&
            _workspaceProvider.isLoading &&
            !_workspaceProvider.hasLoadedOnce;
        final needsOnboarding = isLoggedIn && _workspaceProvider.needsOnboarding;

        return Scaffold(
          backgroundColor: AppColors.lightBg,
          appBar: CustomAppBar(
            onOpenEcoBot: _showEcoBotModal,
            onOpenLogin: _showLoginDialog,
          ),
          drawer: _buildAppDrawer(),
          body: isCheckingWorkspace
              ? const AppStateView.loading(
                  title: 'Loading institution workspace...',
                  message: 'Syncing active membership & reporting period.',
                )
              : needsOnboarding
                  ? const InstitutionOnboardingScreen(allowClose: false)
                  : Column(
                      children: [
                        if (isLoggedIn && _workspaceProvider.hasActiveWorkspace)
                          WorkspaceContextBar(
                            onOpenSwitcher: _showWorkspaceSwitcher,
                          ),
                        Expanded(
                          child: IndexedStack(
                            index: _currentIndex,
                            children: [
                              HomeScreen(
                                onNavigateToCalculator: () => _onTabTapped(3),
                              ),
                              const NetZeroPlannerScreen(),
                              DashboardScreen(
                                onNavigateToCalculator: () => _onTabTapped(3),
                              ),
                              CalculatorScreen(
                                onOpenPdfReport: _openPdfPreview,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
          bottomNavigationBar: (isCheckingWorkspace || needsOnboarding)
              ? null
              : Container(
                  decoration: const BoxDecoration(
                    color: AppColors.cardBg,
                    border: Border(
                      top: BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: NavigationBar(
                      selectedIndex: _currentIndex,
                      onDestinationSelected: _onTabTapped,
                      backgroundColor: AppColors.cardBg,
                      elevation: 0,
                      indicatorColor: AppColors.primaryLight,
                      labelBehavior:
                          NavigationDestinationLabelBehavior.alwaysShow,
                      destinations: const [
                        NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon:
                              Icon(Icons.home_rounded, color: AppColors.primary),
                          label: 'Home',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.trending_down_outlined),
                          selectedIcon: Icon(
                            Icons.trending_down_rounded,
                            color: AppColors.primary,
                          ),
                          label: 'Planner',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.bar_chart_outlined),
                          selectedIcon: Icon(
                            Icons.bar_chart_rounded,
                            color: AppColors.primary,
                          ),
                          label: 'Dashboard',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.calculate_outlined),
                          selectedIcon: Icon(
                            Icons.calculate_rounded,
                            color: AppColors.primary,
                          ),
                          label: 'Calculator',
                        ),
                      ],
                    ),
                  ),
                ),
          floatingActionButton:
              (!isCheckingWorkspace && !needsOnboarding && _currentIndex == 0)
                  ? FloatingActionButton.extended(
                      onPressed: () => _onTabTapped(3),
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 1,
                      highlightElevation: 2,
                      extendedPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      icon: const Icon(Icons.calculate_outlined, size: 19),
                      label: Text('Open Calculator', style: AppTypography.button),
                    )
                  : null,
        );
      },
    );
  }

  Widget _buildAppDrawer() {
    return Drawer(
      backgroundColor: AppColors.cardBg,
      surfaceTintColor: Colors.transparent,
      child: SafeArea(
        child: Column(
          children: [
            // Brand & Active Workspace Header
            ListenableBuilder(
              listenable: Listenable.merge([_authProvider, _workspaceProvider]),
              builder: (context, _) {
                final user = _authProvider.currentUser;
                final isLoggedIn = _authProvider.isLoggedIn;
                final activeInst = _workspaceProvider.activeInstitution;
                final subtitle = !isLoggedIn
                    ? 'Tap to sign in'
                    : (activeInst != null
                        ? '${activeInst.name} (${(_workspaceProvider.activeRole ?? 'member').toUpperCase()})'
                        : 'Setup Institution Workspace');

                return Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: const BoxDecoration(
                    color: AppColors.lightBg,
                    border: Border(
                      bottom: BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: AppColors.cardBg,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: Image.asset(
                                'assets/images/app_logo_512.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.eco_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          RichText(
                            text: TextSpan(
                              style: AppTypography.displaySmall,
                              children: const [
                                TextSpan(
                                  text: 'Code2',
                                  style: TextStyle(color: AppColors.textPrimary),
                                ),
                                TextSpan(
                                  text: 'Carbon',
                                  style: TextStyle(color: AppColors.primary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      AppCard(
                        onTap: () {
                          Navigator.pop(context);
                          if (!isLoggedIn) {
                            _showLoginDialog();
                          } else if (_workspaceProvider.hasActiveWorkspace) {
                            _showWorkspaceSwitcher();
                          }
                        },
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs + 2,
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 15,
                              backgroundColor: isLoggedIn
                                  ? AppColors.primary
                                  : AppColors.darkSlate,
                              child: Icon(
                                isLoggedIn
                                    ? Icons.verified_user_outlined
                                    : Icons.person_outline_rounded,
                                color: Colors.white,
                                size: 16,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isLoggedIn ? user.name : 'Guest Assessor',
                                    style: AppTypography.labelLarge.copyWith(
                                      fontSize: 13.5,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    subtitle,
                                    style: AppTypography.meta.copyWith(
                                      color: isLoggedIn
                                          ? AppColors.textSecondary
                                          : AppColors.primary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isLoggedIn
                                  ? Icons.chevron_right_rounded
                                  : Icons.login_rounded,
                              size: 18,
                              color: AppColors.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Drawer Navigation Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                children: [
                  _DrawerItem(
                    icon: Icons.home_outlined,
                    selectedIcon: Icons.home_rounded,
                    title: 'Home Hub',
                    isSelected: _currentIndex == 0,
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(0);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.trending_down_outlined,
                    selectedIcon: Icons.trending_down_rounded,
                    title: 'Net-Zero Planner',
                    isSelected: _currentIndex == 1,
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(1);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.bar_chart_outlined,
                    selectedIcon: Icons.bar_chart_rounded,
                    title: 'Analytics Dashboard',
                    isSelected: _currentIndex == 2,
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(2);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.calculate_outlined,
                    selectedIcon: Icons.calculate_rounded,
                    title: 'Carbon Calculator',
                    isSelected: _currentIndex == 3,
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(3);
                    },
                  ),
                  const Divider(height: AppSpacing.lg),
                  if (_authProvider.isLoggedIn &&
                      _workspaceProvider.hasActiveWorkspace &&
                      _workspaceProvider.canView(AppModule.members))
                    _DrawerActionItem(
                      icon: Icons.groups_outlined,
                      tone: AppBadgeTone.primary,
                      title: 'Team & Permissions',
                      badge: _workspaceProvider.canManageMembers
                          ? 'Manage'
                          : 'View',
                      onTap: () {
                        Navigator.pop(context);
                        _openTeamManagement();
                      },
                    ),
                  _DrawerActionItem(
                    icon: Icons.auto_awesome_outlined,
                    tone: AppBadgeTone.primary,
                    title: 'EcoBot Assistant',
                    badge: 'Q&A',
                    onTap: () {
                      Navigator.pop(context);
                      _showEcoBotModal();
                    },
                  ),
                  _DrawerActionItem(
                    icon: Icons.verified_outlined,
                    tone: AppBadgeTone.info,
                    title: 'ESG Audit Readiness',
                    badge: 'Check',
                    onTap: () {
                      Navigator.pop(context);
                      _showEsgAuditModal();
                    },
                  ),
                  _DrawerActionItem(
                    icon: Icons.picture_as_pdf_outlined,
                    tone: AppBadgeTone.error,
                    title: 'Executive PDF Report',
                    badge: 'Export',
                    onTap: () {
                      Navigator.pop(context);
                      _openPdfPreview();
                    },
                  ),
                  if (_authProvider.isLoggedIn &&
                      _workspaceProvider.hasActiveWorkspace &&
                      _workspaceProvider.canView(AppModule.reports))
                    _DrawerActionItem(
                      icon: Icons.history_rounded,
                      tone: AppBadgeTone.neutral,
                      title: 'Report Archive & History',
                      badge: 'Archive',
                      onTap: () {
                        Navigator.pop(context);
                        _openReportHistory();
                      },
                    ),
                ],
              ),
            ),

            // Footer
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.borderSubtle)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.verified_outlined,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'ISO 14064-1 & GHG Protocol Aligned',
                      style: AppTypography.meta,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.selectedIcon,
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: isSelected ? AppColors.primaryLight : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          leading: Icon(
            isSelected ? selectedIcon : icon,
            color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
            size: 21,
          ),
          title: Text(
            title,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected ? AppColors.primaryDark : AppColors.textPrimary,
            ),
          ),
          onTap: onTap,
          dense: true,
        ),
      ),
    );
  }
}

class _DrawerActionItem extends StatelessWidget {
  final IconData icon;
  final AppBadgeTone tone;
  final String title;
  final String badge;
  final VoidCallback onTap;

  const _DrawerActionItem({
    required this.icon,
    required this.tone,
    required this.title,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      leading: Icon(icon, color: AppColors.textSecondary, size: 21),
      title: Text(
        title,
        style: AppTypography.bodyMedium.copyWith(
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
      trailing: AppBadge(label: badge, tone: tone),
      onTap: onTap,
      dense: true,
    );
  }
}
