import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../shared/widgets/design_system.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/attachment_model.dart';
import '../providers/attachment_provider.dart';

/// Compact pill button for activity cards showing attached bill/receipt count.
class RecordAttachmentsButton extends StatelessWidget {
  final String title;
  final String module;
  final String attachmentKind;
  final String relatedTable;
  final String relatedRecordId;
  final String? reportingPeriodId;

  const RecordAttachmentsButton({
    super.key,
    required this.title,
    required this.module,
    required this.attachmentKind,
    required this.relatedTable,
    required this.relatedRecordId,
    this.reportingPeriodId,
  });

  @override
  Widget build(BuildContext context) {
    final workspace = WorkspaceProvider();
    if (!workspace.canView(AppModule.attachments)) {
      return const SizedBox.shrink();
    }

    final provider = AttachmentProvider();
    return ListenableBuilder(
      listenable: provider,
      builder: (context, _) {
        final count =
            provider.attachmentsForRecord(relatedTable, relatedRecordId).length;
        final hasFiles = count > 0;

        return OutlinedButton.icon(
          onPressed: () {
            AppBottomSheet.show<void>(
              context,
              builder: (_) => RecordAttachmentsSheet(
                title: title,
                module: module,
                attachmentKind: attachmentKind,
                relatedTable: relatedTable,
                relatedRecordId: relatedRecordId,
                reportingPeriodId: reportingPeriodId,
              ),
            );
          },
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            minimumSize: const Size(0, 36),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            side: BorderSide(
              color: hasFiles
                  ? AppColors.primary.withValues(alpha: 0.45)
                  : AppColors.borderSubtle,
            ),
            backgroundColor:
                hasFiles ? AppColors.primaryLight : AppColors.surfaceSubtle,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm + 2),
            ),
          ),
          icon: Icon(
            hasFiles ? Icons.attach_file_rounded : Icons.upload_file_outlined,
            size: 15,
            color: hasFiles ? AppColors.primaryDark : AppColors.textSecondary,
          ),
          label: Text(
            hasFiles
                ? '$count Evidence File${count == 1 ? '' : 's'}'
                : 'Attach Proof / Bill',
            style: AppTypography.meta.copyWith(
              fontWeight: FontWeight.w600,
              color: hasFiles ? AppColors.primaryDark : AppColors.textPrimary,
            ),
          ),
        );
      },
    );
  }
}

/// Modal sheet to upload, preview via signed URL, and delete private files.
class RecordAttachmentsSheet extends StatefulWidget {
  final String title;
  final String module;
  final String attachmentKind;
  final String relatedTable;
  final String relatedRecordId;
  final String? reportingPeriodId;

  const RecordAttachmentsSheet({
    super.key,
    required this.title,
    required this.module,
    required this.attachmentKind,
    required this.relatedTable,
    required this.relatedRecordId,
    this.reportingPeriodId,
  });

  @override
  State<RecordAttachmentsSheet> createState() => _RecordAttachmentsSheetState();
}

class _RecordAttachmentsSheetState extends State<RecordAttachmentsSheet> {
  final _provider = AttachmentProvider();
  final _workspace = WorkspaceProvider();
  String? _statusError;
  bool _loadingSignedUrl = false;

  Future<void> _pickAndUpload() async {
    setState(() => _statusError = null);
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: InstitutionAttachment.allowedExtensions,
    );
    if (picked.isEmpty || !mounted) return;

    final file = picked.first;
    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final res = await _provider.uploadBytes(
      bucketId: AttachmentBuckets.activityEvidence,
      attachmentKind: widget.attachmentKind,
      module: widget.module,
      reportingPeriodId: widget.reportingPeriodId,
      relatedTable: widget.relatedTable,
      relatedRecordId: widget.relatedRecordId,
      fileName: file.name,
      bytes: bytes,
    );

