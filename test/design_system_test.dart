import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:code2carbon/app/theme/app_theme.dart';
import 'package:code2carbon/features/attachments/models/attachment_model.dart';
import 'package:code2carbon/features/attachments/widgets/record_attachments_sheet.dart';
import 'package:code2carbon/features/auth/widgets/auth_modal_sheet.dart';
import 'package:code2carbon/features/calculator/screens/calculator_screen.dart';
import 'package:code2carbon/features/calculator/widgets/energy_ledger_widget.dart';
import 'package:code2carbon/features/calculator/widgets/final_summary_tab.dart';
import 'package:code2carbon/features/calculator/widgets/generator_ledger_widget.dart';
import 'package:code2carbon/features/calculator/widgets/ledger_shared_widgets.dart';
import 'package:code2carbon/features/calculator/widgets/lpg_ledger_widget.dart';
import 'package:code2carbon/features/calculator/widgets/paper_ledger_widget.dart';
import 'package:code2carbon/features/calculator/widgets/solar_offset_widget.dart';
import 'package:code2carbon/features/calculator/widgets/tree_offset_widget.dart';
import 'package:code2carbon/features/calculator/widgets/vehicle_ledger_widget.dart';
import 'package:code2carbon/features/calculator/widgets/waste_offset_widget.dart';
import 'package:code2carbon/features/chatbot/widgets/ecobot_chat_drawer.dart';
import 'package:code2carbon/features/dashboard/screens/dashboard_screen.dart';
import 'package:code2carbon/features/home/screens/home_screen.dart';
import 'package:code2carbon/features/institutions/screens/institution_onboarding_screen.dart';
import 'package:code2carbon/features/institutions/widgets/workspace_switcher_sheet.dart';
import 'package:code2carbon/features/members/models/member_models.dart';
import 'package:code2carbon/features/members/providers/members_provider.dart';
import 'package:code2carbon/features/members/screens/team_management_screen.dart';
import 'package:code2carbon/features/members/services/member_service.dart';
import 'package:code2carbon/features/members/widgets/invite_staff_dialog.dart';
import 'package:code2carbon/features/members/widgets/member_permissions_sheet.dart';
import 'package:code2carbon/features/planner/screens/net_zero_planner_screen.dart';
import 'package:code2carbon/features/planner/widgets/initiative_card.dart';
import 'package:code2carbon/features/reports/screens/pdf_preview_screen.dart';
import 'package:code2carbon/features/reports/screens/report_history_screen.dart';
import 'package:code2carbon/features/splash/screens/splash_screen.dart';
import 'package:code2carbon/shared/widgets/custom_app_bar.dart';
import 'package:code2carbon/shared/widgets/design_system.dart';

