import 'package:flutter/foundation.dart';
import '../../../core/services/supabase_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../institutions/providers/workspace_provider.dart';
import '../../members/models/member_models.dart';
import '../models/attachment_model.dart';
import '../repositories/attachment_repository.dart';

/// Workspace-scoped provider for private institution & activity attachments.
class AttachmentProvider extends ChangeNotifier {
  static final AttachmentProvider _instance = AttachmentProvider._internal();
  factory AttachmentProvider() => _instance;

  AttachmentProvider._internal({AttachmentRepository? repository})
      : _repository = repository ?? AttachmentRepository();

  final AttachmentRepository _repository;

  String? _boundInstitutionId;
  List<InstitutionAttachment> _items = const [];
  bool _isLoading = false;
  bool _isUploading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<InstitutionAttachment> get items => _items;
  bool get isLoading => _isLoading;
  bool get isUploading => _isUploading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  List<InstitutionAttachment> attachmentsForRecord(
    String relatedTable,
    String relatedRecordId,
  ) {
    return _items
        .where(
          (a) =>
              a.relatedTable == relatedTable &&
              a.relatedRecordId == relatedRecordId,
        )
        .toList(growable: false);
  }

  InstitutionAttachment? latestAssetForKind(String attachmentKind) {
    for (final a in _items) {
      if (a.attachmentKind == attachmentKind &&
          a.bucketId == AttachmentBuckets.institutionAssets) {
        return a;
      }
    }
    return null;
  }

  Future<void> syncWithWorkspace(WorkspaceProvider workspace) async {
    final instId = workspace.activeInstitutionId;
    if (instId == null || !workspace.canView(AppModule.attachments)) {
      if (_boundInstitutionId != null || _items.isNotEmpty) {
        reset();
      }
      return;
    }

    if (_boundInstitutionId == instId && _hasLoaded) return;

    _boundInstitutionId = instId;
    _items = const [];
    _hasLoaded = false;
    await load();
  }

  Future<void> load() async {
    _boundInstitutionId ??= WorkspaceProvider().activeInstitutionId;
    final instId = _boundInstitutionId;
    if (instId == null || !SupabaseService.isInitialized) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _items = await _repository.fetchByInstitution(instId);
      _hasLoaded = true;
    } catch (e) {
      _errorMessage = AttachmentRepository.mapStorageError(e);
      _hasLoaded = true;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<({bool success, String? message, InstitutionAttachment? attachment})>
      uploadBytes({
    required String bucketId,
    required String attachmentKind,
    required String module,
    String? reportingPeriodId,
    String? relatedTable,
    String? relatedRecordId,
    required String fileName,
    required Uint8List bytes,
  }) async {
    final workspace = WorkspaceProvider();
    final instId = workspace.activeInstitutionId;
    final userId = AuthProvider().currentUser.id;
    if (instId == null || userId.isEmpty) {
      return (
        success: false,
        message: 'Select an active institution workspace first.',
        attachment: null,
      );
    }
    if (!workspace.canCreate(AppModule.attachments)) {
      return (
        success: false,
        message: 'Your role does not permit uploading attachments.',
        attachment: null,
      );
    }

    final validationError = InstitutionAttachment.validateFile(
      fileName: fileName,
      byteLength: bytes.length,
    );
    if (validationError != null) {
      return (success: false, message: validationError, attachment: null);
    }

    _isUploading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.uploadAndSaveMetadata(
        institutionId: instId,
        reportingPeriodId: reportingPeriodId,
        bucketId: bucketId,
        attachmentKind: attachmentKind,
        module: module,
        relatedTable: relatedTable,
        relatedRecordId: relatedRecordId,
        fileName: fileName,
        bytes: bytes,
        uploadedBy: userId,
      );
      _items = [created, ..._items];
      _isUploading = false;
      notifyListeners();
      return (
        success: true,
        message: 'Uploaded "$fileName" to private cloud storage.',
        attachment: created,
      );
    } catch (e) {
      final msg = AttachmentRepository.mapStorageError(e);
      _errorMessage = msg;
      _isUploading = false;
      notifyListeners();
      return (success: false, message: msg, attachment: null);
    }
  }

  Future<({bool success, String? url, String? message})> getSignedUrl(
    InstitutionAttachment item,
  ) async {
    try {
      final url = await _repository.createSignedUrl(
        bucketId: item.bucketId,
        storagePath: item.storagePath,
      );
      return (success: true, url: url, message: null);
    } catch (e) {
      return (
        success: false,
        url: null,
        message: AttachmentRepository.mapStorageError(e),
      );
    }
  }

  /// Downloads binary bytes for an attachment (e.g. institution logo for PDF embedding).
  Future<Uint8List?> downloadAttachmentBytes(InstitutionAttachment item) async {
    if (!SupabaseService.isInitialized) return null;
    try {
      return await _repository.downloadBytes(
        bucketId: item.bucketId,
        storagePath: item.storagePath,
      );
    } catch (_) {
      return null;
    }
  }

  Future<({bool success, String? message})> deleteAttachment(
    InstitutionAttachment item,
  ) async {
    final workspace = WorkspaceProvider();
    if (!workspace.canDelete(AppModule.attachments)) {
      return (
        success: false,
        message: 'Your role does not permit deleting attachments.',
      );
    }

    _isUploading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteAttachment(item);
      _items = _items.where((a) => a.id != item.id).toList();
      _isUploading = false;
      notifyListeners();
      return (success: true, message: 'Removed "${item.fileName}".');
    } catch (e) {
      final msg = AttachmentRepository.mapStorageError(e);
      _errorMessage = msg;
      _isUploading = false;
      notifyListeners();
      return (success: false, message: msg);
    }
  }

  void reset() {
    _boundInstitutionId = null;
    _items = const [];
    _isLoading = false;
    _isUploading = false;
    _hasLoaded = false;
    _errorMessage = null;
    notifyListeners();
  }
}
