# CarbonTrack Architecture (Actual Implemented State)

> **Important:** This document describes the **actual code currently implemented** inside `mobile_app/` as verified in Phase 0. Unimplemented target layers are explicitly noted as not yet implemented.

---

## 1. Folder Structure (`mobile_app/lib/`)

```text
lib/
  main.dart
  app/
    app.dart
    main_navigation_shell.dart
    theme/
      app_colors.dart
      app_theme.dart
      app_typography.dart
  core/
    constants/
      api_constants.dart
      emission_factors.dart
    errors/
      app_exception.dart
    services/
      supabase_service.dart
  shared/
    models/
      calculation_summary.dart       # Defined & unit-tested; NOT used by CalculatorEngine
    widgets/
      custom_app_bar.dart
  features/
    auth/
      models/auth_user.dart          # AuthUser & AuthResult
      repositories/auth_repository.dart # Direct Supabase Auth & `profiles` queries
      services/auth_service.dart     # Validation, error mapping, legacy pref cleanup
      providers/auth_provider.dart   # ChangeNotifier state & onAuthStateChange listener
      screens/
        login_screen.dart
        register_screen.dart
      widgets/
        auth_form_content.dart
        auth_modal_sheet.dart
        set_new_password_sheet.dart
    calculator/
      models/
        institution_profile.dart
        ledger_models.dart           # VehicleRow, EnergyRow, GeneratorRow, LpgRow, PaperDeptRow, SolarOffsetRow, TreeOffsetRow, WasteOffsetRow
      screens/calculator_screen.dart
      services/calculator_engine.dart # Global ChangeNotifier singleton with hardcoded defaults
      widgets/                       # 11 ledger & summary widgets
    chatbot/
      widgets/ecobot_chat_drawer.dart # Local 6-item Q&A keyword matcher (no persistence)
    dashboard/
      models/dashboard_data_model.dart
      screens/dashboard_screen.dart  # Renders DashboardDataModel.defaultData
      widgets/                       # KPI grid, donut chart, monthly trend, sources, intensity, ESG audit simulator
    home/
      screens/home_screen.dart
      widgets/                       # 9 static landing widgets
    institutions/
      models/institution_model.dart  # Institution, InstitutionMembership, ReportingPeriod, CreateInstitutionInput
      repositories/institution_repository.dart # Active memberships, create_institution RPC, reporting_periods queries
      services/institution_service.dart        # Validation, fiscal year defaults, error mapping
      providers/workspace_provider.dart        # Active workspace state, switcher, inactive membership detection
      screens/institution_onboarding_screen.dart # Create Institution or Join with Invite onboarding
      widgets/
        workspace_context_bar.dart
        workspace_switcher_sheet.dart
    planner/
      models/initiative_model.dart
      screens/net_zero_planner_screen.dart # Uses hardcoded 82.5 tCO2e baseline
      widgets/                       # Forecast KPIs, initiative cards, trajectory chart
    reports/
      screens/pdf_preview_screen.dart
      services/pdf_report_generator.dart # Local A4 PDF generation from CalculatorEngine
    splash/
      screens/splash_screen.dart
```

**Target layers not yet implemented:**
- `core/utils/`
- `features/members/`
- `repositories/` and `providers/` in calculator, dashboard, planner, and reports features

---