void main() {
  testWidgets('Design System components render consistently with AppTheme',
      (WidgetTester tester) async {
    bool pressed = false;
    bool switched = false;
    final searchCtrl = TextEditingController();
    String selectedOption = 'a';

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                const AppScreenHeader(
                  eyebrow: 'Audit',
                  title: 'Design System Check',
                  subtitle: 'Unified typography & spacing',
                ),
                AppButton.primary(
                  label: 'Primary Action',
                  icon: Icons.check_rounded,
                  onPressed: () => pressed = true,
                ),
                AppButton.destructive(
                  label: 'Delete',
                  onPressed: () {},
                ),
                const AppButton.primary(
                  label: 'Saving...',
                  onPressed: null,
                  isLoading: true,
                ),
                AppSearchField(controller: searchCtrl),
                AppDropdownField<String>(
                  label: 'Category',
                  value: selectedOption,
                  items: const [
                    DropdownMenuItem(value: 'a', child: Text('Option A')),
                    DropdownMenuItem(value: 'b', child: Text('Option B')),
                  ],
                  onChanged: (v) => selectedOption = v ?? 'a',
                ),
                AppSwitchTile(
                  title: 'Include Baseline',
                  value: switched,
                  onChanged: (v) => switched = v,
                ),
                const AppSummaryCard(
                  label: 'Net Emissions',
                  value: '14.20',
                  unit: 'tCO2e',
                ),
                const AppBadge(
                  label: 'Verified',
                  tone: AppBadgeTone.success,
                ),
                const AppStateView.empty(
                  title: 'No Entries',
                  message: 'Add records to begin.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Design System Check'), findsOneWidget);
    expect(find.text('Primary Action'), findsOneWidget);
    expect(find.text('Net Emissions'), findsOneWidget);
    expect(find.text('No Entries'), findsOneWidget);

    await tester.tap(find.text('Primary Action'));
    await tester.pump();
    expect(pressed, isTrue);

    final floatingStyle = AppTheme.lightTheme.inputDecorationTheme.floatingLabelStyle;
    expect(floatingStyle, isNotNull);
    final resolvedFloating = floatingStyle is WidgetStateTextStyle
        ? floatingStyle.resolve({WidgetState.focused})
        : floatingStyle!;
    expect(resolvedFloating.fontSize, greaterThanOrEqualTo(17.0));
  });

  testWidgets('SplashScreen runs post-frame startup sequence without throwing',
      (WidgetTester tester) async {
    bool completed = false;
    bool initialized = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: SplashScreen(
          autoNavigate: true,
          startupTask: () async {
            initialized = true;
          },
          onComplete: () => completed = true,
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('splash_logo')), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 950));
    await tester.pump();
    expect(initialized, isTrue);
    expect(completed, isTrue);
  });

  testWidgets('Screen 2 - CustomAppBar & WorkspaceSwitcherSheet render cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          appBar: CustomAppBar(
            onOpenEcoBot: () {},
            onOpenLogin: () {},
          ),
          body: const WorkspaceSwitcherSheet(),
        ),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('EcoBot Assistant'), findsOneWidget);
    expect(find.byTooltip('Sign In'), findsOneWidget);
    expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
    expect(find.byIcon(Icons.person_outline_rounded), findsOneWidget);
    expect(find.text('Profile'), findsNothing);
    expect(find.text('Institution Workspace'), findsOneWidget);
    expect(find.text('Checking reporting periods...'), findsOneWidget);
    expect(find.textContaining('No reporting period found yet'), findsNothing);
    expect(find.text('Join with Invite'), findsOneWidget);
    expect(find.text('New Institution'), findsOneWidget);
  });

  testWidgets('Screen 3 - AuthModalSheet switches modes cleanly on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: AuthModalSheet(),
        ),
      ),
    );
    await tester.pump();

    final sheetMaterial = tester.widget<Material>(
      find.descendant(
        of: find.byType(AppBottomSheet),
        matching: find.byType(Material),
      ).first,
    );
    expect(sheetMaterial.color, equals(Colors.white));

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Sign In'), findsOneWidget);
    expect(find.text('Forgot password?'), findsOneWidget);

    await tester.tap(find.text('Forgot password?'));
    await tester.pump();
    expect(find.text('Reset Password'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Send Reset Link'), findsOneWidget);

    await tester.tap(find.text('Have a recovery code? Enter code'));
    await tester.pump();
    expect(find.text('Recovery Code (from email)'), findsOneWidget);
    expect(
      find.widgetWithText(ElevatedButton, 'Verify Code & Update Password'),
      findsOneWidget,
    );

    final backToSignIn = find.text('Back to Sign In');
    await tester.ensureVisible(backToSignIn);
    await tester.tap(backToSignIn);
    await tester.pump();
    expect(find.text('Welcome Back'), findsOneWidget);

    final createAccBtn = find.textContaining('Create account', findRichText: true);
    await tester.ensureVisible(createAccBtn);
    await tester.tap(createAccBtn);
    await tester.pump();
    expect(find.text('Create Assessor Account'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Create Account'), findsOneWidget);
  });

  testWidgets(
      'Screen 4 - InstitutionOnboardingScreen renders cleanly on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const InstitutionOnboardingScreen(allowClose: true),
      ),
    );
    await tester.pump();

    expect(find.text('New Institution Workspace'), findsOneWidget);
    expect(find.text('Institution Workspace Setup'), findsOneWidget);
    expect(find.text('Create Institution'), findsOneWidget);
    expect(find.text('Join with Invite'), findsOneWidget);

    await tester.tap(find.text('Join with Invite'));
    await tester.pump();
    expect(find.text('Join Existing Institution'), findsOneWidget);
    expect(find.text('Accept & Join Institution'), findsOneWidget);
  });

  testWidgets('Screen 5 - HomeScreen renders cleanly & switches methodology steps',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    bool explored = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeScreen(onNavigateToCalculator: () => explored = true),
        ),
      ),
    );
    await tester.pump();

    final exploreFinder = find.text('Explore Platform');
    expect(exploreFinder, findsOneWidget);
    expect(find.text('Built for institutional scale'), findsOneWidget);
    expect(find.text('Full Lifecycle Accounting'), findsOneWidget);

    await tester.ensureVisible(exploreFinder);
    await tester.tap(exploreFinder);
    await tester.pump();
    expect(explored, isTrue);

    final stepTwo = find.text('Emission Calculation');
    await tester.ensureVisible(stepTwo);
    await tester.tap(stepTwo);
    await tester.pump();
    expect(find.text('Emission Calculation Factors'), findsOneWidget);
    expect(find.text('code2carbon@gmail.com'), findsOneWidget);
    expect(
      find.text('Pimpri Chinchwad College Of Engineering, Nigdi'),
      findsOneWidget,
    );
  });

  testWidgets(
      'Screen 6 - DashboardScreen & ESG Readiness Sheet render on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DashboardScreen(onNavigateToCalculator: () {}),
      ),
    );
    await tester.pump();

    expect(find.text('Carbon Intelligence Hub'), findsOneWidget);
    expect(find.text('Emissions by Scope'), findsOneWidget);

    final simFinder = find.text('ESG Simulator');
    await tester.ensureVisible(simFinder);
    await tester.tap(simFinder);
    await tester.pump();

    expect(find.text('ESG Audit Readiness & Verification'), findsOneWidget);
    expect(find.text('Audit Readiness Checklist'), findsOneWidget);
  });

  testWidgets(
      'Screen 7 - CalculatorScreen, DockedSummaryBar & InstitutionProfileCard render cleanly on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: CalculatorScreen(onOpenPdfReport: () {}),
      ),
    );
    await tester.pump();

    expect(find.text('INSTITUTIONAL PROFILE'), findsOneWidget);
    expect(find.text('Campus & Spatial Baseline'), findsOneWidget);
    expect(find.text('College Logo'), findsOneWidget);
    expect(find.text('Campus Photo'), findsOneWidget);
    expect(find.text('Layout Plan'), findsOneWidget);
    expect(find.text('View Summary'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Summary'), findsOneWidget);
  });

  testWidgets(
      'Screen 8a - VehicleLedgerWidget separates records inside LedgerRecordCard on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: VehicleLedgerWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Vehicle Fleet & Commute'), findsOneWidget);
    expect(find.text('Add Entry'), findsOneWidget);

    final initialCards = tester.widgetList(find.byType(LedgerRecordCard)).length;
    await tester.tap(find.text('Add Entry'));
    await tester.pump();

    expect(
      tester.widgetList(find.byType(LedgerRecordCard)).length,
      greaterThan(initialCards),
    );
    expect(find.byType(LedgerRecordHeaderRow), findsWidgets);
    expect(tester.takeException(), isNull);

    // Verify single-line vertical alignment between badges & Edit/Delete icons.
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: LedgerRecordCard(
              child: LedgerRecordHeaderRow(
                badges: const [
                  AppBadge(label: '#1 · Scope 1', tone: AppBadgeTone.warning),
                  AppBadge(label: 'Apr 2026', tone: AppBadgeTone.primary),
                ],
                onEdit: () {},
                onDelete: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final scopeBadgeCenter = tester.getCenter(find.text('#1 · Scope 1')).dy;
    final monthBadgeCenter = tester.getCenter(find.text('Apr 2026')).dy;
    final editIconCenter =
        tester.getCenter(find.byIcon(Icons.edit_outlined)).dy;
    final deleteIconCenter =
        tester.getCenter(find.byIcon(Icons.delete_outline_rounded)).dy;
    expect((scopeBadgeCenter - monthBadgeCenter).abs(), lessThan(1.0));
    expect((scopeBadgeCenter - editIconCenter).abs(), lessThan(1.0));
    expect((scopeBadgeCenter - deleteIconCenter).abs(), lessThan(1.0));
  });

  testWidgets(
      'Screen 8b - EnergyLedgerWidget separates meters inside LedgerRecordCard on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: EnergyLedgerWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Electricity & Energy'), findsOneWidget);
    expect(find.text('Add Meter'), findsOneWidget);

    final initialCards = tester.widgetList(find.byType(LedgerRecordCard)).length;
    await tester.tap(find.text('Add Meter'));
    await tester.pump();

    expect(
      tester.widgetList(find.byType(LedgerRecordCard)).length,
      greaterThan(initialCards),
    );
    expect(find.byType(LedgerRecordHeaderRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 8c - GeneratorLedgerWidget separates generators inside LedgerRecordCard on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: GeneratorLedgerWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Diesel Generators'), findsOneWidget);
    expect(find.text('Add GenSet'), findsOneWidget);

    final initialCards = tester.widgetList(find.byType(LedgerRecordCard)).length;
    await tester.tap(find.text('Add GenSet'));
    await tester.pump();

    expect(
      tester.widgetList(find.byType(LedgerRecordCard)).length,
      greaterThan(initialCards),
    );
    expect(find.byType(LedgerRecordHeaderRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 8d - LpgLedgerWidget separates facilities inside LedgerRecordCard on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: LpgLedgerWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('LPG Dining & Mess'), findsOneWidget);
    expect(find.text('Add LPG'), findsOneWidget);

    final initialCards = tester.widgetList(find.byType(LedgerRecordCard)).length;
    await tester.tap(find.text('Add LPG'));
    await tester.pump();

    expect(
      tester.widgetList(find.byType(LedgerRecordCard)).length,
      greaterThan(initialCards),
    );
    expect(find.byType(LedgerRecordHeaderRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 8e - PaperLedgerWidget separates departments inside LedgerRecordCard on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: PaperLedgerWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Paper & Headcount Ledger'), findsOneWidget);
    expect(find.text('Add Dept'), findsOneWidget);
    expect(find.text('Student Headcount Sync'), findsOneWidget);

    final initialCards = tester.widgetList(find.byType(LedgerRecordCard)).length;
    await tester.tap(find.text('Add Dept'));
    await tester.pump();

    expect(
      tester.widgetList(find.byType(LedgerRecordCard)).length,
      greaterThan(initialCards),
    );
    expect(find.byType(LedgerRecordHeaderRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 8f - SolarOffsetWidget separates arrays inside LedgerRecordCard on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: SolarOffsetWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Solar PV Clean Offsets'), findsOneWidget);
    expect(find.text('Add Array'), findsOneWidget);

    final initialCards = tester.widgetList(find.byType(LedgerRecordCard)).length;
    await tester.tap(find.text('Add Array'));
    await tester.pump();

    expect(
      tester.widgetList(find.byType(LedgerRecordCard)).length,
      greaterThan(initialCards),
    );
    expect(find.byType(LedgerRecordHeaderRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 8g - TreeOffsetWidget separates groves inside LedgerRecordCard on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: TreeOffsetWidget(),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Native Tree Carbon Sinks'), findsOneWidget);
    expect(find.text('Add Grove'), findsOneWidget);

    final initialCards = tester.widgetList(find.byType(LedgerRecordCard)).length;
    await tester.tap(find.text('Add Grove'));
    await tester.pump();

    expect(
      tester.widgetList(find.byType(LedgerRecordCard)).length,
      greaterThan(initialCards),
    );
    expect(find.byType(LedgerRecordHeaderRow), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 8h - WasteOffsetWidget & RecordAttachmentsSheet render cleanly on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WasteOffsetWidget(),
                SizedBox(height: 16),
                RecordAttachmentsButton(
                  title: 'Main Meter (Apr 2026)',
                  module: AppModule.energy,
                  attachmentKind: AttachmentKind.energyBill,
                  relatedTable: 'energy_activities',
                  relatedRecordId: 'rec-test',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Waste Recycling & Offsets'), findsOneWidget);
    expect(find.text('Add Stream'), findsOneWidget);
    expect(find.text('Attach Proof / Bill'), findsOneWidget);

    final initialCards = tester.widgetList(find.byType(LedgerRecordCard)).length;
    await tester.tap(find.text('Add Stream'));
    await tester.pump();

    expect(
      tester.widgetList(find.byType(LedgerRecordCard)).length,
      greaterThan(initialCards),
    );
    expect(find.byType(LedgerRecordHeaderRow), findsWidgets);

    await tester.ensureVisible(find.text('Attach Proof / Bill'));
    await tester.tap(find.text('Attach Proof / Bill'));
    await tester.pumpAndSettle();

    expect(find.text('Evidence & Bills'), findsOneWidget);
    expect(find.text('Main Meter (Apr 2026)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 9 - FinalSummaryTab renders cleanly on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    bool openedPdf = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: FinalSummaryTab(onOpenPdfReport: () => openedPdf = true),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('NET CARBON FOOTPRINT'), findsOneWidget);
    expect(find.text('Benchmarking Indicators'), findsOneWidget);
    expect(find.text('Inventory Scope Breakdown'), findsOneWidget);
    expect(find.text('Verified Calculation Snapshot'), findsOneWidget);

    final pdfBtn = find.text('Preview & Print Official PDF Report');
    await tester.ensureVisible(pdfBtn);
    await tester.tap(pdfBtn);
    await tester.pump();
    expect(openedPdf, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 10 - NetZeroPlannerScreen, TrajectoryChart & InitiativeCard render cleanly on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const NetZeroPlannerScreen(currentBaselineTons: 120.0),
      ),
    );
    await tester.pump();

    expect(find.text('Net-Zero Transition Hub'), findsOneWidget);
    expect(find.text('Planned Reduction'), findsOneWidget);
    expect(find.text('10-Year Decarbonization Trajectory'), findsOneWidget);
    expect(find.text('Select Mitigation Initiatives'), findsOneWidget);
    expect(find.byType(InitiativeCard), findsWidgets);

    final clearBtn = find.text('Clear');
    await tester.ensureVisible(clearBtn);
    await tester.tap(clearBtn);
    await tester.pump();

    final allBtn = find.text('All');
    await tester.ensureVisible(allBtn);
    await tester.tap(allBtn);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 11 - PdfPreviewScreen & ReportHistoryScreen render cleanly on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ReportHistoryScreen(),
      ),
    );
    await tester.pump();

    expect(find.text('Audit Report Archive'), findsOneWidget);
    expect(find.text('Workspace Required'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const PdfPreviewScreen(),
      ),
    );
    await tester.pump();

    expect(find.text('Accredited Carbon Report'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 12 - EcoBotChatDrawer renders cleanly, answers prompts & clears on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(body: EcoBotChatDrawer()),
      ),
    );
    await tester.pump();

    expect(find.text('EcoBot Assistant'), findsOneWidget);
    expect(find.text('📊 My Campus Summary'), findsOneWidget);

    await tester.tap(find.text('📊 My Campus Summary'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Guest Preview mode'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'How does solar help?');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Solar PV Clean Offsets'), findsOneWidget);

    await tester.tap(find.byTooltip('Clear Chat'));
    await tester.pumpAndSettle();
    expect(find.text('Chat cleared. How can I assist you?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Screen 13 - TeamManagementScreen, InviteStaffDialog & MemberPermissionsSheet render cleanly on compact viewports',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const TeamManagementScreen(),
      ),
    );
    await tester.pump();

    expect(find.text('Team & Permissions'), findsOneWidget);
    expect(find.text('Workspace Required'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final membersProvider = _FakeMembersProvider();
    addTearDown(membersProvider.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: InviteStaffDialog(
            institutionId: 'inst-1',
            actorRole: 'owner',
            membersProvider: membersProvider,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Invite Staff Member'), findsOneWidget);
    expect(find.text('Generate Invitation Token'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final member = InstitutionMemberDetail(
      membershipId: 'mem-1',
      institutionId: 'inst-1',
      userId: 'user-2',
      role: 'editor',
      status: 'active',
      fullName: 'Prof. Anita Rao',
      email: 'anita@campus.edu',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MemberPermissionsSheet(
            member: member,
            membersProvider: membersProvider,
            actorIsOwner: false,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Module Permissions'), findsOneWidget);
    expect(find.text('Vehicles'), findsOneWidget);
    expect(find.text('Save Module Permissions'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeMembersProvider extends MembersProvider {
  @override
  Future<List<ModulePermission>> loadMemberMatrix({
    required String membershipId,
    required String role,
  }) async {
    return MemberService.buildEffectiveMatrix(
      role: role,
      overrides: const [],
    );
  }
}

