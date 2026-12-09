import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';

/// Legacy helper retained for modules still awaiting per-screen form migration.
/// Uses global theme border/floating-label tokens so typography stays legible.
InputDecoration buildLedgerInputDeco(String label) {
  return InputDecoration(
    labelText: label,
    isDense: true,
    labelStyle: AppTypography.inputLabel.copyWith(fontSize: 13.5),
    floatingLabelStyle: AppTypography.inputFloatingLabel,
    filled: true,
    fillColor: AppColors.cardBg,
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
  );
}

/// Distinct card container for every individual activity ledger record.
class LedgerRecordCard extends StatelessWidget {
  final Widget child;
  final Color? borderColor;

  const LedgerRecordCard({
    super.key,
    required this.child,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.cardBg,
      borderColor: borderColor ?? AppColors.borderSubtle,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md - 2,
      ),
      child: child,
    );
  }
}

/// Single-line aligned top row for activity record cards: keeps badges on the
/// left and compact Edit / Delete action buttons vertically centered on one row.
class LedgerRecordHeaderRow extends StatelessWidget {
  final List<Widget> badges;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showBottomDivider;

  const LedgerRecordHeaderRow({
    super.key,
    required this.badges,
    this.onEdit,
    this.onDelete,
    this.showBottomDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final badgeWidgets = <Widget>[];
    for (var i = 0; i < badges.length; i++) {
      if (i > 0) badgeWidgets.add(const SizedBox(width: AppSpacing.xxs + 2));
      badgeWidgets.add(badges[i]);
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: badgeWidgets,
                ),
              ),
            ),
            if (onEdit != null || onDelete != null) ...[
              const SizedBox(width: AppSpacing.xs),
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (onEdit != null)
                    _LedgerCardActionIcon(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit record',
                      iconColor: AppColors.textPrimary,
                      backgroundColor: AppColors.surfaceSubtle,
                      onPressed: onEdit!,
                    ),
                  if (onEdit != null && onDelete != null)
                    const SizedBox(width: AppSpacing.xxs + 2),
                  if (onDelete != null)
                    _LedgerCardActionIcon(
                      icon: Icons.delete_outline_rounded,
                      tooltip: 'Delete record',
                      iconColor: AppColors.error,
                      backgroundColor: const Color(0xFFFDEDEC),
                      onPressed: onDelete!,
                    ),
                ],
              ),
            ],
          ],
        ),
        if (showBottomDivider)
          const Divider(
            height: AppSpacing.md + 2,
            color: AppColors.borderDivider,
          ),
      ],
    );
  }
}

class _LedgerCardActionIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color iconColor;
  final Color backgroundColor;
  final VoidCallback onPressed;

  const _LedgerCardActionIcon({
    required this.icon,
    required this.tooltip,
    required this.iconColor,
    required this.backgroundColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(AppRadius.sm + 2),
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(icon, size: 17, color: iconColor),
          ),
        ),
      ),
    );
  }
}

/// Consistent ledger screen header with module icon, scope caption, refresh,
/// and responsive Add Entry CTA.
class LedgerHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accentColor;
  final Color accentBackground;
  final String addLabel;
  final VoidCallback? onAdd;
  final VoidCallback? onRefresh;

  const LedgerHeader({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accentColor = AppColors.primary,
    this.accentBackground = AppColors.primaryLight,
    this.addLabel = 'Add Entry',
    this.onAdd,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 360;

        final addButton = onAdd == null
            ? null
            : AppButton(
                label: addLabel,
                icon: Icons.add_rounded,
                onPressed: onAdd,
                expand: isNarrow,
              );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accentBackground,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(icon, color: accentColor, size: 21),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: AppTypography.titleMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: AppTypography.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (onRefresh != null)
                  AppIconButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Refresh records',
                    onPressed: onRefresh,
                  ),
                if (!isNarrow && addButton != null) ...[
                  const SizedBox(width: AppSpacing.xxs),
                  addButton,
                ],
              ],
            ),
            if (isNarrow && addButton != null) ...[
              const SizedBox(height: AppSpacing.xs),
              addButton,
            ],
          ],
        );
      },
    );
  }
}

/// Semantic notice / error banner used at the top of ledger views.
class LedgerNoticeBanner extends StatelessWidget {
  final String message;
  final bool isError;
  final VoidCallback? onRetry;

  const LedgerNoticeBanner({
    super.key,
    required this.message,
    this.isError = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isError ? const Color(0xFFFDEDEC) : const Color(0xFFFEF7EC);
    final border = isError ? const Color(0xFFF5B7B1) : const Color(0xFFF9E1B4);
    final fg = isError ? const Color(0xFFA93226) : const Color(0xFF9C6818);
    final icon = isError ? Icons.error_outline_rounded : Icons.info_outline_rounded;

    return AppCard(
      backgroundColor: bg,
      borderColor: border,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: fg),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  message,
                  style: AppTypography.bodySmall.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: AppButton.outlined(
                label: 'Retry',
                icon: Icons.refresh_rounded,
                onPressed: onRetry,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class LedgerSummaryPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const LedgerSummaryPill({
    super.key,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.cardBg,
      borderColor: AppColors.borderSubtle,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 340;
          final labelRow = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

          final valueText = Text(
            value,
            textAlign: isCompact ? TextAlign.start : TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          );

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                labelRow,
                const SizedBox(height: AppSpacing.xxs),
                valueText,
              ],
            );
          }

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(flex: 2, child: labelRow),
              const SizedBox(width: AppSpacing.sm),
              Flexible(flex: 3, child: valueText),
            ],
          );
        },
      ),
    );
  }
}

class LedgerCalcBadge extends StatelessWidget {
  final String formula;
  final String result;
  final Color color;

  const LedgerCalcBadge({
    super.key,
    required this.formula,
    required this.result,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.lightBg,
        borderRadius: BorderRadius.circular(AppRadius.sm + 2),
        border: Border.all(color: AppColors.borderDivider),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              formula,
              style: AppTypography.meta.copyWith(
                color: AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            result,
            style: AppTypography.meta.copyWith(
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class LedgerEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback onAdd;
  final String buttonLabel;

  const LedgerEmptyState({
    super.key,
    required this.icon,
    required this.message,
    required this.onAdd,
    required this.buttonLabel,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.cardBg,
      borderColor: AppColors.borderSubtle,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, size: 24, color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            message,
            style: AppTypography.bodySmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton.outlined(
            label: buttonLabel,
            icon: Icons.add_rounded,
            onPressed: onAdd,
          ),
        ],
      ),
    );
  }
}

class LedgerAddMoreButton extends StatelessWidget {
  final VoidCallback onPressed;
  final String label;
  final Color color;

  const LedgerAddMoreButton({
    super.key,
    required this.onPressed,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppButton.secondary(
      label: label,
      icon: Icons.add_rounded,
      onPressed: onPressed,
      expand: true,
    );
  }
}

class LedgerCardDivider extends StatelessWidget {
  const LedgerCardDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(height: AppSpacing.sm);
  }
}
