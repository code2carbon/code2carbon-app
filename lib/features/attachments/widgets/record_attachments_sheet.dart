import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_typography.dart';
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
        return OutlinedButton.icon(
          onPressed: () {
            showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            side: BorderSide(
              color: count > 0
                  ? AppColors.primary.withValues(alpha: 0.4)
                  : const Color(0xFFE2E8F0),
            ),
            backgroundColor:
                count > 0 ? AppColors.primaryLight : const Color(0xFFF8FAFC),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          icon: Icon(
            count > 0 ? Icons.attach_file_rounded : Icons.upload_file_outlined,
            size: 14,
            color: count > 0 ? AppColors.primaryDark : const Color(0xFF475569),
          ),
          label: Text(
            count > 0 ? '$count Evidence File${count == 1 ? '' : 's'}' : 'Attach Proof / Bill',
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: count > 0 ? AppColors.primaryDark : const Color(0xFF475569),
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'File uploaded.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
      await showDialog(
        context: context,
        builder: (ctx) => Dialog(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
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
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 420),
                child: Image.network(
                  res.url!,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Failed to load image preview.'),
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res.message ?? 'Deleted.'),
        backgroundColor: AppColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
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

        return Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            left: 20,
            right: 20,
            top: 14,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderSubtle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Evidence & Bills', style: AppTypography.titleMedium),
                        Text(
                          widget.title,
                          style: AppTypography.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              if (_statusError != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Text(
                    _statusError!,
                    style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              if (_loadingSignedUrl)
                const LinearProgressIndicator(minHeight: 3),
              if (files.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.lightBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Text(
                    'No private evidence files attached yet. Upload utility bills or receipts (PDF/PNG/JPG/WEBP, max 10 MB).',
                    style: AppTypography.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 260),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: files.length,
                    separatorBuilder: (_, _) => const Divider(height: 12),
                    itemBuilder: (context, index) {
                      final f = files[index];
                      return Row(
                        children: [
                          Icon(
                            f.isPdf
                                ? Icons.picture_as_pdf_rounded
                                : Icons.image_outlined,
                            color: f.isPdf
                                ? const Color(0xFFDC2626)
                                : AppColors.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  f.fileName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  f.formattedSize,
                                  style: AppTypography.bodySmall.copyWith(fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Preview / Open',
                            icon: const Icon(Icons.open_in_new_rounded, size: 18),
                            onPressed: _loadingSignedUrl
                                ? null
                                : () => _openAttachment(f),
                          ),
                          if (canDelete)
                            IconButton(
                              tooltip: 'Delete file',
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                size: 18,
                                color: AppColors.error,
                              ),
                              onPressed: _provider.isUploading
                                  ? null
                                  : () => _deleteItem(f),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              const SizedBox(height: 14),
              if (canCreate)
                FilledButton.icon(
                  onPressed: _provider.isUploading ? null : _pickAndUpload,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: _provider.isUploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: Text(
                    _provider.isUploading
                        ? 'Uploading...'
                        : 'Upload Bill / Evidence',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
