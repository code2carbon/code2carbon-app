import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:code2carbon/features/members/models/member_models.dart';
import 'package:code2carbon/features/members/providers/members_provider.dart';
import 'package:code2carbon/features/members/services/member_service.dart';
import 'package:code2carbon/features/members/widgets/invite_staff_dialog.dart';

void main() {
  test('Phase 4 - MemberService role invite restrictions & validation', () {
    expect(
      MemberService.allowedInviteRolesFor('owner'),
      equals(['admin', 'editor', 'viewer']),
    );
    expect(
      MemberService.allowedInviteRolesFor('admin'),
      equals(['editor', 'viewer']),
    );
    expect(MemberService.allowedInviteRolesFor('editor'), isEmpty);
    expect(MemberService.allowedInviteRolesFor('viewer'), isEmpty);

    expect(MemberService.validateInviteEmail(''), isNotNull);
    expect(MemberService.validateInviteEmail('not-an-email'), isNotNull);
    expect(MemberService.validateInviteEmail('staff@campus.edu'), isNull);

    expect(MemberService.validateInviteToken(''), isNotNull);
    expect(MemberService.validateInviteToken('short'), isNotNull);
    expect(
      MemberService.validateInviteToken('0123456789abcdef0123456789abcdef'),
      isNull,
    );
  });

  test('Phase 4 - Role defaults & custom permission override matrix', () {
    final editorVehicles = MemberService.defaultPermissionForRole(
      'editor',
      AppModule.vehicles,
    );
    expect(editorVehicles.canView, isTrue);
    expect(editorVehicles.canCreate, isTrue);
    expect(editorVehicles.canUpdate, isTrue);
    expect(editorVehicles.canDelete, isFalse);

    final editorMembers = MemberService.defaultPermissionForRole(
      'editor',
      AppModule.members,
    );
    expect(editorMembers.canView, isTrue);
    expect(editorMembers.canCreate, isFalse);

    final viewerVehicles = MemberService.defaultPermissionForRole(
      'viewer',
      AppModule.vehicles,
    );
    expect(viewerVehicles.canView, isTrue);
    expect(viewerVehicles.canCreate, isFalse);
    expect(viewerVehicles.canUpdate, isFalse);

    final matrix = MemberService.buildEffectiveMatrix(
      role: 'editor',
      overrides: const [
        ModulePermission(
          module: AppModule.energy,
          canView: false,
          canCreate: false,
          canUpdate: false,
          canDelete: false,
        ),
      ],
    );
    final energy = matrix.firstWhere((m) => m.module == AppModule.energy);
    final vehicles = matrix.firstWhere((m) => m.module == AppModule.vehicles);
    expect(energy.canView, isFalse);
    expect(vehicles.canCreate, isTrue);
  });

  test('Phase 4 - Member models JSON parsing & error mapping', () {
    final member = InstitutionMemberDetail.fromJson({
      'membership_id': 'mem-1',
      'institution_id': 'inst-1',
      'user_id': 'user-2',
      'role': 'editor',
      'status': 'active',
      'joined_at': '2026-12-08T01:00:00Z',
      'full_name': 'Prof. Anita Rao',
      'email': 'anita@campus.edu',
    });
    expect(member.isActive, isTrue);
    expect(member.isOwner, isFalse);
    expect(member.fullName, equals('Prof. Anita Rao'));

    final invite = StaffInvitation.fromJson({
      'id': 'inv-1',
      'institution_id': 'inst-1',
      'email': 'anita@campus.edu',
      'role': 'editor',
      'status': 'pending',
      'expires_at': DateTime.now().add(const Duration(days: 5)).toIso8601String(),
    });
    expect(invite.isPending, isTrue);

    expect(
      MemberService.mapErrorMessage(
        const PostgrestException(
          message: 'Institution must retain at least one active owner',
        ),
      ),
      contains('at least one active owner'),
    );
  });

  testWidgets('Phase 4 - InviteStaffDialog validates email and limits roles',
      (WidgetTester tester) async {
    final provider = MembersProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InviteStaffDialog(
            institutionId: 'inst-1',
            actorRole: 'admin',
            membersProvider: provider,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Invite Staff Member'), findsOneWidget);
    // Admin default role dropdown should not offer Admin role
    expect(find.text('Admin (Manage team & records)'), findsNothing);
    expect(find.text('Editor (Create/update allowed modules)'), findsOneWidget);

    await tester.tap(find.text('Generate Invitation Token'));
    await tester.pump();
    expect(find.text('Staff email is required'), findsOneWidget);

    provider.dispose();
  });
}

