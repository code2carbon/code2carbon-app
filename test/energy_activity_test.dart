import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/energy_activity_model.dart';
import 'package:code2carbon/features/calculator/providers/energy_provider.dart';
import 'package:code2carbon/features/calculator/widgets/energy_ledger_widget.dart';

void main() {
  test('Phase 6 (Energy) - EnergyActivity JSON parsing & diesel exclusion', () {
    final grid = EnergyActivity.fromJson({
      'id': 'eng-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'energy_source': 'purchased-grid',
      'meter_number': 'MTR-101',
      'monthly_consumption_kwh': 20000.0,
      'reporting_month': '2026-04-01',
      'notes': 'Academic block',
    });

    expect(grid.scope, equals('Scope 2'));
    expect(grid.factor, equals(0.792));
    expect(grid.meterNumber, equals('MTR-101'));
    expect(grid.monthlyTons, closeTo(15.84, 0.001));

    expect(
      EnergyActivityInput.validateSource('diesel-generator'),
      isNotNull,
    );
    expect(
      EnergyActivityInput.validateSource('purchased-grid'),
      isNull,
    );
  });

  test('Phase 6 (Energy) - EnergyActivityInput normalizes month & trims meter', () {
    final input = EnergyActivityInput(
      energySource: 'coal-power',
      meterNumber: '  MTR-202  ',
      monthlyConsumptionKwh: 5000.0,
      reportingMonth: DateTime(2026, 6, 15),
      notes: '  Thermal feed  ',
    );

    final payload = input.toInsertPayload(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      userId: 'user-1',
    );

    expect(payload['meter_number'], equals('MTR-202'));
    expect(payload['reporting_month'], equals('2026-06-01'));
    expect(payload['notes'], equals('Thermal feed'));
  });

  test('Phase 6 (Energy) - EnergyProvider rejects mutations without workspace',
      () async {
    final provider = EnergyProvider();
    provider.reset();

    final badSource = await provider.createEnergy(
      EnergyActivityInput(
        energySource: 'diesel-generator',
        meterNumber: 'DG-1',
        monthlyConsumptionKwh: 100,
        reportingMonth: DateTime(2026, 4, 1),
      ),
    );
    expect(badSource.success, isFalse);

    final noWorkspace = await provider.createEnergy(
      EnergyActivityInput(
        energySource: 'purchased-grid',
        meterNumber: 'MTR-1',
        monthlyConsumptionKwh: 1000,
        reportingMonth: DateTime(2026, 4, 1),
      ),
    );
    expect(noWorkspace.success, isFalse);
  });

  testWidgets('Phase 6 (Energy) - EnergyLedgerWidget renders cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: EnergyLedgerWidget()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Electricity & Energy'), findsOneWidget);
    expect(find.text('Add Meter'), findsOneWidget);
  });
}

