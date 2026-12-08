/// Storage bucket IDs matching private buckets in Supabase Storage.
class AttachmentBuckets {
  AttachmentBuckets._();

  static const String institutionAssets = 'institution-assets';
  static const String activityEvidence = 'activity-evidence';
  static const String reports = 'reports';
}

/// Supported attachment kind identifiers matching `institution_attachments.attachment_kind`.
class AttachmentKind {
  AttachmentKind._();

  static const String logo = 'logo';
  static const String campusPhoto = 'campus-photo';
  static const String layoutPlan = 'layout-plan';
  static const String energyBill = 'energy-bill';
  static const String generatorBill = 'generator-bill';
  static const String vehicleReceipt = 'vehicle-receipt';
  static const String lpgReceipt = 'lpg-receipt';
  static const String paperReceipt = 'paper-receipt';
  static const String solarProof = 'solar-proof';
  static const String treeProof = 'tree-proof';
  static const String wasteReceipt = 'waste-receipt';
  static const String reportPdf = 'report-pdf';
  static const String other = 'other';
}

/// Persisted attachment metadata mapped 1:1 to `public.institution_attachments`.
class InstitutionAttachment {
  final String id;
  final String institutionId;
  final String? reportingPeriodId;
  final String bucketId;
  final String storagePath;
  final String attachmentKind;
  final String module;
  final String? relatedTable;
  final String? relatedRecordId;
  final String fileName;
  final String mimeType;
  final int fileSizeBytes;
  final String uploadedBy;
  final DateTime? createdAt;

  static const int maxUploadBytes = 10 * 1024 * 1024; // 10 MB
  static const List<String> allowedExtensions = [
    'pdf',
    'png',
    'jpg',
    'jpeg',
    'webp',
  ];

  const InstitutionAttachment({
    required this.id,
    required this.institutionId,
    this.reportingPeriodId,
    required this.bucketId,
    required this.storagePath,
    required this.attachmentKind,
    this.module = 'attachments',
    this.relatedTable,
    this.relatedRecordId,
    required this.fileName,
    required this.mimeType,
    required this.fileSizeBytes,
    required this.uploadedBy,
    this.createdAt,
  });

  factory InstitutionAttachment.fromJson(Map<String, dynamic> json) {
    return InstitutionAttachment(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String?,
      bucketId: (json['bucket_id'] as String?) ?? AttachmentBuckets.activityEvidence,
      storagePath: (json['storage_path'] as String?) ?? '',
      attachmentKind: (json['attachment_kind'] as String?) ?? AttachmentKind.other,
      module: (json['module'] as String?) ?? 'attachments',
      relatedTable: json['related_table'] as String?,
      relatedRecordId: json['related_record_id'] as String?,
      fileName: (json['file_name'] as String?) ?? 'file',
      mimeType: (json['mime_type'] as String?) ?? 'application/octet-stream',
      fileSizeBytes: (json['file_size_bytes'] as num?)?.toInt() ?? 0,
      uploadedBy: (json['uploaded_by'] as String?) ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  bool get isImage => mimeType.startsWith('image/');
  bool get isPdf => mimeType == 'application/pdf';

  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Validates extension and max file size before upload. Returns error text or null.
  static String? validateFile({
    required String fileName,
    required int byteLength,
    int maxBytes = maxUploadBytes,
  }) {
    final trimmed = fileName.trim();
    if (trimmed.isEmpty) return 'File name cannot be empty.';
    if (byteLength <= 0) return 'Selected file is empty.';
    if (byteLength > maxBytes) {
      final maxMb = (maxBytes / (1024 * 1024)).toStringAsFixed(0);
      return 'File exceeds the $maxMb MB upload limit.';
    }
    final ext = extensionOf(trimmed);
    if (!allowedExtensions.contains(ext)) {
      return 'Unsupported file type (.${ext.isEmpty ? 'unknown' : ext}). Allowed: PDF, PNG, JPG, WEBP.';
    }
    return null;
  }

  static String extensionOf(String fileName) {
    final idx = fileName.lastIndexOf('.');
    if (idx < 0 || idx == fileName.length - 1) return '';
    return fileName.substring(idx + 1).toLowerCase();
  }

  static String mimeTypeForExtension(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      default:
        return 'application/octet-stream';
    }
  }

  /// Sanitizes filenames and enforces `{institution_id}/...` bucket path convention.
  static String buildStoragePath({
    required String institutionId,
    String? reportingPeriodId,
    required String module,
    String? relatedRecordId,
    required String fileName,
    required int uniqueStamp,
  }) {
    final safeName = fileName
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    final periodSeg =
        (reportingPeriodId != null && reportingPeriodId.isNotEmpty)
            ? reportingPeriodId
            : 'institution';
    final recordSeg =
        (relatedRecordId != null && relatedRecordId.isNotEmpty)
            ? relatedRecordId
            : 'general';
    return '$institutionId/$periodSeg/$module/$recordSeg/${uniqueStamp}_$safeName';
  }
}

