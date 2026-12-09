import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_spacing.dart';
import '../../app/theme/app_typography.dart';
import 'app_buttons.dart';

enum AppBadgeTone { neutral, primary, success, warning, error, info }

/// Uniform status or information pill badge.
class AppBadge extends StatelessWidget {
  final String label;
  final AppBadgeTone tone;
  final IconData? icon;

  const AppBadge({
    super.key,
    required this.label,
    this.tone = AppBadgeTone.neutral,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;

    switch (tone) {
      case AppBadgeTone.primary:
      case AppBadgeTone.success:
        bg = AppColors.primaryLight;
        fg = AppColors.primaryDark;
        break;
      case AppBadgeTone.warning:
        bg = const Color(0xFFFEF7EC);
        fg = const Color(0xFF9C6818);
        break;
      case AppBadgeTone.error:
        bg = const Color(0xFFFDEDEC);
        fg = const Color(0xFFA93226);
        break;
      case AppBadgeTone.info:
        bg = AppColors.secondaryLight;
        fg = AppColors.secondaryDark;
        break;
      case AppBadgeTone.neutral:
        bg = AppColors.surfaceSubtle;
        fg = AppColors.textSecondary;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm - 2,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: AppSpacing.xxs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.meta.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum AppStateKind { loading, empty, error }

/// Unified loading, empty, and error state view.
class AppStateView extends StatelessWidget {
  final AppStateKind kind;
  final String title;
  final String? message;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  const AppStateView.loading({
    super.key,
    this.title = 'Loading...',
    this.message,
  })  : kind = AppStateKind.loading,
        icon = null,
        actionLabel = null,
        onAction = null;

  const AppStateView.empty({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  }) : kind = AppStateKind.empty;

  const AppStateView.error({
    super.key,
    required this.title,
    this.message,
    this.icon = Icons.error_outline_rounded,
    this.actionLabel = 'Retry',
    this.onAction,
  }) : kind = AppStateKind.error;

  @override
  Widget build(BuildContext context) {
    if (kind == AppStateKind.loading) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(title, style: AppTypography.bodyMedium),
              if (message != null) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  message!,
                  style: AppTypography.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      );
    }

    final isError = kind == AppStateKind.error;
    final tint = isError ? AppColors.error : AppColors.textMuted;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xl,
        vertical: AppSpacing.xxl,
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: isError ? const Color(0xFFFDEDEC) : AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Icon(
                icon ?? Icons.info_outline_rounded,
                size: 26,
                color: tint,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: AppTypography.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message != null && message!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                message!,
                style: AppTypography.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppButton.outlined(
                label: actionLabel!,
                onPressed: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Consistent confirmation dialog helper.
class AppConfirmDialog {
  AppConfirmDialog._();

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmLabel = 'Confirm',
    String cancelLabel = 'Cancel',
    bool destructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          AppButton.text(
            label: cancelLabel,
            onPressed: () => Navigator.pop(ctx, false),
          ),
          destructive
              ? AppButton.destructive(
                  label: confirmLabel,
                  onPressed: () => Navigator.pop(ctx, true),
                )
              : AppButton(
                  label: confirmLabel,
                  onPressed: () => Navigator.pop(ctx, true),
                ),
        ],
      ),
    );
    return result == true;
  }
}

/// Standardized bottom sheet shell with drag handle, SafeArea, and smooth open.
class AppBottomSheet extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget child;
  final bool scrollable;

  const AppBottomSheet({
    super.key,
    this.title,
    this.subtitle,
    required this.child,
    this.scrollable = true,
  });

  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    bool isScrollControlled = true,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      useSafeArea: true,
      backgroundColor: AppColors.cardBg,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: builder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.90;
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            width: 42,
            height: 4,
            margin: const EdgeInsets.only(bottom: AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.textMuted.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          ),
        ),
        if (title != null) ...[
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title!, style: AppTypography.titleMedium),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(subtitle!, style: AppTypography.bodySmall),
                    ],
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(height: AppSpacing.lg, color: AppColors.borderDivider),
        ],
        child,
      ],
    );

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      child: Material(
        color: AppColors.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: AppSpacing.sheetPadding,
              child: scrollable ? SingleChildScrollView(child: content) : content,
            ),
          ),
        ),
      ),
    );
  }
}

/// Consistent snackbar feedback helpers.
class AppSnackBar {
  AppSnackBar._();

  static void show(
    BuildContext context,
    String message, {
    AppBadgeTone tone = AppBadgeTone.neutral,
    SnackBarAction? action,
  }) {
    final Color bg;
    switch (tone) {
      case AppBadgeTone.success:
      case AppBadgeTone.primary:
        bg = AppColors.primaryDark;
        break;
      case AppBadgeTone.error:
        bg = AppColors.error;
        break;
      case AppBadgeTone.warning:
        bg = const Color(0xFF9C6818);
        break;
      case AppBadgeTone.info:
        bg = AppColors.secondaryDark;
        break;
      case AppBadgeTone.neutral:
        bg = AppColors.dark;
        break;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            message,
            style: AppTypography.bodyMedium.copyWith(color: Colors.white),
          ),
          backgroundColor: bg,
          behavior: SnackBarBehavior.floating,
          action: action,
        ),
      );
  }

  static void success(BuildContext context, String message,
          {SnackBarAction? action}) =>
      show(context, message, tone: AppBadgeTone.success, action: action);

  static void error(BuildContext context, String message) =>
      show(context, message, tone: AppBadgeTone.error);
}