    if (!mounted) return;
    if (!res.success) {
      setState(() => _statusError = res.message);
      return;
    }
    AppSnackBar.success(context, res.message ?? 'Evidence uploaded.');
  }

  Future<void> _openAttachment(InstitutionAttachment item) async {
    setState(() {
      _loadingSignedUrl = true;
      _statusError = null;
    });
    final res = await _provider.getSignedUrl(item);
    if (!mounted) return;
    setState(() => _loadingSignedUrl = false);

    if (!res.success || res.url == null) {
      setState(() => _statusError = res.message ?? 'Unable to create signed URL.');
      return;
    }

    if (item.isImage) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.xs,
                  AppSpacing.xs,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.fileName,
                        style: AppTypography.labelLarge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    AppIconButton(
                      icon: Icons.close_rounded,
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.borderDivider),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: Image.network(
                  res.url!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => Padding(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    child: Text(
                      'Failed to load image preview.',
                      style: AppTypography.bodySmall,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      final uri = Uri.parse(res.url!);
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (!mounted) return;
        setState(() => _statusError = 'Could not launch file viewer.');
      }
    }
  }

  Future<void> _deleteItem(InstitutionAttachment item) async {
    final res = await _provider.deleteAttachment(item);
    if (!mounted) return;
    if (!res.success) {
      setState(() => _statusError = res.message);
      return;
    }
    AppSnackBar.success(context, res.message ?? 'Attachment deleted.');
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = _workspace.canCreate(AppModule.attachments);
    final canDelete = _workspace.canDelete(AppModule.attachments);

    return ListenableBuilder(
      listenable: _provider,
      builder: (context, _) {
        final files = _provider.attachmentsForRecord(
          widget.relatedTable,
          widget.relatedRecordId,
        );

        return AppBottomSheet(
          title: 'Evidence & Bills',
          subtitle: widget.title,
          scrollable: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_statusError != null) ...[
                AppCard(
                  backgroundColor: const Color(0xFFFDEDEC),
                  borderColor: const Color(0xFFF5B7B1),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: AppColors.error,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          _statusError!,
                          style: AppTypography.bodySmall.copyWith(
                            color: const Color(0xFFA93226),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (_loadingSignedUrl) ...[
                const LinearProgressIndicator(
                  minHeight: 3,
                  color: AppColors.primary,
                  backgroundColor: AppColors.primaryLight,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (files.isEmpty)
                AppCard(
                  backgroundColor: AppColors.lightBg,
                  borderColor: AppColors.borderSubtle,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.surfaceSubtle,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                        ),
                        child: const Icon(
                          Icons.folder_open_outlined,
                          size: 22,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'No private evidence files attached yet. Upload utility bills or receipts (PDF/PNG/JPG/WEBP, max 10 MB).',
                        style: AppTypography.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: files.length,
                    separatorBuilder: (_, _) =>
                        const Divider(height: AppSpacing.md, color: AppColors.borderDivider),
                    itemBuilder: (context, index) {
                      final f = files[index];
                      return Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: f.isPdf
                                  ? const Color(0xFFFDEDEC)
                                  : AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Icon(
                              f.isPdf
                                  ? Icons.picture_as_pdf_rounded
                                  : Icons.image_outlined,
                              color:
                                  f.isPdf ? AppColors.error : AppColors.primary,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  f.fileName,
                                  style: AppTypography.labelLarge.copyWith(
                                    fontSize: 13.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  f.formattedSize,
                                  style: AppTypography.meta,
                                ),
                              ],
                            ),
                          ),
                          AppIconButton(
                            tooltip: 'Preview / Open',
                            icon: Icons.open_in_new_rounded,
                            color: AppColors.textSecondary,
                            onPressed: _loadingSignedUrl
                                ? null
                                : () => _openAttachment(f),
                          ),
                          if (canDelete)
                            AppIconButton(
                              tooltip: 'Delete file',
                              icon: Icons.delete_outline_rounded,
                              color: AppColors.error,
                              onPressed: _provider.isUploading
                                  ? null
                                  : () => _deleteItem(f),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              if (canCreate) ...[
                const SizedBox(height: AppSpacing.md),
                AppButton.primary(
                  label: _provider.isUploading
                      ? 'Uploading...'
                      : 'Upload Bill / Evidence',
                  icon: Icons.cloud_upload_outlined,
                  isLoading: _provider.isUploading,
                  onPressed: _provider.isUploading ? null : _pickAndUpload,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
