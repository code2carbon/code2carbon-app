import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/features/calculator/models/paper_activity_model.dart';
import 'package:code2carbon/features/calculator/providers/paper_provider.dart';
import 'package:code2carbon/features/calculator/widgets/paper_ledger_widget.dart';

void main() {
  test('Phase 6 (Paper) - PaperActivity JSON parsing & student baseline math',
      () {
    final paper = PaperActivity.fromJson({
      'id': 'paper-1',
      'institution_id': 'inst-1',
      'reporting_period_id': 'per-1',
      'created_by': 'user-1',
      'department_name': 'Examination Cell',
      'ream_count': 40.0,
      'ream_weight_kg': 2.5,
      'reporting_month': '2026-04-01',
      'notes': 'Spring semester exams',
    });

    expect(paper.scope, equals('Scope 3'));
    expect(paper.departmentName, equals('Examination Cell'));
    expect(paper.totalKg, closeTo(100.0, 0.01));
    expect(paper.factor, equals(3.591));
    expect(paper.monthlyKg, closeTo(359.1, 0.01));
    expect(paper.monthlyTons, closeTo(0.3591, 0.0001));

    // Student baseline: 1000 students * 0.75 kg * 3.591 / 1000
    expect(PaperActivity.studentBaselineKgAnnual(1000), closeTo(750.0, 0.01));
    expect(
      PaperActivity.studentBaselineTonsAnnual(1000),
      closeTo(2.69325, 0.0001),
    );
  });

  test('Phase 6 (Paper) - PaperActivityInput normalizes month & trims', () {
    final input = PaperActivityInput(
      departmentName: '  Central Library  ',
      reamCount: 24.0,
      reamWeightKg: 2.5,
      reportingMonth: DateTime(2026, 8, 12),
      notes: '  Monthly printing  ',
    );

    final payload = input.toInsertPayload(
      institutionId: 'inst-1',
      reportingPeriodId: 'per-1',
      userId: 'user-1',
    );
    expect(payload['department_name'], equals('Central Library'));
    expect(payload['reporting_month'], equals('2026-08-01'));
    expect(payload['notes'], equals('Monthly printing'));
  });

  test('Phase 6 (Paper) - PaperProvider rejects without workspace', () async {
    final provider = PaperProvider();
    provider.reset();

    final res = await provider.createPaper(
      PaperActivityInput(
        departmentName: 'Admin Block',
        reamCount: 10.0,
        reportingMonth: DateTime(2026, 4, 1),
      ),
    );
    expect(res.success, isFalse);
  });

  testWidgets('Phase 6 (Paper) - PaperLedgerWidget renders cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: PaperLedgerWidget()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Paper & Headcount Ledger'), findsOneWidget);
    expect(find.text('Add Dept'), findsOneWidget);
  });
}

