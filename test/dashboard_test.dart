import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/calculation_snapshot_model.dart';
import 'package:code2carbon/features/dashboard/models/dashboard_data_model.dart'
    as dash;
import 'package:code2carbon/features/dashboard/screens/dashboard_screen.dart';
import 'package:code2carbon/features/dashboard/services/dashboard_mapper.dart';
import 'package:code2carbon/features/dashboard/widgets/dashboard_kpi_grid.dart';
import 'package:code2carbon/features/dashboard/widgets/emission_sources_breakdown.dart';
import 'package:code2carbon/features/dashboard/widgets/monthly_trend_chart.dart';
import 'package:code2carbon/features/dashboard/widgets/scope_donut_chart.dart';
import 'package:code2carbon/features/institutions/models/institution_model.dart';

void main() {
  test('Phase 8 - DashboardMapper maps snapshot, comparison, & ranked hotspots',
      () {
    final prev = CalculationSnapshot(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-0',
      scope1Kg: 10000.0, // 10 t
      scope2Kg: 20000.0, // 20 t
      scope3Kg: 10000.0, // 10 t
      grossEmissionsKg: 40000.0, // 40 t
      totalOffsetsKg: 5000.0,
      netEmissionsKg: 35000.0,
      vehicleKg: 5000.0,
      energyKg: 20000.0,
      generatorKg: 3000.0,
      lpgKg: 2000.0,
      paperKg: 10000.0,
      solarOffsetKg: 5000.0,
      treeSinkKg: 0.0,
      wasteOffsetKg: 0.0,
    );

    final current = CalculationSnapshot(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      scope1Kg: 8000.0, // 8 t (-20%)
      scope2Kg: 15000.0, // 15 t (-25%)
      scope3Kg: 9000.0, // 9 t (-10%)
      grossEmissionsKg: 32000.0, // 32 t (-20%)
      totalOffsetsKg: 12000.0, // 12 t
      netEmissionsKg: 20000.0, // 20 t
      vehicleKg: 6000.0, // #2 hotspot (6 t)
      energyKg: 15000.0, // #1 hotspot (15 t)
      generatorKg: 1500.0,
      lpgKg: 500.0,
      paperKg: 9000.0, // #2? wait 9t > 6t -> #2!
      solarOffsetKg: 8000.0,
      treeSinkKg: 3000.0,
      wasteOffsetKg: 1000.0,
      perCapitaKg: 200.0, // 0.2 t
      perSqmKg: 4.0,
      monthlySeries: [
        MonthlyEmissionPoint(
          month: DateTime(2026, 4, 1),
          scope1Kg: 4000,
          scope2Kg: 8000,
          scope3Kg: 4000,
          grossKg: 16000,
          offsetKg: 5000,
          netKg: 11000,
        ),
      ],
    );

    final inst = const Institution(
      id: 'inst-1',
      name: 'PCCOE Campus',
      createdBy: 'u-1',
      totalPopulation: 100,
      builtUpArea: 5000,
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

    final mapped = DashboardMapper.fromSnapshot(
      snapshot: current,
      institution: inst,
      activePeriod: period,
      previousSnapshot: prev,
      previousPeriodLabel: 'FY 2025-26',
      isPersistedSnapshot: true,
    );

    expect(mapped.institutionName, equals('PCCOE Campus'));
    expect(mapped.periodLabel, equals('FY 2026-27'));
    expect(mapped.auditStatus, equals('Verified Snapshot'));
    expect(mapped.hasComparison, isTrue);
    expect(mapped.comparisonLabel, equals('vs FY 2025-26'));
    expect(mapped.grossYoyPct, closeTo(-20.0, 0.01));
    expect(mapped.scope2YoyPct, closeTo(-25.0, 0.01));
    expect(mapped.totalNetTons, closeTo(20.0, 0.01));
    expect(mapped.esgGrade, equals('A · Gold Standard'));
    expect(mapped.monthlyTrends.single.month, equals('Apr 26'));
    expect(mapped.categories.first.name, equals('Electricity & Grid Energy'));
    expect(mapped.categories.first.tons, closeTo(15.0, 0.01));
    expect(mapped.categories[1].name, equals('Academic & Admin Paper'));
  });

  test('Phase 8 - DashboardMapper handles empty and net-negative periods', () {
    const emptySnap = CalculationSnapshot(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      scope1Kg: 0,
      scope2Kg: 0,
      scope3Kg: 0,
      grossEmissionsKg: 0,
      totalOffsetsKg: 0,
      netEmissionsKg: 0,
      vehicleKg: 0,
      energyKg: 0,
      generatorKg: 0,
      lpgKg: 0,
      paperKg: 0,
      solarOffsetKg: 0,
      treeSinkKg: 0,
      wasteOffsetKg: 0,
    );

    final emptyModel = DashboardMapper.fromSnapshot(snapshot: emptySnap);
    expect(emptyModel.isEmpty, isTrue);
    expect(emptyModel.auditStatus, equals('Awaiting Logs'));
    expect(emptyModel.esgGrade, equals('Pending Data'));
    expect(emptyModel.hasComparison, isFalse);

    const negSnap = CalculationSnapshot(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      scope1Kg: 0,
      scope2Kg: 0,
      scope3Kg: 0,
      grossEmissionsKg: 0,
      totalOffsetsKg: 10000,
      netEmissionsKg: -10000,
      vehicleKg: 0,
      energyKg: 0,
      generatorKg: 0,
      lpgKg: 0,
      paperKg: 0,
      solarOffsetKg: 10000,
      treeSinkKg: 0,
      wasteOffsetKg: 0,
    );

    final negModel = DashboardMapper.fromSnapshot(snapshot: negSnap);
    expect(negModel.totalNetTons, closeTo(-10.0, 0.01));
    expect(negModel.esgGrade, equals('A+ · Net Zero / Sink'));
  });

  testWidgets(
      'Phase 8 - DashboardScreen & empty/single-point charts render without crash',
      (WidgetTester tester) async {
    const emptyData = dash.DashboardDataModel(
      institutionName: 'Empty Campus',
      periodLabel: 'FY 2026-27',
      auditStatus: 'Awaiting Logs',
      hasComparison: false,
      totalGrossTons: 0,
      totalNetTons: 0,
      totalOffsetsTons: 0,
      scope1Tons: 0,
      scope2Tons: 0,
      scope3Tons: 0,
      grossYoyPct: 0,
      scope1YoyPct: 0,
      scope2YoyPct: 0,
      scope3YoyPct: 0,
      perCapitaTons: 0,
      perSqmKg: 0,
      esgGrade: 'Pending Data',
      totalPopulation: 0,
      builtUpAreaSqm: 0,
      monthlyTrends: [],
      categories: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: const [
                DashboardKpiGrid(data: emptyData),
                ScopeDonutChart(data: emptyData),
                MonthlyTrendChart(monthlyData: []),
                MonthlyTrendChart(
                  monthlyData: [
                    dash.MonthlyEmissionPoint(month: 'Apr 26', emissionsTons: 2.5),
                  ],
                ),
                EmissionSourcesBreakdown(categories: []),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.text('No monthly activity logs recorded for this period yet.'),
      findsOneWidget,
    );
    expect(
      find.text('No emission sources logged yet for this reporting period.'),
      findsOneWidget,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: DashboardScreen(onNavigateToCalculator: () {}),
      ),
    );
    await tester.pump();
    expect(find.text('Carbon Intelligence Hub'), findsOneWidget);
  });

  testWidgets(
      'DashboardKpiGrid & ScopeDonutChart format >=10t figures with 2 decimal precision',
      (WidgetTester tester) async {
    const data = dash.DashboardDataModel(
      institutionName: 'PCCOE Nigdi',
      periodLabel: 'FY 2026-27',
      auditStatus: 'Verified Snapshot',
      hasComparison: false,
      totalGrossTons: 21.36,
      totalNetTons: 10.98,
      totalOffsetsTons: 10.38,
      scope1Tons: 12.34,
      scope2Tons: 5.02,
      scope3Tons: 4.00,
      grossYoyPct: 0,
      scope1YoyPct: 0,
      scope2YoyPct: 0,
      scope3YoyPct: 0,
      perCapitaTons: 0.01,
      perSqmKg: 0.5,
      esgGrade: 'A · Gold Standard',
      totalPopulation: 1000,
      builtUpAreaSqm: 20000,
      monthlyTrends: [],
      categories: [],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: const [
                DashboardKpiGrid(data: data),
                ScopeDonutChart(data: data),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('10.98'), findsOneWidget);
    expect(find.text('21.36 t'), findsNWidgets(3));
    expect(find.text('-10.38 t'), findsOneWidget);
    expect(find.text('12.34 t'), findsOneWidget);
    expect(find.text('11.0'), findsNothing);
    expect(find.text('21.4 t'), findsNothing);
    expect(find.text('-10.4 t'), findsNothing);
  });
}

