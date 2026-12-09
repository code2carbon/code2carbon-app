import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import 'home_section_header.dart';

class GovernanceSecurityWidget extends StatelessWidget {
  const GovernanceSecurityWidget({super.key});

  static const _items = [
    (
      title: 'Institution Data Security',
      desc:
          'All data encrypted in transit (TLS 1.3) and at rest (AES-256). Segmented by tenant with zero cross-institution exposure.',
      icon: Icons.lock_outline_rounded,
    ),
    (
      title: 'Role-Based Access Control',
      desc:
          'Granular permissions for administrators, sustainability officers, department heads, and auditors.',
      icon: Icons.admin_panel_settings_outlined,
    ),
    (
      title: 'Encrypted Records',
      desc:
          'Utility bills, invoices, and activity logs are stored as encrypted records within your compliance boundary.',
      icon: Icons.receipt_long_outlined,
    ),
    (
      title: 'Full Audit Trail',
      desc:
          'Every data entry, edit, calculation, and report export is logged with timestamp and user attribution.',
      icon: Icons.history_edu_rounded,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const HomeSectionHeader(
          eyebrow: 'TRUST & SECURITY',
          title: 'Institution-Grade Data Governance',
          accentEndColor: Color(0xFF0D9488),
        ),
        const SizedBox(height: AppSpacing.md + 2),
        for (int index = 0; index < _items.length; index++) ...[
          _GovernanceRow(item: _items[index]),
          if (index + 1 < _items.length)
            const Divider(
              height: AppSpacing.lg,
              color: AppColors.borderDivider,
            ),
        ],
      ],
    );
  }
}

class _GovernanceRow extends StatelessWidget {
  final ({String title, String desc, IconData icon}) item;

  const _GovernanceRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(AppRadius.sm + 2),
          ),
          child: Icon(item.icon, color: AppColors.primaryDark, size: 19),
        ),
        const SizedBox(width: AppSpacing.sm + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: AppTypography.labelLarge.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                item.desc,
                style: AppTypography.bodySmall.copyWith(height: 1.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
