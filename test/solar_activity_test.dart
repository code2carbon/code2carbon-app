import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/solar_activity_model.dart';
import 'package:code2carbon/features/calculator/providers/solar_provider.dart';
import 'package:code2carbon/features/calculator/widgets/solar_offset_widget.dart';

void main() {
  test('Phase 6 (Solar) - SolarActivity JSON parsing & offset factor', () {
    final solar = SolarActivity.fromJson({
      'id': 'sol-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'array_name': 'Science Wing Rooftop PV',
      'capacity_kw': 50.0,
      'monthly_generation_kwh': 6200.0,
      'reporting_month': '2026-04-01',
      'notes': 'Net metering meter #2',
    });

    expect(solar.categoryLabel, equals('Clean Offset'));
    expect(solar.factor, equals(0.792));
    expect(solar.monthlyOffsetKg, closeTo(4910.4, 0.01));
    expect(solar.monthlyOffsetTons, closeTo(4.9104, 0.0001));
  });

  test('Phase 6 (Solar) - SolarActivityInput normalizes month & trims', () {
    final input = SolarActivityInput(
      arrayName: '  Hostel Solar Block  ',
      capacityKw: 35.0,
      monthlyGenerationKwh: 3800.0,
      reportingMonth: DateTime(2026, 9, 25),
      notes: '  Inverter verified  ',
    );

    final payload = input.toInsertPayload(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      userId: 'user-1',
    );
    expect(payload['array_name'], equals('Hostel Solar Block'));
    expect(payload['reporting_month'], equals('2026-09-01'));
    expect(payload['notes'], equals('Inverter verified'));
  });

  test('Phase 6 (Solar) - SolarProvider rejects without workspace', () async {
    final provider = SolarProvider();
    provider.reset();

    final res = await provider.createSolar(
      SolarActivityInput(
        arrayName: 'Array 1',
        capacityKw: 10.0,
        monthlyGenerationKwh: 1200.0,
        reportingMonth: DateTime(2026, 4, 1),
      ),
    );
    expect(res.success, isFalse);
  });

  testWidgets('Phase 6 (Solar) - SolarOffsetWidget renders cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: SolarOffsetWidget()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Solar PV Clean Offsets'), findsOneWidget);
    expect(find.text('Add Array'), findsOneWidget);
  });
}

