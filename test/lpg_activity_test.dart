import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/lpg_activity_model.dart';
import 'package:code2carbon/features/calculator/providers/lpg_provider.dart';
import 'package:code2carbon/features/calculator/widgets/lpg_ledger_widget.dart';

void main() {
  test('Phase 6 (LPG) - LpgActivity JSON parsing & single-factor emission math',
      () {
    final lpg = LpgActivity.fromJson({
      'id': 'lpg-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'location_key': 'faculty-dining',
      'custom_location': '',
      'cylinder_count': 15.0,
      'cylinder_weight_kg': 19.0,
      'reporting_month': '2026-04-01',
      'notes': 'Hostel mess',
    });

    expect(lpg.scope, equals('Scope 1'));
    expect(lpg.displayLocation, equals('Faculty Club Dining'));
    expect(lpg.totalLpgKg, closeTo(285.0, 0.01));
    expect(lpg.factor, equals(2.988));
    // Verify single-factor calculation (285.0 * 2.988 = 851.58 kg, no double-factor)
    expect(lpg.monthlyKg, closeTo(851.58, 0.01));
    expect(lpg.monthlyTons, closeTo(0.85158, 0.0001));
  });

  test('Phase 6 (LPG) - LpgActivityInput normalizes month & custom location',
      () {
    final presetInput = LpgActivityInput(
      locationKey: 'boys-hostel-mess',
      customLocation: 'Should be cleared for presets',
      cylinderCount: 12.0,
      cylinderWeightKg: 19.0,
      reportingMonth: DateTime(2026, 6, 18),
      notes: '  June mess consumption  ',
    );
    final presetPayload = presetInput.toInsertPayload(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      userId: 'user-1',
    );
    expect(presetPayload['location_key'], equals('boys-hostel-mess'));
    expect(presetPayload['custom_location'], equals(''));
    expect(presetPayload['reporting_month'], equals('2026-06-01'));
    expect(presetPayload['notes'], equals('June mess consumption'));

    final customInput = LpgActivityInput(
      locationKey: 'other',
      customLocation: '  Sports Complex Pantry  ',
      cylinderCount: 5.0,
      cylinderWeightKg: 14.2,
      reportingMonth: DateTime(2026, 6, 18),
    );
    final customPayload = customInput.toUpdatePayload();
    expect(customPayload['location_key'], equals('other'));
    expect(customPayload['custom_location'], equals('Sports Complex Pantry'));
  });

  test('Phase 6 (LPG) - LpgProvider rejects mutations without active workspace',
      () async {
    final provider = LpgProvider();
    provider.reset();

    final res = await provider.createLpg(
      LpgActivityInput(
        cylinderCount: 10.0,
        reportingMonth: DateTime(2026, 4, 1),
      ),
    );
    expect(res.success, isFalse);
  });

  testWidgets('Phase 6 (LPG) - LpgLedgerWidget renders cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: LpgLedgerWidget()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('LPG Dining & Mess'), findsOneWidget);
    expect(find.text('Add LPG'), findsOneWidget);
  });
}

