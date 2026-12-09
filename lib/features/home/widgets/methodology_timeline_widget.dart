import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import 'home_section_header.dart';

class MethodologyTimelineWidget extends StatefulWidget {
  const MethodologyTimelineWidget({super.key});

  @override
  State<MethodologyTimelineWidget> createState() =>
      _MethodologyTimelineWidgetState();
}

class _MethodologyTimelineWidgetState extends State<MethodologyTimelineWidget> {
  int _activeStep = 0;

  static const _steps = [
    (
      stepNum: '01',
      title: 'Data Collection',
      shortDesc: 'User logs energy bills, transport fuels, and paper usage.',
      deepTitle: 'Data Collection Deep-Dive',
      deepDesc:
          'Our engine ingests localized consumption variables via verified audit ledgers. Users log parameters including transport fuel, electricity meter units, LPG cylinders, and paper consumption. High security standards guarantee data is processed securely.',
      icon: Icons.cloud_download_outlined,
    ),
    (
      stepNum: '02',
      title: 'Emission Calculation',
      shortDesc: 'Maps inputs against verified carbon coefficients (CEA, IPCC).',
      deepTitle: 'Emission Calculation Factors',
      deepDesc:
          'The mathematical engine maps activity data against national conversion datasets. It multiplies transport kilometers by fuel coefficients, converts grid kWh using CEA baseline factors (0.792 kg/kWh), and computes LPG and paper footprints.',
      icon: Icons.calculate_outlined,
    ),
    (
      stepNum: '03',
      title: 'Statistical Analysis',
      shortDesc: 'Categorizes into Scopes 1, 2, 3 and ranks emission hotspots.',
      deepTitle: 'Statistical Breakdown & Benchmarks',
      deepDesc:
          'Calculated outputs are categorized strictly into Scope 1 (Direct), Scope 2 (Purchased energy), and Scope 3 (Value chain). Data aggregates into institutional per-capita and per-area intensity benchmarks.',
      icon: Icons.pie_chart_outline_rounded,
    ),
    (
      stepNum: '04',
      title: 'Actionable Reporting',
      shortDesc: 'Produces ISO 14064-1 reports and Net-Zero roadmaps.',
      deepTitle: 'Actionable Sustainability Plans',
      deepDesc:
          'The platform generates audit-ready accreditation reports aligned to ISO 14064-1 and the GHG Protocol. Context-aware engineering interventions guide institutions toward Net-Zero carbon neutrality.',
      icon: Icons.assignment_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final current = _steps[_activeStep];
    final disableMotion = MediaQuery.disableAnimationsOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeader(
          eyebrow: 'OUR PROCESS',
          title: 'Assessment Methodology',
          description:
              'Code2Carbon leverages environmental frameworks established by the IPCC, GHG Protocol, and ISO 14064-1 to guarantee analytical fidelity.',
        ),
        const SizedBox(height: AppSpacing.md + 2),

        for (int index = 0; index < _steps.length; index++) ...[
          _StepSelectorRow(
            stepNum: _steps[index].stepNum,
            title: _steps[index].title,
            shortDesc: _steps[index].shortDesc,
            isActive: _activeStep == index,
            onTap: () => setState(() => _activeStep = index),
          ),
          if (index + 1 < _steps.length) const SizedBox(height: AppSpacing.xs),
        ],

        const SizedBox(height: AppSpacing.md),

        // Deep-Dive Detail Card
        AnimatedSwitcher(
          duration: disableMotion ? Duration.zero : AppDurations.stateChange,
          child: AppCard(
            key: ValueKey<int>(_activeStep),
            backgroundColor: AppColors.primaryLight,
            borderColor: AppColors.primary.withValues(alpha: 0.25),
            padding: const EdgeInsets.all(AppSpacing.md + 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.cardBg,
                        borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                      ),
                      child: Icon(
                        current.icon,
                        color: AppColors.primaryDark,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        current.deepTitle,
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  current.deepDesc,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _StepSelectorRow extends StatelessWidget {
  final String stepNum;
  final String title;
  final String shortDesc;
  final bool isActive;
  final VoidCallback onTap;

  const _StepSelectorRow({
    required this.stepNum,
    required this.title,
    required this.shortDesc,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      backgroundColor: isActive ? AppColors.primaryLight : AppColors.cardBg,
      borderColor: isActive ? AppColors.primary : AppColors.borderSubtle,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary : AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppRadius.sm + 2),
            ),
            child: Center(
              child: Text(
                stepNum,
                style: AppTypography.labelMedium.copyWith(
                  color: isActive ? Colors.white : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.labelLarge.copyWith(
                    color: isActive
                        ? AppColors.primaryDark
                        : AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  shortDesc,
                  style: AppTypography.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Icon(
            isActive
                ? Icons.check_circle_rounded
                : Icons.chevron_right_rounded,
            color: isActive ? AppColors.primary : AppColors.textMuted,
            size: 20,
          ),
        ],
      ),
    );
  }
}
