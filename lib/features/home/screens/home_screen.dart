import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../widgets/about_pillars_widget.dart';
import '../widgets/capabilities_grid_widget.dart';
import '../widgets/footer_widget.dart';
import '../widgets/governance_security_widget.dart';
import '../widgets/hero_banner_widget.dart';
import '../widgets/methodology_timeline_widget.dart';
import '../widgets/standards_grid_widget.dart';
import '../widgets/stats_overview_widget.dart';

class HomeScreen extends StatefulWidget {
  final VoidCallback onNavigateToCalculator;

  const HomeScreen({
    super.key,
    required this.onNavigateToCalculator,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _methodologyKey = GlobalKey();

  void _scrollToMethodology() {
    final targetContext = _methodologyKey.currentContext;
    if (targetContext == null) return;
    final disableMotion = MediaQuery.disableAnimationsOf(targetContext);
    Scrollable.ensureVisible(
      targetContext,
      duration: disableMotion
          ? Duration.zero
          : const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
      padding: AppSpacing.screenPadding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeroBannerWidget(
                onExplore: widget.onNavigateToCalculator,
                onMethodology: _scrollToMethodology,
              ),
              const _SectionDivider(),
              const StandardsGridWidget(),
              const _SectionDivider(),
              const AboutPillarsWidget(),
              const _SectionDivider(),
              const StatsOverviewWidget(),
              const _SectionDivider(),
              KeyedSubtree(
                key: _methodologyKey,
                child: const MethodologyTimelineWidget(),
              ),
              const _SectionDivider(),
              const CapabilitiesGridWidget(),
              const _SectionDivider(),
              const GovernanceSecurityWidget(),
              const _SectionDivider(),
              const FooterWidget(),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Divider(
        height: 1,
        thickness: 1,
        color: AppColors.borderDivider,
      ),
    );
  }
}
