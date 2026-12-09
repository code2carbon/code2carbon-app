import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';

class FooterWidget extends StatelessWidget {
  const FooterWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.dark,
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.eco_rounded,
                color: Color(0xFF10B981),
                size: 22,
              ),
              const SizedBox(width: AppSpacing.xs),
              RichText(
                text: TextSpan(
                  style: AppTypography.displaySmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                  children: const [
                    TextSpan(text: 'Code2'),
                    TextSpan(
                      text: 'Carbon',
                      style: TextStyle(color: Color(0xFF10B981)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '"Small actions create a greener future."',
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.88),
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: AppSpacing.xs - 2),
          Text(
            'An academic research portal focused on localized carbon indices and smart consumption models.',
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.65),
              height: 1.5,
            ),
          ),
          const Divider(color: Colors.white24, height: AppSpacing.xl),
          Text(
            'CONTACT & RESEARCH',
            style: AppTypography.sectionBadge.copyWith(
              color: const Color(0xFF86EFAC),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          const _ContactRow(
            icon: Icons.email_outlined,
            text: 'code2carbon@gmail.com',
          ),
          const SizedBox(height: AppSpacing.xs),
          const _ContactRow(
            icon: Icons.location_on_outlined,
            text: 'Pimpri Chinchwad College Of Engineering, Nigdi',
          ),
          const SizedBox(height: AppSpacing.xs),
          const _ContactRow(
            icon: Icons.phone_outlined,
            text: '+91 98765 43210',
          ),
          const Divider(color: Colors.white24, height: AppSpacing.xl),
          Center(
            child: Text(
              '© 2026 Code2Carbon Platform.\nDeveloped for the Environmental Sciences Research Project.\nAll rights reserved.',
              style: AppTypography.meta.copyWith(
                color: Colors.white.withValues(alpha: 0.58),
                height: 1.45,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _ContactRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70, size: 16),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            text,
            style: AppTypography.bodySmall.copyWith(
              color: Colors.white.withValues(alpha: 0.86),
            ),
          ),
        ),
      ],
    );
  }
}
