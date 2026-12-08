import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/services/supabase_service.dart';
import '../../calculator/repositories/activity_repository_base.dart';
import '../models/attachment_model.dart';

/// Manages private Supabase Storage uploads/signed URLs and `institution_attachments` rows.
class AttachmentRepository {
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
      'id, institution_id, reporting_period_id, bucket_id, storage_path, '
      'attachment_kind, module, related_table, related_record_id, '
      'file_name, mime_type, file_size_bytes, uploaded_by, created_at';

  Future<List<InstitutionAttachment>> fetchByInstitution(
    String institutionId,
  ) async {
    try {
      final rows = await _client
          .from('institution_attachments')
          .select(_columns)
          .eq('institution_id', institutionId)
          .order('created_at', ascending: false);

      return (rows as List<dynamic>)
          .map(
            (e) => InstitutionAttachment.fromJson(e as Map<String, dynamic>),
          )
          .toList();
    } catch (e) {
      throw AppException(mapStorageError(e));
    }
  }

  Future<InstitutionAttachment> uploadAndSaveMetadata({
    required String institutionId,
    String? reportingPeriodId,
    required String bucketId,
    required String attachmentKind,
    required String module,
    String? relatedTable,
    String? relatedRecordId,
    required String fileName,
    required Uint8List bytes,
    required String uploadedBy,
  }) async {
    final ext = InstitutionAttachment.extensionOf(fileName);
    final mimeType = InstitutionAttachment.mimeTypeForExtension(ext);
    final storagePath = InstitutionAttachment.buildStoragePath(
      institutionId: institutionId,
      reportingPeriodId: reportingPeriodId,
      module: module,
      relatedRecordId: relatedRecordId,
      fileName: fileName,
      uniqueStamp: DateTime.now().microsecondsSinceEpoch,
    );

    try {
      await _client.storage.from(bucketId).uploadBinary(
            storagePath,
            bytes,
            fileOptions: FileOptions(contentType: mimeType, upsert: false),
          );
    } catch (e) {
      throw AppException(mapStorageError(e));
    }

    try {
      final row = await _client
          .from('institution_attachments')
          .insert({
            'institution_id': institutionId,
            'reporting_period_id': reportingPeriodId,
            'bucket_id': bucketId,
            'storage_path': storagePath,
            'attachment_kind': attachmentKind,
            'module': module,
            'related_table': relatedTable,
            'related_record_id': relatedRecordId,
            'file_name': fileName.trim(),
            'mime_type': mimeType,
            'file_size_bytes': bytes.length,
            'uploaded_by': uploadedBy,
          })
          .select(_columns)
          .single();

      return InstitutionAttachment.fromJson(row);
    } catch (e) {
      // Prevent orphaned files in Storage if DB metadata insert is rejected by RLS/triggers.
      try {
        await _client.storage.from(bucketId).remove([storagePath]);
      } catch (_) {}
      throw AppException(mapStorageError(e));
    }
  }

  Future<String> createSignedUrl({
    required String bucketId,
    required String storagePath,
    int expiresInSeconds = 300,
  }) async {
    try {
      return await _client.storage
          .from(bucketId)
          .createSignedUrl(storagePath, expiresInSeconds);
    } catch (e) {
      throw AppException(mapStorageError(e));
    }
  }

  Future<Uint8List> downloadBytes({
    required String bucketId,
    required String storagePath,
  }) async {
    try {
      return await _client.storage.from(bucketId).download(storagePath);
    } catch (e) {
      throw AppException(mapStorageError(e));
    }
  }

  Future<void> deleteAttachment(InstitutionAttachment item) async {
    try {
      await _client
          .from('institution_attachments')
          .delete()
          .eq('id', item.id)
          .eq('institution_id', item.institutionId);
      await _client.storage.from(item.bucketId).remove([item.storagePath]);
    } catch (e) {
      throw AppException(mapStorageError(e));
    }
  }

  static String mapStorageError(Object e) {
    if (e is AppException) return e.message;
    if (e is StorageException) {
      final msg = e.message;
      final lower = msg.toLowerCase();
      if (lower.contains('row-level security') ||
          lower.contains('unauthorized') ||
          e.statusCode == '403') {
        return 'You do not have permission to access or upload files in this institution.';
      }
      if (lower.contains('payload too large') || e.statusCode == '413') {
        return 'File exceeds the maximum allowed upload size.';
      }
      if (lower.contains('mime') || lower.contains('invalid')) {
        return 'Unsupported file type. Allowed formats: PDF, PNG, JPG, WEBP.';
      }
      if (lower.contains('bucket not found')) {
        return 'Storage bucket not found. Run Phase 9 SQL migration first.';
      }
      return msg;
    }
    return ActivityRepositoryBase.mapErrorMessage(e);
  }
}

