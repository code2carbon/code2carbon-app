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
import 'package:code2carbon/features/calculator/providers/calculation_snapshot_provider.dart';
import 'package:code2carbon/features/calculator/services/emission_calculation_service.dart';
import 'package:code2carbon/features/calculator/widgets/docked_summary_bar.dart';
import 'package:code2carbon/features/calculator/widgets/final_summary_tab.dart';
import 'package:code2carbon/features/institutions/models/institution_model.dart';
import 'package:code2carbon/features/institutions/providers/workspace_provider.dart';

void main() {
  test('Phase 7 - Full 8-category inventory math, scopes & LPG single-factor',
      () {
    final apr = DateTime(2026, 4, 1);
    const inst = Institution(
      id: 'inst-1',
      name: 'Test University',
      createdBy: 'u-1',
      studentCount: 1000,
      totalPopulation: 1200,
      builtUpArea: 10000.0,
    );

    final snap = EmissionCalculationService.calculate(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      institution: inst,
      vehicles: [
        // 1 diesel bus * 100 km/day * 2.684 * 0.0485 * 20 days = 260.348 kg (Scope 1)
        VehicleActivity(
          id: 'v1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          vehicleType: 'bus',
          fuelType: 'diesel',
          ownershipType: 'institute-owned',
          vehicleCount: 1,
          distanceKmPerDay: 100.0,
          operatingDaysPerMonth: 20,
          reportingMonth: apr,
        ),
        // 2 staff petrol cars * 20 km/day * 2.314 * 0.0485 * 20 days = 89.7832 kg (Scope 3)
        VehicleActivity(
          id: 'v2',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          vehicleType: 'car',
          fuelType: 'petrol',
          ownershipType: 'staff-owned',
          vehicleCount: 2,
          distanceKmPerDay: 20.0,
          operatingDaysPerMonth: 20,
          reportingMonth: apr,
        ),
      ],
      energy: [
        // 1000 kWh * 0.792 = 792.0 kg (Scope 2)
        EnergyActivity(
          id: 'e1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          energySource: 'purchased-grid',
          meterNumber: 'M-1',
          monthlyConsumptionKwh: 1000.0,
          reportingMonth: apr,
        ),
        // 500 kWh solar-power = 0.0 kg
        EnergyActivity(
          id: 'e2',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          energySource: 'solar-power',
          meterNumber: 'M-2',
          monthlyConsumptionKwh: 500.0,
          reportingMonth: apr,
        ),
      ],
      generators: [
        // 100 L diesel * 2.684 = 268.4 kg (Scope 1)
        GeneratorActivity(
          id: 'g1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          generatorType: 'DG-1',
          fuelType: 'diesel',
          monthlyFuelConsumptionLitres: 100.0,
          reportingMonth: apr,
        ),
      ],
      lpg: [
        // 10 cyl * 19 kg * 2.988 = 567.72 kg (Scope 1 — single factor!)
        LpgActivity(
          id: 'l1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          locationKey: 'canteen',
          cylinderCount: 10.0,
          cylinderWeightKg: 19.0,
          reportingMonth: apr,
        ),
      ],
      paper: [
        // 40 reams * 2.5 kg * 3.591 = 359.1 kg (Scope 3)
        PaperActivity(
          id: 'p1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          departmentName: 'Exam Cell',
          reamCount: 40.0,
          reamWeightKg: 2.5,
          reportingMonth: apr,
        ),
      ],
      solar: [
        // 1000 kWh * 0.792 = 792.0 kg offset
        SolarActivity(
          id: 's1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          arrayName: 'Rooftop A',
          capacityKw: 20.0,
          monthlyGenerationKwh: 1000.0,
          reportingMonth: apr,
        ),
      ],
      trees: [
        // 10 neem * 52.5 = 525.0 kg offset
        const TreeActivity(
          id: 't1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          speciesKey: 'neem',
          treeCount: 10,
        ),
      ],
      waste: [
        // 100 kg plastic * 1.80 = 180.0 kg offset
        WasteActivity(
          id: 'w1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          materialKey: 'plastic',
          monthlyRecycledKg: 100.0,
          reportingMonth: apr,
        ),
      ],
      includeStudentPaperBaseline: true,
    );

    // Student baseline: 1000 * 0.75 * 3.591 = 2693.25 kg
    expect(snap.paperStudentBaselineKg, closeTo(2693.25, 0.01));
    expect(snap.paperDeptKg, closeTo(359.1, 0.01));
    expect(snap.paperKg, closeTo(3052.35, 0.01));

    // Scopes
    expect(snap.scope1Kg, closeTo(260.348 + 268.4 + 567.72, 0.01));
    expect(snap.scope2Kg, closeTo(792.0, 0.01));
    expect(snap.scope3Kg, closeTo(89.7832 + 3052.35, 0.01));

    // Offsets
    expect(snap.totalOffsetsKg, closeTo(792.0 + 525.0 + 180.0, 0.01));
    expect(
      snap.netEmissionsKg,
      closeTo(snap.grossEmissionsKg - snap.totalOffsetsKg, 0.01),
    );
    expect(snap.perCapitaKg, closeTo(snap.netEmissionsKg / 1200.0, 0.001));
    expect(snap.perSqmKg, closeTo(snap.netEmissionsKg / 10000.0, 0.001));
    expect(snap.monthlySeries.length, equals(1));
  });

  test('Phase 7 - Unfloored negative net emissions preserved & baseline toggle',
      () {
    final apr = DateTime(2026, 4, 1);
    const inst = Institution(
      id: 'inst-1',
      name: 'Green Campus',
      createdBy: 'u-1',
      studentCount: 1000,
      totalPopulation: 500,
    );

    final negSnap = EmissionCalculationService.calculate(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      institution: inst,
      solar: [
        SolarActivity(
          id: 's1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          arrayName: 'Large Solar Farm',
          capacityKw: 200.0,
          monthlyGenerationKwh: 10000.0, // 7920 kg offset
          reportingMonth: apr,
        ),
      ],
      trees: const [
        TreeActivity(
          id: 't1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          speciesKey: 'banyan',
          treeCount: 100, // 6000 kg offset
        ),
      ],
      includeStudentPaperBaseline: false,
    );

    expect(negSnap.grossEmissionsKg, equals(0.0));
    expect(negSnap.totalOffsetsKg, closeTo(13920.0, 0.01));
    expect(negSnap.netEmissionsKg, closeTo(-13920.0, 0.01));
    expect(negSnap.netTons, closeTo(-13.92, 0.001));
    expect(negSnap.isCarbonNegative, isTrue);
    expect(negSnap.paperStudentBaselineKg, equals(0.0));
  });

  test('Phase 7 - CalculationSnapshot.fromJson parses persisted DB snapshot',
      () {
    final parsed = CalculationSnapshot.fromJson({
      'id': 'snap-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'scope1_kg': 1200.0,
      'scope2_kg': 2500.0,
      'scope3_kg': 800.0,
      'gross_emissions_kg': 4500.0,
      'total_offsets_kg': 5000.0,
      'net_emissions_kg': -500.0,
      'vehicle_kg': 400.0,
      'energy_kg': 2500.0,
      'generator_kg': 500.0,
      'lpg_kg': 300.0,
      'paper_kg': 800.0,
      'solar_offset_kg': 3000.0,
      'tree_sink_kg': 1500.0,
      'waste_offset_kg': 500.0,
      'include_student_paper_baseline': true,
      'per_capita_kg': -1.0,
      'per_sqm_kg': -0.25,
      'breakdown_json': {
        'paper_dept_kg': 300.0,
        'paper_student_baseline_kg': 500.0,
      },
      'monthly_series_json': [
        {
          'month': '2026-04-01',
          'scope1_kg': 1200.0,
          'scope2_kg': 2500.0,
          'scope3_kg': 300.0,
          'gross_kg': 4000.0,
          'offset_kg': 3500.0,
          'net_kg': 500.0,
        },
      ],
      'factor_version': 'v1.0.0',
      'calculation_version': 'calc-v1.0.0',
      'calculated_at': '2026-12-08T10:00:00Z',
    });

    expect(parsed.isCarbonNegative, isTrue);
    expect(parsed.netTons, closeTo(-0.5, 0.001));
    expect(parsed.paperDeptKg, equals(300.0));
    expect(parsed.monthlySeries.length, equals(1));
    expect(parsed.monthlySeries.first.netTons, closeTo(0.5, 0.001));
  });

  testWidgets('Phase 7 - Summary widgets & snapshot provider guards',
      (WidgetTester tester) async {
    final snapshotProvider = CalculationSnapshotProvider();
    snapshotProvider.reset();
    final res =
        await snapshotProvider.recomputeAndSaveSnapshot(WorkspaceProvider());
    expect(res.success, isFalse);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: FinalSummaryTab(onOpenPdfReport: () {}),
          ),
          bottomNavigationBar: DockedSummaryBar(
            onOpenFinalTab: () {},
            onExportCsv: () {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('NET CARBON FOOTPRINT'), findsOneWidget);
    expect(find.text('Verified Calculation Snapshot'), findsOneWidget);
    expect(find.text('View Summary'), findsOneWidget);

    expect(
      snapshotProvider.areCategoriesReady(WorkspaceProvider()),
      isTrue,
    );
    snapshotProvider.scheduleAutoSync(WorkspaceProvider());
    expect(snapshotProvider.hasLoaded, isFalse);
  });
}

