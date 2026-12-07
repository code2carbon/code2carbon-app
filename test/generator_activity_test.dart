import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/generator_activity_model.dart';
import 'package:code2carbon/features/calculator/providers/generator_provider.dart';
import 'package:code2carbon/features/calculator/widgets/generator_ledger_widget.dart';

void main() {
  test('Phase 6 (Generator) - GeneratorActivity JSON parsing & factor', () {
    final dg = GeneratorActivity.fromJson({
      'id': 'gen-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'generator_type': 'Library DG',
      'fuel_type': 'diesel',
      'monthly_fuel_consumption_litres': 500.0,
      'reporting_month': '2026-04-01',
      'notes': 'Backup hours',
    });

    expect(dg.scope, equals('Scope 1'));
    expect(dg.factor, equals(2.684));
    expect(dg.monthlyKg, closeTo(1342.0, 0.01));
    expect(dg.monthlyTons, closeTo(1.342, 0.001));
  });

  test('Phase 6 (Generator) - GeneratorActivityInput normalizes month & trims',
      () {
    final input = GeneratorActivityInput(
      generatorType: '  Hostel Backup DG  ',
      fuelType: 'diesel',
      monthlyFuelConsumptionLitres: 250.0,
      reportingMonth: DateTime(2026, 7, 20),
      notes: '  July runtime  ',
    );

    final payload = input.toInsertPayload(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      userId: 'user-1',
    );

    expect(payload['generator_type'], equals('Hostel Backup DG'));
    expect(payload['reporting_month'], equals('2026-07-01'));
    expect(payload['notes'], equals('July runtime'));
  });

  test('Phase 6 (Generator) - GeneratorProvider rejects without workspace',
      () async {
    final provider = GeneratorProvider();
    provider.reset();

    final res = await provider.createGenerator(
      GeneratorActivityInput(
        generatorType: 'DG-1',
        monthlyFuelConsumptionLitres: 100,
        reportingMonth: DateTime(2026, 4, 1),
      ),
    );
    expect(res.success, isFalse);
  });

  testWidgets('Phase 6 (Generator) - GeneratorLedgerWidget renders cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: GeneratorLedgerWidget()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Diesel Generators'), findsOneWidget);
    expect(find.text('Add GenSet'), findsOneWidget);
  });
}

