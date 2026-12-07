import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:code2carbon/features/institutions/models/institution_model.dart';
import 'package:code2carbon/features/institutions/screens/institution_onboarding_screen.dart';
import 'package:code2carbon/features/institutions/services/institution_service.dart';
import 'package:code2carbon/features/institutions/widgets/workspace_context_bar.dart';

void main() {
  test('Phase 3 - Institution, Membership, and ReportingPeriod JSON parsing', () {
    final membership = InstitutionMembership.fromJson({
      'id': 'mem-1',
      'institution_id': 'inst-1',
      'user_id': 'user-1',
      'role': 'owner',
      'status': 'active',
      'joined_at': '2026-12-07T10:00:00Z',
      'institutions': {
        'id': 'inst-1',
        'name': 'Greenfield University',
        'institution_type': 'university',
        'city': 'Pune',
        'state': 'Maharashtra',
        'country': 'India',
        'student_count': 3000,
        'built_up_area': 28900.0,
        'created_by': 'user-1',
      },
    });

    expect(membership.isActive, isTrue);
    expect(membership.isOwner, isTrue);
    expect(membership.institution, isNotNull);
    expect(membership.institution!.name, equals('Greenfield University'));
    expect(
      membership.institution!.locationLabel,
      equals('Pune, Maharashtra, India'),
    );

    final period = ReportingPeriod.fromJson({
      'id': 'per-1',
      'institution_id': 'inst-1',
      'name': 'FY 2026-27',
      'start_date': '2026-04-01',
      'end_date': '2027-03-31',
      'status': 'active',
      'created_by': 'user-1',
    });

    expect(period.name, equals('FY 2026-27'));
    expect(period.startDate, equals(DateTime(2026, 4, 1)));
    expect(period.endDate, equals(DateTime(2027, 3, 31)));
  });

  test('Phase 3 - InstitutionService validation & fiscal year helpers', () {
    expect(
      InstitutionService.validateRequiredName('', label: 'Institution name'),
      isNotNull,
    );
    expect(
      InstitutionService.validateRequiredName('Greenfield College'),
      isNull,
    );
    expect(InstitutionService.validateOptionalEmail(''), isNull);
    expect(InstitutionService.validateOptionalEmail('bad-email'), isNotNull);
    expect(
      InstitutionService.validateOptionalEmail('admin@campus.edu'),
      isNull,
    );
    expect(
      InstitutionService.validateOptionalNonNegativeDouble('-5'),
      isNotNull,
    );
    expect(
      InstitutionService.validateOptionalNonNegativeDouble('45.5'),
      isNull,
    );
    expect(
      InstitutionService.validateOptionalNonNegativeInt('12.5'),
      isNotNull,
    );
    expect(
      InstitutionService.validateOptionalNonNegativeInt('500'),
      isNull,
    );

    expect(
      InstitutionService.validatePeriodDates(
        DateTime(2026, 4, 1),
        DateTime(2026, 4, 1),
      ),
      isNotNull,
    );
    expect(
      InstitutionService.validatePeriodDates(
        DateTime(2026, 4, 1),
        DateTime(2027, 3, 31),
      ),
      isNull,
    );

    final fy = InstitutionService.defaultReportingPeriod(DateTime(2026, 12, 7));
    expect(fy.name, equals('FY 2026-27'));
    expect(fy.startDate, equals(DateTime(2026, 4, 1)));
    expect(fy.endDate, equals(DateTime(2027, 3, 31)));
  });

  test('Phase 3 - InstitutionService maps RLS and overlap errors clearly', () {
    expect(
      InstitutionService.mapErrorMessage(
        const PostgrestException(
          message: 'new row violates row-level security policy',
          code: '42501',
        ),
      ),
      contains('Permission error'),
    );
    expect(
      InstitutionService.mapErrorMessage(
        const PostgrestException(
          message: 'Reporting period dates overlap an existing period',
        ),
      ),
      contains('overlap'),
    );
  });

  testWidgets(
      'Phase 3 - InstitutionOnboardingScreen renders Create/Join and validates',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: InstitutionOnboardingScreen(allowClose: false),
      ),
    );
    await tester.pump();

    expect(find.text('Institution Workspace Setup'), findsOneWidget);
    expect(find.text('Create Institution'), findsOneWidget);
    expect(find.text('Join with Invite'), findsOneWidget);

    await tester.ensureVisible(
      find.text('Create Institution & Open Workspace'),
    );
    await tester.tap(find.text('Create Institution & Open Workspace'));
    await tester.pump();

    expect(find.text('Institution name is required'), findsOneWidget);

    // Switch to Join with Invite tab
    await tester.ensureVisible(find.text('Join with Invite'));
    await tester.tap(find.text('Join with Invite'));
    await tester.pump();

    expect(find.text('Join Existing Institution'), findsOneWidget);
    expect(find.text('Accept & Join Institution'), findsOneWidget);
  });

  testWidgets('Phase 3 - WorkspaceContextBar hides when no institution active',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WorkspaceContextBar(onOpenSwitcher: () {}),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(WorkspaceContextBar), findsOneWidget);
    expect(find.byIcon(Icons.apartment_rounded), findsNothing);
  });
}

