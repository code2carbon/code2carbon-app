import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:code2carbon/features/attachments/models/attachment_model.dart';
import 'package:code2carbon/features/attachments/providers/attachment_provider.dart';
import 'package:code2carbon/features/attachments/repositories/attachment_repository.dart';
import 'package:code2carbon/features/attachments/widgets/record_attachments_sheet.dart';
import 'package:code2carbon/features/members/models/member_models.dart';

void main() {
  test('Phase 9 - InstitutionAttachment JSON parsing & size/type helpers', () {
    final att = InstitutionAttachment.fromJson({
      'id': 'att-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'bucket_id': 'activity-evidence',
      'storage_path': 'inst-1/per-1/energy/rec-1/123_bill.pdf',
      'attachment_kind': 'energy-bill',
      'module': 'energy',
      'related_table': 'energy_activities',
      'related_record_id': 'rec-1',
      'file_name': 'april_bill.pdf',
      'mime_type': 'application/pdf',
      'file_size_bytes': 204800,
      'uploaded_by': 'user-1',
    });

    expect(att.isPdf, isTrue);
    expect(att.isImage, isFalse);
    expect(att.formattedSize, equals('200.0 KB'));
  });

  test('Phase 9 - File validation & sanitized tenant storage paths', () {
    expect(
      InstitutionAttachment.validateFile(
        fileName: 'utility_bill.pdf',
        byteLength: 1024,
      ),
      isNull,
    );
    expect(
      InstitutionAttachment.validateFile(
        fileName: 'virus.exe',
        byteLength: 1024,
      ),
      contains('Unsupported file type'),
    );
    expect(
      InstitutionAttachment.validateFile(
        fileName: 'huge.pdf',
        byteLength: InstitutionAttachment.maxUploadBytes + 1,
      ),
      contains('10 MB upload limit'),
    );

    final path = InstitutionAttachment.buildStoragePath(
      institutionId: 'inst-abc',
      reportingPeriodId: 'per-2026',
      module: 'energy',
      relatedRecordId: 'rec-9',
      fileName: 'April Electricity Bill (Final)!.pdf',
      uniqueStamp: 42,
    );
    expect(
      path,
      equals(
        'inst-abc/per-2026/energy/rec-9/42_April_Electricity_Bill_Final_.pdf',
      ),
    );
  });

  test('Phase 9 - Provider guards & StorageException mapping', () async {
    final provider = AttachmentProvider();
    provider.reset();

    final res = await provider.uploadBytes(
      bucketId: AttachmentBuckets.activityEvidence,
      attachmentKind: AttachmentKind.energyBill,
      module: AppModule.energy,
      fileName: 'bill.pdf',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    expect(res.success, isFalse);

    final rlsMsg = AttachmentRepository.mapStorageError(
      const StorageException('new row violates row-level security policy', statusCode: '403'),
    );
    expect(rlsMsg, contains('permission'));
  });

  testWidgets('Phase 9 - RecordAttachmentsButton renders safely',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RecordAttachmentsButton(
            title: 'Meter M-1',
            module: AppModule.energy,
            attachmentKind: AttachmentKind.energyBill,
            relatedTable: 'energy_activities',
            relatedRecordId: 'rec-1',
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Attach Proof / Bill'), findsOneWidget);
  });
}

