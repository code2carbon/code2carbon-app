import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../features/auth/providers/auth_provider.dart';
import '../features/attachments/providers/attachment_provider.dart';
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
import 'theme/app_colors.dart';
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

  @override
  void initState() {
    super.initState();
    _authProvider.addListener(_onAuthStateUpdated);
    _workspaceProvider.addListener(_onWorkspaceUpdated);
    _initSessionAndWorkspace();
  }

  Future<void> _initSessionAndWorkspace() async {
    await _authProvider.init();
    await _workspaceProvider.syncWithAuth(_authProvider);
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(deactivated),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
          ),
        );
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(linkErr),
            backgroundColor: AppColors.error,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 6),
          ),
        );
      });
    }

    if (_authProvider.pendingPasswordRecovery && !_recoverySheetShown) {
      _recoverySheetShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (context) => const SetNewPasswordSheet(),
        );
        _recoverySheetShown = false;
      });
    }
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _openPdfPreview() {
    if (_workspaceProvider.hasActiveWorkspace &&
        !_workspaceProvider.canView(AppModule.reports)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your role does not allow viewing reports.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const PdfPreviewScreen(),
      ),
    );
  }

  void _openTeamManagement() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const TeamManagementScreen(),
      ),
    );
  }

  void _openReportHistory() {
    if (_workspaceProvider.hasActiveWorkspace &&
        !_workspaceProvider.canView(AppModule.reports)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your role does not allow viewing reports.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const ReportHistoryScreen(),
      ),
    );
  }

  void _showEcoBotModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const EcoBotChatDrawer(),
    );
  }

  void _showLoginDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AuthModalSheet(),
    );
  }

  void _showEsgAuditModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const EsgAuditSimulatorSheet(),
    );
  }

  void _showWorkspaceSwitcher() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Loading institution workspace...'),
                    ],
                  ),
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
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(
                        color: AppColors.borderSubtle.withValues(alpha: 0.6),
                        width: 1,
                      ),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: NavigationBar(
                      selectedIndex: _currentIndex,
                      onDestinationSelected: _onTabTapped,
                      backgroundColor: Colors.white,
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
                          selectedIcon: Icon(Icons.trending_down_rounded,
                              color: AppColors.primary),
                          label: 'Planner',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.bar_chart_outlined),
                          selectedIcon: Icon(Icons.bar_chart_rounded,
                              color: AppColors.primary),
                          label: 'Dashboard',
                        ),
                        NavigationDestination(
                          icon: Icon(Icons.calculate_outlined),
                          selectedIcon: Icon(Icons.calculate_rounded,
                              color: AppColors.primary),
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
                      elevation: 3,
                      extendedPadding:
                          const EdgeInsets.symmetric(horizontal: 20),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      icon: const Icon(Icons.calculate_rounded, size: 19),
                      label: Text(
                        'Open Calculator',
                        style: GoogleFonts.inter(
                            fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    )
                  : null,
        );
      },
    );
  }

  Widget _buildAppDrawer() {
    return Drawer(
      backgroundColor: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            // Brand & User Profile Header
            ListenableBuilder(
              listenable: Listenable.merge([_authProvider, _workspaceProvider]),
              builder: (context, _) {
                final auth = _authProvider;
                final user = auth.currentUser;
                final isLoggedIn = auth.isLoggedIn;
                final activeInst = _workspaceProvider.activeInstitution;
                final subtitle = !isLoggedIn
                    ? 'Tap to sign in'
                    : (activeInst != null
                        ? '${activeInst.name} (${(_workspaceProvider.activeRole ?? 'member').toUpperCase()})'
                        : 'Setup Institution Workspace');

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryLight,
                    border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(7),
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(Icons.eco_rounded, color: Colors.white, size: 22),
                          ),
                          const SizedBox(width: 10),
                          RichText(
                            text: TextSpan(
                              style: AppTypography.displaySmall.copyWith(fontSize: 19),
                              children: const [
                                TextSpan(
                                  text: 'Code2',
                                  style: TextStyle(
                                    color: AppColors.dark,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                TextSpan(
                                  text: 'Carbon',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Account status chip
                      InkWell(
                        onTap: () {
                          Navigator.pop(context);
                          if (!isLoggedIn) {
                            _showLoginDialog();
                          } else if (_workspaceProvider.hasActiveWorkspace) {
                            _showWorkspaceSwitcher();
                          }
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: isLoggedIn ? AppColors.primary : AppColors.darkSlate,
                                child: Icon(
                                  isLoggedIn ? Icons.verified_user_rounded : Icons.person_outline_rounded,
                                  color: Colors.white,
                                  size: 15,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      isLoggedIn ? user.name : 'Guest Assessor',
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.dark,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      subtitle,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isLoggedIn ? AppColors.textSecondary : AppColors.primary,
                                        fontWeight: isLoggedIn ? FontWeight.w400 : FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                isLoggedIn ? Icons.chevron_right_rounded : Icons.login_rounded,
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Navigation Items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                children: [
                  _DrawerItem(
                    icon: Icons.home_rounded,
                    title: 'Home Hub',
                    isSelected: _currentIndex == 0,
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(0);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.trending_down_rounded,
                    title: 'Net-Zero Planner',
                    isSelected: _currentIndex == 1,
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(1);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.bar_chart_rounded,
                    title: 'Analytics Dashboard',
                    isSelected: _currentIndex == 2,
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(2);
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.calculate_rounded,
                    title: 'Carbon Calculator',
                    isSelected: _currentIndex == 3,
                    onTap: () {
                      Navigator.pop(context);
                      _onTabTapped(3);
                    },
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: AppColors.borderDivider),
                  ),
                  if (_authProvider.isLoggedIn &&
                      _workspaceProvider.hasActiveWorkspace &&
                      _workspaceProvider.canView(AppModule.members))
                    _DrawerActionItem(
                      icon: Icons.groups_rounded,
                      iconColor: AppColors.primaryDark,
                      title: 'Team & Permissions',
                      badge: _workspaceProvider.canManageMembers ? 'Manage' : 'View',
                      onTap: () {
                        Navigator.pop(context);
                        _openTeamManagement();
                      },
                    ),
                  _DrawerActionItem(
                    icon: Icons.auto_awesome_rounded,
                    iconColor: AppColors.aiIndigo,
                    title: 'EcoBot AI Assistant',
                    badge: 'AI Active',
                    onTap: () {
                      Navigator.pop(context);
                      _showEcoBotModal();
                    },
                  ),
                  _DrawerActionItem(
                    icon: Icons.verified_outlined,
                    iconColor: AppColors.secondary,
                    title: 'ESG Audit Simulator',
                    badge: 'Simulator',
                    onTap: () {
                      Navigator.pop(context);
                      _showEsgAuditModal();
                    },
                  ),
                  _DrawerActionItem(
                    icon: Icons.picture_as_pdf_outlined,
                    iconColor: const Color(0xFFDC2626),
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
                      iconColor: AppColors.primaryDark,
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

            // Bottom institutional footer
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.borderSubtle)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield_rounded, size: 16, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'ISO 14064-1 & GHG Protocol Aligned',
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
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
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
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
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        leading: Icon(
          icon,
          color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
          size: 22,
        ),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppColors.primaryDark : AppColors.dark,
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
  final Color iconColor;
  final String title;
  final String badge;
  final VoidCallback onTap;

  const _DrawerActionItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: AppColors.dark,
        ),
      ),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          badge,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: iconColor,
          ),
        ),
      ),
      onTap: onTap,
      dense: true,
    );
  }
}
