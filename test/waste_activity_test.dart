import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/waste_activity_model.dart';
import 'package:code2carbon/features/calculator/providers/waste_provider.dart';
import 'package:code2carbon/features/calculator/widgets/waste_offset_widget.dart';

void main() {
  test('Phase 6 (Waste) - WasteActivity JSON parsing & material coefficients',
      () {
    final ewaste = WasteActivity.fromJson({
      'id': 'wst-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'material_key': 'ewaste',
      'monthly_recycled_kg': 100.0,
      'reporting_month': '2026-04-01',
      'notes': 'Certified e-waste vendor',
    });

    expect(ewaste.displayMaterial, equals('E-Waste'));
    expect(ewaste.categoryLabel, equals('Circular Offset'));
    expect(ewaste.factor, equals(2.20));
    expect(ewaste.monthlyOffsetKg, closeTo(220.0, 0.01));
    expect(ewaste.monthlyOffsetTons, closeTo(0.22, 0.001));
  });

  test('Phase 6 (Waste) - WasteActivityInput normalizes month & trims', () {
    final input = WasteActivityInput(
      materialKey: 'metal',
      monthlyRecycledKg: 80.0,
      reportingMonth: DateTime(2026, 10, 15),
      notes: '  Scrap metal batch  ',
    );

    final payload = input.toInsertPayload(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      userId: 'user-1',
    );
    expect(payload['material_key'], equals('metal'));
    expect(payload['reporting_month'], equals('2026-10-01'));
    expect(payload['notes'], equals('Scrap metal batch'));
  });

  test('Phase 6 (Waste) - WasteProvider rejects without workspace', () async {
    final provider = WasteProvider();
    provider.reset();

    final res = await provider.createWaste(
      WasteActivityInput(
        materialKey: 'organic',
        monthlyRecycledKg: 200.0,
        reportingMonth: DateTime(2026, 4, 1),
      ),
    );
    expect(res.success, isFalse);
  });

  testWidgets('Phase 6 (Waste) - WasteOffsetWidget renders cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: WasteOffsetWidget()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Waste Recycling & Offsets'), findsOneWidget);
    expect(find.text('Add Stream'), findsOneWidget);
  });
}

