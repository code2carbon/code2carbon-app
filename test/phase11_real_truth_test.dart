import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/calculation_snapshot_model.dart';
import 'package:code2carbon/features/calculator/models/energy_activity_model.dart';
import 'package:code2carbon/features/calculator/models/solar_activity_model.dart';
import 'package:code2carbon/features/calculator/models/tree_activity_model.dart';
import 'package:code2carbon/features/calculator/models/vehicle_activity_model.dart';
import 'package:code2carbon/features/calculator/services/calculator_engine.dart';
import 'package:code2carbon/features/calculator/services/workspace_csv_exporter.dart';
import 'package:code2carbon/features/calculator/widgets/institution_profile_card.dart';
import 'package:code2carbon/features/chatbot/widgets/ecobot_chat_drawer.dart';
import 'package:code2carbon/features/dashboard/widgets/esg_audit_simulator_sheet.dart';
import 'package:code2carbon/features/institutions/models/institution_model.dart';
import 'package:code2carbon/features/planner/models/initiative_model.dart';
import 'package:code2carbon/features/planner/screens/net_zero_planner_screen.dart';
import 'package:code2carbon/features/planner/widgets/trajectory_chart_widget.dart';

void main() {
  test('Phase 11 - WorkspaceCsvExporter generates escaped CSV from verified snapshot',
      () {
    final apr = DateTime(2026, 4, 1);
    const inst = Institution(
      id: 'inst-1',
      name: 'PCCOE, Pune Campus',
      totalPopulation: 3200,
      builtUpArea: 25000,
      studentCount: 2800,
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
    const snap = CalculationSnapshot(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      scope1Kg: 2500,
      scope2Kg: 8000,
      scope3Kg: 1500,
      grossEmissionsKg: 12000,
      totalOffsetsKg: 3500,
      netEmissionsKg: 8500,
      vehicleKg: 1500,
      energyKg: 8000,
      generatorKg: 600,
      lpgKg: 400,
      paperKg: 1500,
      paperStudentBaselineKg: 1500,
      solarOffsetKg: 2000,
      treeSinkKg: 1000,
      wasteOffsetKg: 500,
      includeStudentPaperBaseline: true,
      perCapitaKg: 2.65,
      perSqmKg: 0.34,
    );

    final csv = WorkspaceCsvExporter.generateCsv(
      institution: inst,
      period: period,
      snapshot: snap,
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
          distanceKmPerDay: 50,
          operatingDaysPerMonth: 20,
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
          meterNumber: 'M-01',
          monthlyConsumptionKwh: 1000,
          reportingMonth: apr,
        ),
      ],
      solar: [
        SolarActivity(
          id: 's1',
          institutionId: 'inst-1',
          reportingPeriodId: 'per-1',
          createdBy: 'u-1',
          arrayName: 'Main, North Block',
          capacityKw: 25,
          monthlyGenerationKwh: 2000,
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
          treeCount: 10,
        ),
      ],
    );

    expect(csv, contains('"PCCOE, Pune Campus"'));
    expect(csv, contains('"Main, North Block (25.0 kW)"'));
    expect(csv, contains('Net Carbon Footprint,8.5000,tCO2e'));
    expect(csv, contains('Vehicle,2026-04,BUS (diesel) - institute-owned'));
    expect(csv, contains('Paper Baseline,-,Student Paper Headcount Baseline'));
  });

  testWidgets(
      'Phase 11 - NetZeroPlannerScreen & TrajectoryChartWidget remove 82.5 fallback',
      (WidgetTester tester) async {
    CalculatorEngine(); // Ensure initialized
    await tester.pumpWidget(
      const MaterialApp(
        home: NetZeroPlannerScreen(currentBaselineTons: 0.0),
      ),
    );
    await tester.pump();

    expect(find.textContaining('82.5'), findsNothing);
    expect(find.textContaining('Net Baseline: 0.00 tCO₂e'), findsOneWidget);
    expect(
      find.textContaining('Log emission activities in the Calculator'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TrajectoryChartWidget(
            baselineTons: -12.4,
            totalSavingsTons: 5.0,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.textContaining('already Net Carbon Negative (-12.40 tCO₂e)'),
      findsOneWidget,
    );
  });

  testWidgets('Phase 11 - EsgAuditSimulatorSheet & EcoBot respond without fake delay',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: EsgAuditSimulatorSheet()),
      ),
    );
    await tester.pump();

    expect(find.text('Audit Readiness Checklist'), findsOneWidget);
    expect(find.textContaining('82.50'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(find.text('Inspect Guest Preview'), findsOneWidget);
    await tester.tap(find.text('Inspect Guest Preview'));
    await tester.pump();
    expect(
      find.textContaining('Guest preview inspected from local calculator entries'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: EcoBotChatDrawer()),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('📊 My Campus Summary'));
    await tester.pump();

    expect(find.text('Show my active campus carbon summary'), findsOneWidget);
    expect(find.textContaining('Guest Preview mode'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: InstitutionProfileCard())),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Guest Preview Mode'), findsOneWidget);
  });

  test('Phase 11 - InitiativeModel.fromSnapshot scales dynamically from real categories',
      () {
    const snap = CalculationSnapshot(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      scope1Kg: 10000,
      scope2Kg: 100000,
      scope3Kg: 20000,
      grossEmissionsKg: 130000,
      totalOffsetsKg: 0,
      netEmissionsKg: 130000,
      vehicleKg: 10000, // 10 t
      energyKg: 100000, // 100 t
      generatorKg: 0,
      lpgKg: 0,
      paperKg: 20000, // 20 t
      solarOffsetKg: 0,
      treeSinkKg: 0,
      wasteOffsetKg: 0,
    );

    final list = InitiativeModel.fromSnapshot(snap);
    final solar = list.firstWhere((e) => e.id == 'solar');
    final ev = list.firstWhere((e) => e.id == 'ev');
    final led = list.firstWhere((e) => e.id == 'led');
    final paper = list.firstWhere((e) => e.id == 'paper');

    expect(solar.savingsTons, closeTo(30.0, 0.01)); // 30% of 100t energy
    expect(ev.savingsTons, closeTo(8.0, 0.01)); // 80% of 10t vehicle
    expect(led.savingsTons, closeTo(15.0, 0.01)); // 15% of 100t energy
    expect(paper.savingsTons, closeTo(18.0, 0.01)); // 90% of 20t paper
  });
}

