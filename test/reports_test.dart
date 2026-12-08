import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/calculation_snapshot_model.dart';
import 'package:code2carbon/features/calculator/models/energy_activity_model.dart';
import 'package:code2carbon/features/calculator/models/generator_activity_model.dart';
import 'package:code2carbon/features/calculator/models/lpg_activity_model.dart';
import 'package:code2carbon/features/calculator/models/paper_activity_model.dart';
import 'package:code2carbon/features/calculator/models/solar_activity_model.dart';
import 'package:code2carbon/features/calculator/models/tree_activity_model.dart';
import 'package:code2carbon/features/calculator/models/vehicle_activity_model.dart';
import 'package:code2carbon/features/calculator/models/waste_activity_model.dart';
import 'package:code2carbon/features/institutions/models/institution_model.dart';
import 'package:code2carbon/features/institutions/providers/workspace_provider.dart';
import 'package:code2carbon/features/reports/models/institution_report_model.dart';
import 'package:code2carbon/features/reports/providers/report_provider.dart';
import 'package:code2carbon/features/reports/screens/report_history_screen.dart';
import 'package:code2carbon/features/reports/services/pdf_report_generator.dart';

void main() {
  test('Phase 10 - InstitutionReport parsing, immutability flags & path format',
      () {
    final finalized = InstitutionReport.fromJson({
      'id': 'rep-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'calculation_snapshot_id': 'snap-1',
      'report_title': 'PCCOE FY26-27 Carbon Report',
      'version_number': 2,
      'status': 'finalized',
      'bucket_id': 'reports',
      'storage_path': 'inst-1/per-1/reports/123_PCCOE.pdf',
      'file_name': 'CarbonTrack_PCCOE.pdf',
      'file_size_bytes': 153600,
      'factor_version': 'v1.0.0',
      'calculation_version': 'calc-v1.0.0',
      'summary_json': {
        'period_name': 'FY 2026-27',
        'gross_tons': 120.5,
        'offsets_tons': 30.0,
        'net_tons': 90.5,
      },
      'generated_by': 'u-1',
    });

    expect(finalized.isFinalized, isTrue);
    expect(finalized.isDraft, isFalse);
    expect(finalized.versionNumber, equals(2));
    expect(finalized.netTons, closeTo(90.5, 0.01));
    expect(finalized.periodName, equals('FY 2026-27'));
    expect(finalized.formattedSize, equals('150.0 KB'));

    final path = InstitutionReport.buildPdfStoragePath(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      fileName: 'My Report (2026).pdf',
      uniqueStamp: 99,
    );
    expect(path, equals('inst-1/per-1/reports/99_My_Report_2026_.pdf'));
  });

  test('Phase 10 - PdfReportGenerator builds detailed multi-page PDF with logo & ledgers',
      () async {
    final apr = DateTime(2026, 4, 1);
    // 1x1 transparent PNG
    final samplePngLogo = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
    );

    const inst = Institution(
      id: 'inst-1',
      name: 'PCCOE Campus',
      institutionType: 'University / College',
      address: 'Sector 26, Pradhikaran, Nigdi',
      city: 'Pune',
      state: 'Maharashtra',
      country: 'India',
      pincode: '411044',
      contactEmail: 'sustainability@pccoe.edu',
      contactPhone: '+91-20-27653168',
      website: 'https://pccoe.edu',
      totalPopulation: 3500,
      facultyCount: 500,
      builtUpArea: 28000,
      studentCount: 3000,
      createdBy: 'u-1',
    );
    final period = ReportingPeriod(
      id: 'per-1',
      institutionId: 'inst-1',
      name: 'FY 2026-27',
      startDate: DateTime(2026, 4, 1),
      endDate: DateTime(2027, 3, 31),
      status: 'active',
      createdBy: 'u-1',
    );
    final snap = CalculationSnapshot(
      id: 'snap-12345678',
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      scope1Kg: 5000,
      scope2Kg: 10000,
      scope3Kg: 3000,
      grossEmissionsKg: 18000,
      totalOffsetsKg: 4000,
      netEmissionsKg: 14000,
      vehicleKg: 2000,
      energyKg: 10000,
      generatorKg: 2000,
      lpgKg: 1000,
      paperKg: 3000,
      paperStudentBaselineKg: 2250,
      paperDeptKg: 750,
      includeStudentPaperBaseline: true,
      solarOffsetKg: 3000,
      treeSinkKg: 1000,
      wasteOffsetKg: 250,
      perCapitaKg: 4.0,
      perSqmKg: 0.5,
      monthlySeries: [
        MonthlyEmissionPoint(
          month: apr,
          scope1Kg: 500,
          scope2Kg: 700,
          scope3Kg: 300,
          grossKg: 1500,
          offsetKg: 350,
          netKg: 1150,
        ),
      ],
    );

    final bytes = await PdfReportGenerator.generateFromWorkspaceSnapshot(
      institution: inst,
      period: period,
      snapshot: snap,
      logoBytes: samplePngLogo,
      generatedByLabel: 'Dr. Test Auditor',
      reportStatusLabel: 'v1 DRAFT',
      evidenceAttachmentCount: 4,
      vehicles: [
        VehicleActivity(
          id: 'v1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          vehicleType: 'bus',
          fuelType: 'diesel',
          ownershipType: 'institute-owned',
          vehicleCount: 2,
          distanceKmPerDay: 80,
          operatingDaysPerMonth: 22,
          reportingMonth: apr,
        ),
      ],
      energy: [
        EnergyActivity(
          id: 'e1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          energySource: 'purchased-grid',
          meterNumber: 'M-MAIN-01',
          monthlyConsumptionKwh: 12000,
          reportingMonth: apr,
        ),
      ],
      generators: [
        GeneratorActivity(
          id: 'g1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          generatorType: 'DG-125kVA',
          fuelType: 'diesel',
          monthlyFuelConsumptionLitres: 250,
          reportingMonth: apr,
        ),
      ],
      lpg: [
        LpgActivity(
          id: 'l1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          locationKey: 'canteen',
          cylinderCount: 15,
          cylinderWeightKg: 19,
          reportingMonth: apr,
        ),
      ],
      paper: [
        PaperActivity(
          id: 'p1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          departmentName: 'Exam Cell',
          reamCount: 80,
          reamWeightKg: 2.5,
          reportingMonth: apr,
        ),
      ],
      solar: [
        SolarActivity(
          id: 's1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          arrayName: 'Main Block Rooftop',
          capacityKw: 50,
          monthlyGenerationKwh: 3800,
          reportingMonth: apr,
        ),
      ],
      trees: [
        const TreeActivity(
          id: 't1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          speciesKey: 'neem',
          treeCount: 20,
        ),
      ],
      waste: [
        WasteActivity(
          id: 'w1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          materialKey: 'plastic',
          monthlyRecycledKg: 140,
          reportingMonth: apr,
        ),
      ],
    );
    expect(bytes.length, greaterThan(4000));
    expect(ascii.decode(bytes.sublist(0, 5)), equals('%PDF-'));
  });

  test('Phase 10 - ReportProvider enforces workspace & finalized immutability',
      () async {
    final provider = ReportProvider();
    provider.reset();

    final genRes = await provider.generateAndArchiveReport(
      workspace: WorkspaceProvider(),
    );
    expect(genRes.success, isFalse);

    const finalized = InstitutionReport(
      id: 'rep-fin',
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      reportTitle: 'Immutable Report',
      versionNumber: 1,
      status: 'finalized',
      storagePath: 'inst-1/per-1/reports/1_fin.pdf',
      fileName: 'fin.pdf',
      fileSizeBytes: 5000,
      generatedBy: 'u-1',
    );

    final finalizeRes = await provider.finalizeReport(finalized);
    expect(finalizeRes.success, isFalse);

    final deleteRes = await provider.deleteDraftReport(finalized);
    expect(deleteRes.success, isFalse);
  });

  testWidgets('Phase 10 - ReportHistoryScreen renders cleanly when signed out',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: ReportHistoryScreen()),
    );
    await tester.pump();

    expect(find.text('Audit Report Archive'), findsOneWidget);
    expect(
      find.textContaining('Sign in and select an institution workspace'),
      findsOneWidget,
    );
  });
}

