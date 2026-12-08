import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/tree_activity_model.dart';
import 'package:code2carbon/features/calculator/providers/tree_provider.dart';
import 'package:code2carbon/features/calculator/widgets/tree_offset_widget.dart';

void main() {
  test('Phase 6 (Tree) - TreeActivity JSON parsing & species absorption rates',
      () {
    final neem = TreeActivity.fromJson({
      'id': 'tree-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'species_key': 'neem',
      'custom_species_name': '',
      'tree_count': 100,
      'notes': 'North campus avenue',
    });

    expect(neem.displaySpecies, equals('Neem'));
    expect(neem.absorptionRateKg, equals(52.5));
    expect(neem.annualOffsetKg, closeTo(5250.0, 0.01));
    expect(neem.annualOffsetTons, closeTo(5.25, 0.001));

    final custom = TreeActivity.fromJson({
      'id': 'tree-2',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'species_key': 'other',
      'custom_species_name': 'Silver Oak',
      'tree_count': 20,
      'custom_absorption_rate_kg': 30.0,
    });
    expect(custom.displaySpecies, equals('Silver Oak'));
    expect(custom.absorptionRateKg, equals(30.0));
    expect(custom.annualOffsetTons, closeTo(0.6, 0.001));
  });

  test('Phase 6 (Tree) - TreeActivityInput formats native vs custom species',
      () {
    final nativeInput = TreeActivityInput(
      speciesKey: 'banyan',
      customSpeciesName: 'Ignored',
      treeCount: 15,
      customAbsorptionRateKg: 99.0,
      notes: '  Quad trees  ',
    );
    final nativePayload = nativeInput.toInsertPayload(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      userId: 'user-1',
    );
    expect(nativePayload['species_key'], equals('banyan'));
    expect(nativePayload['custom_species_name'], equals(''));
    expect(nativePayload['custom_absorption_rate_kg'], isNull);
    expect(nativePayload['notes'], equals('Quad trees'));

    final customInput = TreeActivityInput(
      speciesKey: 'other',
      customSpeciesName: '  Deodar Cedar  ',
      treeCount: 40,
      customAbsorptionRateKg: 28.5,
    );
    final customPayload = customInput.toUpdatePayload();
    expect(customPayload['species_key'], equals('other'));
    expect(customPayload['custom_species_name'], equals('Deodar Cedar'));
    expect(customPayload['custom_absorption_rate_kg'], equals(28.5));
  });

  test('Phase 6 (Tree) - TreeProvider rejects without workspace', () async {
    final provider = TreeProvider();
    provider.reset();

    final res = await provider.createTree(
      const TreeActivityInput(
        speciesKey: 'neem',
        treeCount: 25,
      ),
    );
    expect(res.success, isFalse);
  });

  testWidgets('Phase 6 (Tree) - TreeOffsetWidget renders cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: TreeOffsetWidget()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Native Tree Carbon Sinks'), findsOneWidget);
    expect(find.text('Add Grove'), findsOneWidget);
  });
}

