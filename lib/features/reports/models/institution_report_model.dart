/// Persisted PDF audit report archive row mapped 1:1 to `public.institution_reports`.
class InstitutionReport {
  final String id;
  final String institutionId;
  final String reportingPeriodId;
  final String? calculationSnapshotId;
  final String reportTitle;
  final int versionNumber;
  final String status; // 'draft' | 'finalized'
  final String bucketId;
  final String storagePath;
  final String fileName;
  final int fileSizeBytes;
  final String factorVersion;
  final String calculationVersion;
  final Map<String, dynamic> summaryJson;
  final String generatedBy;
  final String? finalizedBy;
  final DateTime? finalizedAt;
  final DateTime? createdAt;

  const InstitutionReport({
    required this.id,
    required this.institutionId,
    required this.reportingPeriodId,
    this.calculationSnapshotId,
    required this.reportTitle,
    required this.versionNumber,
    required this.status,
    this.bucketId = 'reports',
    required this.storagePath,
    required this.fileName,
    required this.fileSizeBytes,
    this.factorVersion = 'v1.0.0',
    this.calculationVersion = 'calc-v1.0.0',
    this.summaryJson = const {},
    required this.generatedBy,
    this.finalizedBy,
    this.finalizedAt,
    this.createdAt,
  });

  factory InstitutionReport.fromJson(Map<String, dynamic> json) {
    return InstitutionReport(
      id: json['id'] as String,
      institutionId: json['institution_id'] as String,
      reportingPeriodId: json['reporting_period_id'] as String,
      calculationSnapshotId: json['calculation_snapshot_id'] as String?,
      reportTitle: (json['report_title'] as String?) ?? 'Carbon Assessment Report',
      versionNumber: (json['version_number'] as num?)?.toInt() ?? 1,
      status: (json['status'] as String?) ?? 'draft',
      bucketId: (json['bucket_id'] as String?) ?? 'reports',
      storagePath: (json['storage_path'] as String?) ?? '',
      fileName: (json['file_name'] as String?) ?? 'report.pdf',
      fileSizeBytes: (json['file_size_bytes'] as num?)?.toInt() ?? 0,
      factorVersion: (json['factor_version'] as String?) ?? 'v1.0.0',
      calculationVersion:
          (json['calculation_version'] as String?) ?? 'calc-v1.0.0',
      summaryJson:
          (json['summary_json'] as Map<String, dynamic>?) ?? const {},
      generatedBy: (json['generated_by'] as String?) ?? '',
      finalizedBy: json['finalized_by'] as String?,
      finalizedAt: json['finalized_at'] != null
          ? DateTime.tryParse(json['finalized_at'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
    );
  }

  bool get isFinalized => status == 'finalized';
  bool get isDraft => status == 'draft';

  double get netTons => (summaryJson['net_tons'] as num?)?.toDouble() ?? 0.0;
  double get grossTons => (summaryJson['gross_tons'] as num?)?.toDouble() ?? 0.0;
  double get offsetsTons =>
      (summaryJson['offsets_tons'] as num?)?.toDouble() ?? 0.0;
  String get periodName =>
      (summaryJson['period_name'] as String?) ?? 'Reporting Period';

  String get formattedSize {
    if (fileSizeBytes < 1024) return '$fileSizeBytes B';
    if (fileSizeBytes < 1024 * 1024) {
      return '${(fileSizeBytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(fileSizeBytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String buildPdfStoragePath({
    required String institutionId,
    required String reportingPeriodId,
    required String fileName,
    required int uniqueStamp,
  }) {
    final safeName = fileName
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    return '$institutionId/$reportingPeriodId/reports/${uniqueStamp}_$safeName';
  }
}

