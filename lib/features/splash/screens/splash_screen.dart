import 'package:flutter/material.dart';
import '../../../app/main_navigation_shell.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/services/supabase_service.dart';
import '../../../shared/widgets/design_system.dart';
import '../../auth/providers/auth_provider.dart';
import '../../institutions/providers/workspace_provider.dart';

/// Branded startup screen that runs real Supabase, Auth, and Workspace initialization
/// immediately after first frame render without artificial timers.
class SplashScreen extends StatefulWidget {
  final Duration duration;
  final bool autoNavigate;
  final Widget? nextScreen;
  final VoidCallback? onComplete;
  final Future<void> Function()? startupTask;

  const SplashScreen({
    super.key,
    this.duration = const Duration(milliseconds: 900),
    this.autoNavigate = true,
    this.nextScreen,
    this.onComplete,
    this.startupTask,
  });

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;

  bool _navigated = false;
  bool _isInitializing = true;
  String _statusText = 'Initializing CarbonTrack workspace...';
  String? _startupError;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: AppDurations.transition,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _entranceController.forward();

    if (widget.autoNavigate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _runStartupSequence();
      });
    } else {
      _isInitializing = false;
      _statusText = 'Ready';
    }
  }

  Future<void> _runStartupSequence() async {
    if (!mounted || _navigated) return;
    setState(() {
      _isInitializing = true;
      _startupError = null;
      _statusText = 'Connecting services...';
    });

    final disableMotion = MediaQuery.disableAnimationsOf(context);
    final minSplashWait = disableMotion
        ? Future<void>.value()
        : Future<void>.delayed(widget.duration);

    try {
      await Future.wait<void>([
        () async {
          if (widget.startupTask != null) {
            await widget.startupTask!();
            return;
          }
          if (!SupabaseService.isInitialized) {
            await SupabaseService.initialize();
          }

          if (!mounted || _navigated) return;
          setState(() => _statusText = 'Restoring session...');
          final auth = AuthProvider();
          await auth.init();

          if (!mounted || _navigated) return;
          if (auth.isLoggedIn) {
            setState(() => _statusText = 'Loading institution workspace...');
            await WorkspaceProvider().syncWithAuth(auth);
          }
        }(),
        minSplashWait,
      ]);

      if (!mounted || _navigated) return;
      _proceedToApp();
    } catch (e) {
      debugPrint('SplashScreen startup error: $e');
      if (!mounted || _navigated) return;
      setState(() {
        _isInitializing = false;
        _startupError =
            'Unable to complete startup sync. You can retry or continue in preview mode.';
        _statusText = 'Startup check interrupted';
      });
    }
  }

  void _proceedToApp() {
    if (_navigated || !mounted) return;
    _navigated = true;

    if (widget.onComplete != null) {
      widget.onComplete!();
      return;
    }

    final target = widget.nextScreen ?? const MainNavigationShell();
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => target,
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          if (disableMotion) return child;
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOut,
            ),
            child: child,
          );
        },
        transitionDuration:
            disableMotion ? Duration.zero : AppDurations.transition,
      ),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Scaffold(
      key: const Key('splash_screen'),
      backgroundColor: AppColors.lightBg,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with accessible Skip action
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  key: const Key('splash_skip_button'),
                  onPressed: _proceedToApp,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                  iconAlignment: IconAlignment.end,
                  label: const Text('Skip'),
                ),
              ),
            ),

            // Centered Brand Hero
            Expanded(
              child: Center(
                child: FadeTransition(
                  opacity: disableMotion
                      ? const AlwaysStoppedAnimation<double>(1.0)
                      : _fadeAnimation,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          key: const Key('splash_logo'),
                          width: 80,
                          height: 80,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.cardBg,
                            borderRadius: BorderRadius.circular(AppRadius.xl),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.asset(
                              'assets/images/app_logo_512.png',
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.eco_rounded,
                                color: AppColors.primary,
                                size: 40,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        const AppBadge(
                          label: 'INSTITUTIONAL CARBON ACCOUNTING',
                          tone: AppBadgeTone.primary,
                        ),
                        const SizedBox(height: AppSpacing.sm),

                        RichText(
                          key: const Key('splash_title'),
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: AppTypography.displayLarge,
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
                        const SizedBox(height: AppSpacing.xs),

                        Text(
                          'Carbon Footprint Emission Assessment Platform',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium,
                        ),
                        const SizedBox(height: AppSpacing.xl),

                        if (_isInitializing) ...[
                          const SizedBox(
                            width: 140,
                            child: ClipRRect(
                              borderRadius: BorderRadius.all(
                                Radius.circular(AppRadius.sm),
                              ),
                              child: LinearProgressIndicator(
                                minHeight: 3,
                                backgroundColor: AppColors.surfaceSubtle,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            _statusText,
                            style: AppTypography.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],

                        if (_startupError != null) ...[
                          AppCard(
                            backgroundColor: const Color(0xFFFDEDEC),
                            borderColor:
                                AppColors.error.withValues(alpha: 0.35),
                            child: Column(
                              children: [
                                Text(
                                  _startupError!,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                Row(
                                  children: [
                                    Expanded(
                                      child: AppButton.outlined(
                                        label: 'Preview Mode',
                                        onPressed: _proceedToApp,
                                      ),
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(
                                      child: AppButton.primary(
                                        label: 'Retry',
                                        onPressed: _runStartupSequence,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Standards Footer
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.lg,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.verified_outlined,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      'ISO 14064-1 & GHG Protocol Aligned',
                      style: AppTypography.meta.copyWith(
                        color: AppColors.textSecondary,
                      ),
                      textAlign: TextAlign.center,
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