## 2. Supabase Initialization & Backend Status
- **Initialization (`lib/main.dart` & `lib/core/services/supabase_service.dart`):** Calls `Supabase.initialize(...)` safely when `ApiConstants.isSupabaseConfigured` is true, exposing `SupabaseService.isInitialized` and `clientOrNull` so widget tests do not crash when uninitialized.
- **Configuration (`lib/core/constants/api_constants.dart`):** Defaults to the independent `mobile_app` Supabase Project URL and public publishable key (overridable via `--dart-define`). Zero secret/service-role keys exist in Flutter source.
- **SQL Migrations (`mobile_app/supabase/migrations/`):**
  - `202612070001_phase1_core_tables_and_triggers.sql`: Defines Tables 1–6 (`profiles`, `institutions`, `institution_members`, `institution_invitations`, `institution_member_permissions`, `reporting_periods`), foreign keys, constraints, indexes, `updated_at` triggers, `on_auth_user_created` (`handle_new_user`), `trg_institutions_auto_owner` (`handle_new_institution`), active-owner constraint trigger, and non-overlapping period trigger.
  - `202612070002_phase1_rls_and_helpers.sql`: Enables RLS on Tables 1–6, defines `SECURITY DEFINER` helper functions (`is_active_member`, `has_role`, `shares_active_institution`, `can_access_module`, `can_manage_member_permissions`), provides `create_institution(...)` RPC, and enforces granular RLS policies.
  - `202612070003_fix_institution_creation_and_rls_grants.sql`: Grants explicit `authenticated` table privileges, makes `prevent_overlapping_reporting_periods()` `SECURITY DEFINER`, and adds atomic `create_institution_with_period(...)` RPC.
- **Not Yet Implemented:** Activity tables (7–14), calculation/report tables (15–18), Storage buckets/policies, and institution/activity repositories.

---

## 3. State Management & Data Flow (Current)
1. **Navigation:** `CarbonTrackApp` → `SplashScreen` → `MainNavigationShell` (`IndexedStack` with Home, Planner, Dashboard, Calculator, plus Drawer actions for EcoBot, ESG Audit Simulator, and PDF Preview).
2. **Authentication Flow (Real Supabase Auth):** `AuthModalSheet` / `LoginScreen` / `RegisterScreen` → `AuthFormContent` → `AuthProvider` (`ChangeNotifier` + `onAuthStateChange` stream listener) → `AuthService` (validation & error mapping) → `AuthRepository` (Supabase Auth & `public.profiles` sync by `auth.users.id`). Session persistence and restoration happen via Supabase Auth; legacy fake `SharedPreferences` keys are removed on init.
3. **Institution & Workspace Flow (Phase 3):** When `AuthProvider.isLoggedIn` becomes true, `MainNavigationShell` invokes `WorkspaceProvider.syncWithAuth()` which fetches active `institution_members` joined with `institutions`. Users with zero active memberships see `InstitutionOnboardingScreen` (Create Institution via `create_institution` RPC + initial `reporting_periods` row, or Join with Invite). Active workspaces display `WorkspaceContextBar` and `WorkspaceSwitcherSheet`, store only selected preference IDs (`active_institution_id_<userId>`, `active_period_id_<instId>`), and detect deactivated memberships on refresh.
3. **Calculator & Calculation Flow (In-Memory):**
   - `CalculatorEngine()` singleton initializes hardcoded sample data in `_loadDefaults()`.
   - Ledger widgets directly mutate fields on row model instances (`VehicleRow`, `EnergyRow`, etc.) and call `_engine.refresh()`.
   - `CalculatorEngine` exposes getters (`totalScope1Tons`, `totalScope2Tons`, `totalScope3Tons`, `grossTons`, `totalCleanOffsetsTons`, `netTons`, `perCapitaTons`, `perSqmKg`) and `generateCsvReport()`.
4. **Dashboard & Planner Flow (Hardcoded):**
   - `DashboardScreen` initializes `_data = DashboardDataModel.defaultData` (824.0 t gross, 712.5 t net) and does not read `CalculatorEngine` or a database.
   - `NetZeroPlannerScreen` defaults `currentBaselineTons` to `82.5`.
5. **Report Flow (Local Only):**
   - `PdfPreviewScreen` passes the `CalculatorEngine()` singleton to `PdfReportGenerator.generateAccreditedReport(engine)` and previews/shares via `printing`.
   - `FinalSummaryTab._syncToCloudAndGenerateAiInsights()` simulates sync with a `1200ms` delay and displays a hardcoded string.
6. **Storage Structure:** Not yet implemented. Picked files (`image_picker` / `file_picker`) store raw local file paths in memory only.

