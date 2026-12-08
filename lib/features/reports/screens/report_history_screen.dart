import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.message ?? 'Could not create signed download URL.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    final opened = await launchUrl(
      Uri.parse(res.url!),
      mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.externalApplication,
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open PDF URL.'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _finalizeDraft(InstitutionReport report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Finalize Report v${report.versionNumber}?'),
        content: const Text(
          'Finalized reports become immutable and cannot be modified or deleted. To make edits later, generate a new version.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Finalize'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final res = await _reportProvider.finalizeReport(report);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Done'),
        backgroundColor: res.success ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _deleteDraft(InstitutionReport report) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Draft v${report.versionNumber}?'),
        content: Text('Delete "${report.reportTitle}" from report history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    final res = await _reportProvider.deleteDraftReport(report);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Deleted.'),
        backgroundColor: res.success ? AppColors.primary : AppColors.error,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
        title: const Text(
          'Audit Report Archive',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.dark,
        elevation: 1,
        actions: [
          IconButton(
            tooltip: 'Refresh history',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _reportProvider.load,
          ),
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
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.picture_as_pdf_rounded),
              label: const Text('Generate Report'),
            )
          : null,
      body: ListenableBuilder(
        listenable: Listenable.merge([_workspace, _reportProvider]),
        builder: (context, _) {
          if (!_workspace.hasActiveWorkspace) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Sign in and select an institution workspace to access archived audit reports.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (_reportProvider.isLoading && !_reportProvider.hasLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          if (_reportProvider.errorMessage != null &&
              _reportProvider.reports.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _reportProvider.errorMessage!,
                      style: const TextStyle(color: AppColors.error),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _reportProvider.load,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final reports = _reportProvider.reports;
          if (reports.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.history_edu_rounded,
                      size: 48,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No Archived PDF Reports Yet',
                      style: AppTypography.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Generate and archive a draft or finalized PDF report from your verified calculation snapshot.',
                      style: AppTypography.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _reportProvider.load,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: reports.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final r = reports[index];
                final dateStr = r.createdAt != null
                    ? DateFormat('MMM d, yyyy · HH:mm')
                        .format(r.createdAt!.toLocal())
                    : 'Archived';

                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: r.isFinalized
                          ? AppColors.primary.withValues(alpha: 0.35)
                          : AppColors.borderSubtle,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'v${r.versionNumber}',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.dark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: r.isFinalized
                                  ? const Color(0xFFD1FAE5)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  r.isFinalized
                                      ? Icons.lock_outline_rounded
                                      : Icons.edit_note_rounded,
                                  size: 12,
                                  color: r.isFinalized
                                      ? const Color(0xFF065F46)
                                      : const Color(0xFF92400E),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  r.isFinalized ? 'FINALIZED' : 'DRAFT',
                                  style: GoogleFonts.inter(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: r.isFinalized
                                        ? const Color(0xFF065F46)
                                        : const Color(0xFF92400E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Text(
                            r.formattedSize,
                            style: AppTypography.bodySmall.copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        r.reportTitle,
                        style: GoogleFonts.inter(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${r.periodName} · Net ${r.netTons.toStringAsFixed(2)} tCO₂e · ${r.factorVersion} / ${r.calculationVersion}',
                        style: AppTypography.bodySmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Generated: $dateStr',
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _downloadReport(r),
                              icon: const Icon(Icons.download_rounded, size: 17),
                              label: const Text('Open PDF'),
                            ),
                          ),
                          if (r.isDraft && canUpdate) ...[
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              onPressed: _reportProvider.isArchiving
                                  ? null
                                  : () => _finalizeDraft(r),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.verified_outlined, size: 16),
                              label: const Text('Finalize'),
                            ),
                          ],
                          if (r.isDraft && canDelete) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              tooltip: 'Delete Draft',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                              ),
                              onPressed: _reportProvider.isArchiving
                                  ? null
                                  : () => _deleteDraft(r),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

