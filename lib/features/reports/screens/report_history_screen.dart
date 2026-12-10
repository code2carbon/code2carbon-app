import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/institution_report_model.dart';
import '../providers/report_provider.dart';
import 'pdf_preview_screen.dart';

/// Displays archived PDF audit reports & immutable versions for the active institution.
class ReportHistoryScreen extends StatefulWidget {
  const ReportHistoryScreen({super.key});

  @override
  State<ReportHistoryScreen> createState() => _ReportHistoryScreenState();
}

class _ReportHistoryScreenState extends State<ReportHistoryScreen> {
  final _workspace = WorkspaceProvider();
  final _reportProvider = ReportProvider();

  @override
  void initState() {
    super.initState();
    if (_workspace.hasActiveWorkspace) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _reportProvider.syncWithWorkspace(_workspace, forceRefresh: true);
        }
      });
    }
  }

  Future<void> _downloadReport(InstitutionReport report) async {
    final res = await _reportProvider.getDownloadUrl(report);
    if (!mounted) return;
    if (!res.success || res.url == null) {
      AppSnackBar.error(
        context,
        res.message ?? 'Could not create signed download URL.',
      );
      return;
    }
    final opened = await launchUrl(
      Uri.parse(res.url!),
      mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      AppSnackBar.error(context, 'Could not open PDF URL.');
    }
  }

  Future<void> _finalizeDraft(InstitutionReport report) async {
    final confirm = await AppConfirmDialog.show(
      context,
      title: 'Finalize Report v${report.versionNumber}?',
      message:
          'Finalized reports become immutable and cannot be modified or deleted. To make edits later, generate a new version.',
      confirmLabel: 'Finalize',
    );
    if (!confirm || !mounted) return;

    final res = await _reportProvider.finalizeReport(report);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Report finalized.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to finalize report.');
    }
  }

  Future<void> _deleteDraft(InstitutionReport report) async {
    final confirm = await AppConfirmDialog.show(
      context,
      title: 'Delete Draft v${report.versionNumber}?',
      message: 'Delete "${report.reportTitle}" from report history?',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirm || !mounted) return;

    final res = await _reportProvider.deleteDraftReport(report);
    if (!mounted) return;
    if (res.success) {
      AppSnackBar.success(context, res.message ?? 'Draft deleted.');
    } else {
      AppSnackBar.error(context, res.message ?? 'Failed to delete draft.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = _workspace.hasActiveWorkspace &&
        _workspace.canCreate(AppModule.reports);
    final canUpdate = _workspace.canUpdate(AppModule.reports);
    final canDelete = _workspace.canDelete(AppModule.reports);

    return Scaffold(
      backgroundColor: AppColors.lightBg,
      appBar: AppBar(
        title: Text(
          'Audit Report Archive',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        backgroundColor: AppColors.cardBg,
        foregroundColor: AppColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.borderSubtle),
        ),
        actions: [
          AppIconButton(
            tooltip: 'Refresh history',
            icon: Icons.refresh_rounded,
            color: AppColors.textPrimary,
            onPressed: _reportProvider.load,
          ),
          const SizedBox(width: AppSpacing.xxs),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PdfPreviewScreen()),
                );
              },
              elevation: 0,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              icon: const Icon(Icons.picture_as_pdf_rounded, size: 19),
              label: Text('Generate Report', style: AppTypography.button),
            )
          : null,
      body: ListenableBuilder(
        listenable: Listenable.merge([_workspace, _reportProvider]),
        builder: (context, _) {
          if (!_workspace.hasActiveWorkspace) {
            return const AppStateView.empty(
              icon: Icons.history_edu_rounded,
              title: 'Workspace Required',
              message:
                  'Sign in and select an institution workspace to access archived audit reports.',
            );
          }

          if (_reportProvider.isLoading && !_reportProvider.hasLoaded) {
            return const AppStateView.loading(
              title: 'Loading archived reports...',
            );
          }

          if (_reportProvider.errorMessage != null &&
              _reportProvider.reports.isEmpty) {
            return AppStateView.error(
              title: 'Unable to Load Archive',
              message: _reportProvider.errorMessage!,
              actionLabel: 'Retry',
              onAction: _reportProvider.load,
            );
          }

          final reports = _reportProvider.reports;
          if (reports.isEmpty) {
            return const AppStateView.empty(
              icon: Icons.history_edu_rounded,
              title: 'No Archived PDF Reports Yet',
              message:
                  'Generate and archive a draft or finalized PDF report from your verified calculation snapshot.',
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _reportProvider.load,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: ListView.separated(
                  padding: AppSpacing.screenPadding,
                  itemCount: reports.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final r = reports[index];
                    return _ReportArchiveCard(
                      report: r,
                      canUpdate: canUpdate,
                      canDelete: canDelete,
                      isBusy: _reportProvider.isArchiving,
                      onDownload: () => _downloadReport(r),
                      onFinalize: () => _finalizeDraft(r),
                      onDelete: () => _deleteDraft(r),
                    );
                  },
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ReportArchiveCard extends StatelessWidget {
  final InstitutionReport report;
  final bool canUpdate;
  final bool canDelete;
  final bool isBusy;
  final VoidCallback onDownload;
  final VoidCallback onFinalize;
  final VoidCallback onDelete;

  const _ReportArchiveCard({
    required this.report,
    required this.canUpdate,
    required this.canDelete,
    required this.isBusy,
    required this.onDownload,
    required this.onFinalize,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final dateStr = report.createdAt != null
        ? DateFormat('MMM d, yyyy · HH:mm')
            .format(report.createdAt!.toLocal())
        : 'Archived';

    return AppCard(
      backgroundColor: AppColors.cardBg,
      borderColor: report.isFinalized
          ? AppColors.primary.withValues(alpha: 0.35)
          : AppColors.borderSubtle,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppBadge(
                label: 'v${report.versionNumber}',
                tone: AppBadgeTone.neutral,
              ),
              const SizedBox(width: AppSpacing.xs),
              AppBadge(
                label: report.isFinalized ? 'FINALIZED' : 'DRAFT',
                tone: report.isFinalized
                    ? AppBadgeTone.success
                    : AppBadgeTone.warning,
                icon: report.isFinalized
                    ? Icons.lock_outline_rounded
                    : Icons.edit_note_rounded,
              ),
              const Spacer(),
              Text(
                report.formattedSize,
                style: AppTypography.meta,
              ),
            ],
          ),
          const Divider(
            height: AppSpacing.md + 4,
            color: AppColors.borderDivider,
          ),
          Text(
            report.reportTitle,
            style: AppTypography.titleMedium.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            '${report.periodName} · Net ${report.netTons.toStringAsFixed(2)} tCO₂e · ${report.factorVersion} / ${report.calculationVersion}',
            style: AppTypography.bodySmall,
          ),
          const SizedBox(height: 2),
          Text(
            'Generated: $dateStr',
            style: AppTypography.meta,
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 330;
              final openBtn = AppButton.outlined(
                label: 'Open PDF',
                icon: Icons.download_rounded,
                expand: isCompact,
                onPressed: onDownload,
              );
              final finalizeBtn = report.isDraft && canUpdate
                  ? AppButton.primary(
                      label: 'Finalize',
                      icon: Icons.verified_outlined,
                      expand: isCompact,
                      onPressed: isBusy ? null : onFinalize,
                    )
                  : null;
              final deleteBtn = report.isDraft && canDelete
                  ? AppIconButton(
                      tooltip: 'Delete Draft',
                      icon: Icons.delete_outline_rounded,
                      color: AppColors.error,
                      backgroundColor: const Color(0xFFFDEDEC),
                      onPressed: isBusy ? null : onDelete,
                    )
                  : null;

              if (isCompact && finalizeBtn != null) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    openBtn,
                    const SizedBox(height: AppSpacing.xs),
                    Row(
                      children: [
                        Expanded(child: finalizeBtn),
                        if (deleteBtn != null) ...[
                          const SizedBox(width: AppSpacing.xs),
                          deleteBtn,
                        ],
                      ],
                    ),
                  ],
                );
              }

              return Row(
                children: [
                  Expanded(child: openBtn),
                  if (finalizeBtn != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(child: finalizeBtn),
                  ],
                  if (deleteBtn != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    deleteBtn,
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
