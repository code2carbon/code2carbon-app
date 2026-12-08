import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/supabase_service.dart';
import '../../attachments/models/attachment_model.dart';
import '../../attachments/repositories/attachment_repository.dart';
import '../../calculator/models/calculation_snapshot_model.dart';
import '../../institutions/models/institution_model.dart';
import '../models/institution_report_model.dart';

/// Repository for private `reports` Storage bucket + `public.institution_reports`.
class ReportRepository {
  SupabaseClient get _client {
    final c = SupabaseService.clientOrNull;
    if (c == null) {
      throw const AppException(
        'Supabase is not initialized. Check your connection configuration.',
      );
    }
    return c;
  }

  static const String _columns =
      'id, institution_id, reporting_period_id, calculation_snapshot_id, '
      'report_title, version_number, status, bucket_id, storage_path, '
      'file_name, file_size_bytes, factor_version, calculation_version, '
      'summary_json, generated_by, finalized_by, finalized_at, created_at';

  Future<List<InstitutionReport>> fetchByInstitution(
    String institutionId,
  ) async {
    try {
      final rows = await _client
          .from('institution_reports')
          .select(_columns)
          .eq('institution_id', institutionId)
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .map((e) => InstitutionReport.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw AppException(AttachmentRepository.mapStorageError(e));
    }
  }

  Future<InstitutionReport> uploadAndArchiveReport({
    required Institution institution,
    required ReportingPeriod period,
    required CalculationSnapshot snapshot,
    required String reportTitle,
    required String fileName,
    required Uint8List pdfBytes,
    required bool finalize,
    required String generatedBy,
  }) async {
    final storagePath = InstitutionReport.buildPdfStoragePath(
      institutionId: institution.id,
      reportingPeriodId: period.id,
      fileName: fileName,
      uniqueStamp: DateTime.now().microsecondsSinceEpoch,
    );

    try {
      await _client.storage.from(AttachmentBuckets.reports).uploadBinary(
            storagePath,
            pdfBytes,
            fileOptions: const FileOptions(
              contentType: 'application/pdf',
              upsert: false,
            ),
          );
    } catch (e) {
      throw AppException(AttachmentRepository.mapStorageError(e));
    }

    try {
      final row = await _client
          .from('institution_reports')
          .insert({
            'institution_id': institution.id,
            'reporting_period_id': period.id,
            'calculation_snapshot_id': snapshot.id,
            'report_title': reportTitle.trim(),
            'status': finalize ? 'finalized' : 'draft',
            'bucket_id': AttachmentBuckets.reports,
            'storage_path': storagePath,
            'file_name': fileName.trim(),
            'file_size_bytes': pdfBytes.length,
            'factor_version': snapshot.factorVersion,
            'calculation_version': snapshot.calculationVersion,
            'summary_json': {
              'period_name': period.name,
              'scope1_tons': snapshot.scope1Tons,
              'scope2_tons': snapshot.scope2Tons,
              'scope3_tons': snapshot.scope3Tons,
              'gross_tons': snapshot.grossTons,
              'offsets_tons': snapshot.offsetsTons,
              'net_tons': snapshot.netTons,
            },
            'generated_by': generatedBy,
          })
          .select(_columns)
          .single();

      return InstitutionReport.fromJson(row);
    } catch (e) {
      try {
        await _client.storage.from(AttachmentBuckets.reports).remove([storagePath]);
      } catch (_) {}
      throw AppException(AttachmentRepository.mapStorageError(e));
    }
  }

  Future<InstitutionReport> finalizeReport(InstitutionReport report) async {
    if (report.isFinalized) {
      throw const AppException(
        'Report is already finalized and immutable.',
      );
    }
    try {
      final row = await _client
          .from('institution_reports')
          .update({'status': 'finalized'})
          .eq('id', report.id)
          .eq('institution_id', report.institutionId)
          .select(_columns)
          .single();

      return InstitutionReport.fromJson(row);
    } catch (e) {
      throw AppException(AttachmentRepository.mapStorageError(e));
    }
  }

  Future<String> createSignedDownloadUrl(
    InstitutionReport report, {
    int expiresInSeconds = 300,
  }) async {
    try {
      return await _client.storage
          .from(report.bucketId)
          .createSignedUrl(report.storagePath, expiresInSeconds);
    } catch (e) {
      throw AppException(AttachmentRepository.mapStorageError(e));
    }
  }

  Future<void> deleteDraftReport(InstitutionReport report) async {
    if (report.isFinalized) {
      throw const AppException(
        'Finalized reports are immutable and cannot be deleted.',
      );
    }
    try {
      await _client
          .from('institution_reports')
          .delete()
          .eq('id', report.id)
          .eq('institution_id', report.institutionId);
      await _client.storage.from(report.bucketId).remove([report.storagePath]);
    } catch (e) {
      throw AppException(AttachmentRepository.mapStorageError(e));
    }
  }
}

