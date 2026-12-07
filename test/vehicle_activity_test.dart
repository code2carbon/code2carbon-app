import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:code2carbon/features/calculator/models/vehicle_activity_model.dart';
import 'package:code2carbon/features/calculator/providers/vehicle_provider.dart';
import 'package:code2carbon/features/calculator/repositories/activity_repository_base.dart';
import 'package:code2carbon/features/calculator/services/activity_validators.dart';
import 'package:code2carbon/features/calculator/widgets/vehicle_ledger_widget.dart';

void main() {
  test('Phase 5 - VehicleActivity JSON parsing & scope resolution', () {
    final bus = VehicleActivity.fromJson({
      'id': 'veh-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'updated_by': 'user-1',
      'vehicle_type': 'bus',
      'fuel_type': 'diesel',
      'ownership_type': 'institute-owned',
      'vehicle_count': 4,
      'distance_km_per_day': 40.0,
      'operating_days_per_month': 22,
      'reporting_month': '2026-04-01',
      'notes': 'Campus shuttle',
    });

    expect(bus.scope, equals('Scope 1'));
    expect(bus.vehicleCount, equals(4));
    expect(bus.operatingDaysPerMonth, equals(22));
    expect(bus.reportingMonth, equals(DateTime(2026, 4, 1)));
    expect(bus.monthlyKg, greaterThan(0));

    final evBus = VehicleActivity.fromJson({
      'id': 'veh-2',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'vehicle_type': 'bus',
      'fuel_type': 'electric',
      'ownership_type': 'institute-owned',
      'vehicle_count': 2,
      'distance_km_per_day': 30.0,
      'operating_days_per_month': 20,
      'reporting_month': '2026-04-01',
    });
    expect(evBus.scope, equals('Scope 2'));

    final commuter = VehicleActivity.fromJson({
      'id': 'veh-3',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-2',
      'vehicle_type': 'car',
      'fuel_type': 'petrol',
      'ownership_type': 'staff-owned',
      'vehicle_count': 15,
      'distance_km_per_day': 20.0,
      'operating_days_per_month': 20,
      'reporting_month': '2026-05-01',
    });
    expect(commuter.scope, equals('Scope 3'));
  });

  test('Phase 5 - VehicleActivityInput normalizes month and audit payload', () {
    final input = VehicleActivityInput(
      vehicleType: 'van',
      fuelType: 'cng',
      ownershipType: 'institute-owned',
      vehicleCount: 3,
      distanceKmPerDay: 28.5,
      operatingDaysPerMonth: 24,
      reportingMonth: DateTime(2026, 12, 19),
      notes: '  Admin vans  ',
    );

    final insertPayload = input.toInsertPayload(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      userId: 'user-1',
    );

    expect(insertPayload['institution_id'], equals('inst-1'));
    expect(insertPayload['reporting_period_id'], equals('per-1'));
    expect(insertPayload['created_by'], equals('user-1'));
    expect(insertPayload['reporting_month'], equals('2026-12-01'));
    expect(insertPayload['notes'], equals('Admin vans'));
  });

  test('Phase 5 - ActivityValidators and error mapping', () {
    expect(
      ActivityValidators.validateNonNegativeInt('0', label: 'Count', min: 1),
      isNotNull,
    );
    expect(
      ActivityValidators.validateNonNegativeInt('32', label: 'Days', max: 31),
      isNotNull,
    );
    expect(
      ActivityValidators.validateNonNegativeInt('22', label: 'Days', max: 31),
      isNull,
    );
    expect(
      ActivityValidators.validateNonNegativeDouble('-1', label: 'Distance'),
      isNotNull,
    );
    expect(
      ActivityValidators.validateNonNegativeDouble('12.5', label: 'Distance'),
      isNull,
    );

    final months = ActivityValidators.monthsInRange(
      DateTime(2026, 4, 1),
      DateTime(2027, 3, 31),
    );
    expect(months.length, equals(12));
    expect(months.first, equals(DateTime(2026, 4, 1)));
    expect(months.last, equals(DateTime(2027, 3, 1)));

    expect(
      ActivityRepositoryBase.mapErrorMessage(
        const PostgrestException(
          message: 'new row violates row-level security policy',
          code: '42501',
        ),
      ),
      contains('do not have permission'),
    );
    expect(
      ActivityRepositoryBase.mapErrorMessage(
        const PostgrestException(
          message: 'Cannot create or modify activity records in a closed reporting period',
        ),
      ),
      contains('closed'),
    );
  });

  test('Phase 5 - VehicleProvider rejects mutations without active workspace',
      () async {
    final provider = VehicleProvider();
    provider.reset();

    final createRes = await provider.createVehicle(
      VehicleActivityInput(
        vehicleType: 'car',
        fuelType: 'petrol',
        ownershipType: 'institute-owned',
        vehicleCount: 2,
        distanceKmPerDay: 20,
        reportingMonth: DateTime(2026, 4, 1),
      ),
    );
    expect(createRes.success, isFalse);

    final deleteRes = await provider.deleteVehicle('veh-1');
    expect(deleteRes.success, isFalse);
  });

  testWidgets('Phase 5 - VehicleLedgerWidget renders cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: VehicleLedgerWidget()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Vehicle Fleet & Commute'), findsOneWidget);
    expect(find.text('Add Entry'), findsOneWidget);
  });
}

