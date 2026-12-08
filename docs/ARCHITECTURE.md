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
    attachments/
      models/attachment_model.dart        # Bucket constants, validation, sanitized tenant paths
      providers/attachment_provider.dart  # Workspace-scoped attachment state & signed URLs
      repositories/attachment_repository.dart # Private Storage upload/signed-URL/delete + metadata table
      widgets/record_attachments_sheet.dart # Reusable bill/evidence upload & preview modal
    calculator/
      models/
        institution_profile.dart
        ledger_models.dart               # Legacy in-memory models (guest preview mode)
        calculation_snapshot_model.dart  # Phase 7 DB-backed CalculationSnapshot & MonthlyEmissionPoint
        energy_activity_model.dart       # Phase 6 DB-backed EnergyActivity & EnergyActivityInput
        generator_activity_model.dart    # Phase 6 DB-backed GeneratorActivity & GeneratorActivityInput
        lpg_activity_model.dart          # Phase 6 DB-backed LpgActivity & LpgActivityInput
        paper_activity_model.dart        # Phase 6 DB-backed PaperActivity & PaperActivityInput
        solar_activity_model.dart        # Phase 6 DB-backed SolarActivity & SolarActivityInput
        tree_activity_model.dart         # Phase 6 DB-backed TreeActivity & TreeActivityInput
        vehicle_activity_model.dart      # Phase 5 DB-backed VehicleActivity & VehicleActivityInput
        waste_activity_model.dart        # Phase 6 DB-backed WasteActivity & WasteActivityInput
      providers/
        calculation_snapshot_provider.dart # Live multi-category aggregator + DB snapshot sync
        energy_provider.dart             # Workspace-scoped EnergyProvider (Supabase CRUD)
        generator_provider.dart          # Workspace-scoped GeneratorProvider (Supabase CRUD)
        lpg_provider.dart                # Workspace-scoped LpgProvider (Supabase CRUD)
        paper_provider.dart              # Workspace-scoped PaperProvider (Supabase CRUD)
        solar_provider.dart              # Workspace-scoped SolarProvider (Supabase CRUD)
        tree_provider.dart               # Workspace-scoped TreeProvider (Supabase CRUD)
        vehicle_provider.dart            # Workspace-scoped VehicleProvider (Supabase CRUD)
        waste_provider.dart              # Workspace-scoped WasteProvider (Supabase CRUD)
      repositories/
        activity_repository_base.dart    # Reusable period-scoped Supabase CRUD & error mapper
        calculation_snapshot_repository.dart # `calculation_snapshots` & `recompute_calculation_snapshot` RPC
        energy_repository.dart            # `energy_activities` queries
        generator_repository.dart         # `generator_activities` queries
        lpg_repository.dart               # `lpg_activities` queries
        paper_repository.dart             # `paper_activities` queries
        solar_repository.dart             # `solar_activities` queries
        tree_repository.dart              # `tree_activities` queries
        vehicle_repository.dart           # `vehicle_activities` queries
        waste_repository.dart             # `waste_activities` queries
      screens/calculator_screen.dart
      services/
        activity_validators.dart         # Shared numeric/date/month validation helpers
        calculator_engine.dart           # Global ChangeNotifier singleton (guest preview mode)
        emission_calculation_service.dart # Phase 7 pure deterministic GHG calculator (calc-v1.0.0)
      widgets/                       # All 8 category ledgers + DockedSummaryBar + FinalSummaryTab wired to Supabase when signed in
    chatbot/
      widgets/ecobot_chat_drawer.dart # Live workspace Q&A assistant + carbon knowledge base (no fake delay)
    dashboard/
      models/dashboard_data_model.dart
      providers/dashboard_provider.dart # Combines live activity totals & period snapshots
      repositories/dashboard_repository.dart # `calculation_snapshots` period queries
      screens/dashboard_screen.dart     # Live institution analytics + loading/empty/error states
      services/dashboard_mapper.dart    # Snapshot -> DashboardDataModel + YoY comparison & ESG grade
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
    members/
      models/member_models.dart    # AppModule, ModulePermission, InstitutionMemberDetail, StaffInvitation, PendingInviteNotice
      repositories/member_repository.dart # RPCs & queries for invitations, member directory, and permission overrides
      services/member_service.dart        # Role invite rules, default permissions matrix, validation, error mapping
      providers/members_provider.dart     # Team & invitation management state
      screens/team_management_screen.dart # Members directory, invites tab, role/status management
      widgets/
        invite_staff_dialog.dart
        member_permissions_sheet.dart
    planner/
      models/initiative_model.dart
      screens/net_zero_planner_screen.dart # Live `CalculationSnapshot` baseline planner (guest fallback to `CalculatorEngine`)
      widgets/                       # Forecast KPIs, initiative cards, trajectory chart (zero-baseline aware)
    reports/
      models/institution_report_model.dart   # Versioned report archive model (`institution_reports`)
      providers/report_provider.dart         # Snapshot-backed PDF generation, archiving, finalize, delete
      repositories/report_repository.dart    # Private `reports` bucket + `institution_reports` queries
      screens/
        pdf_preview_screen.dart              # Snapshot-backed PDF preview + Save Draft / Finalize actions
        report_history_screen.dart           # Archived PDF versions, signed-URL download & immutability controls
      services/pdf_report_generator.dart     # Accredited A4 PDF generation from CalculationSnapshot (and guest preview)
    splash/
      screens/splash_screen.dart
```

**Target layers not yet implemented:**
- `core/utils/`
- `repositories/` and `providers/` in planner feature

---

## 2. Supabase Initialization & Backend Status
- **Initialization (`lib/main.dart` & `lib/core/services/supabase_service.dart`):** Calls `Supabase.initialize(...)` safely when `ApiConstants.isSupabaseConfigured` is true, exposing `SupabaseService.isInitialized` and `clientOrNull` so widget tests do not crash when uninitialized.
- **Configuration (`lib/core/constants/api_constants.dart`):** Defaults to the independent `mobile_app` Supabase Project URL and public publishable key (overridable via `--dart-define`). Zero secret/service-role keys exist in Flutter source.
- **SQL Migrations (`mobile_app/supabase/migrations/`):**
  - `202612070001_phase1_core_tables_and_triggers.sql`: Defines Tables 1–6 (`profiles`, `institutions`, `institution_members`, `institution_invitations`, `institution_member_permissions`, `reporting_periods`), foreign keys, constraints, indexes, `updated_at` triggers, `on_auth_user_created` (`handle_new_user`), `trg_institutions_auto_owner` (`handle_new_institution`), active-owner constraint trigger, and non-overlapping period trigger.
  - `202612070002_phase1_rls_and_helpers.sql`: Enables RLS on Tables 1–6, defines `SECURITY DEFINER` helper functions (`is_active_member`, `has_role`, `shares_active_institution`, `can_access_module`, `can_manage_member_permissions`), provides `create_institution(...)` RPC, and enforces granular RLS policies.
  - `202612070003_fix_institution_creation_and_rls_grants.sql`: Grants explicit `authenticated` table privileges, makes `prevent_overlapping_reporting_periods()` `SECURITY DEFINER`, and adds atomic `create_institution_with_period(...)` RPC.
  - `202612080001_phase4_invitations_and_permissions.sql`: Enables `pgcrypto`, adds `get_my_module_permissions`, `get_institution_members_details`, `create_staff_invitation`, `accept_institution_invitation`, and `get_my_pending_invitations` `SECURITY DEFINER` RPCs.
  - `202612080002_phase4_viewer_cap_and_role_sync.sql`: Caps `viewer` strictly to read-only in `can_access_module()` and clears stale custom overrides on role changes (`trg_reset_permissions_on_role_change`).
  - `202612080003_phase5_activity_integrity_and_vehicles.sql`: Adds reusable `validate_activity_period_and_audit()` trigger function and Table #7 (`vehicle_activities`) with indexes, integrity triggers, grants, and module-level RLS policies.
  - `202612080004_phase6_energy_activities.sql`: Adds Table #8 (`energy_activities`) excluding `diesel-generator`, with indexes, integrity triggers, grants, and module-level RLS policies.
  - `202612080005_phase6_generator_activities.sql`: Adds Table #9 (`generator_activities`), with indexes, integrity triggers, grants, and module-level RLS policies (`generators`).
  - `202612080006_phase6_lpg_activities.sql`: Adds Table #10 (`lpg_activities`) with 5 consistent kitchen location presets (`faculty-dining` included), indexes, integrity triggers, grants, and module-level RLS policies (`lpg`).
  - `202612080007_phase6_paper_activities.sql`: Adds Table #11 (`paper_activities`) for departmental paper logs (`department_name`, `ream_count`, `ream_weight_kg`), indexes, integrity triggers, grants, and module-level RLS policies (`paper`).
  - `202612080008_phase6_solar_activities.sql`: Adds Table #12 (`solar_activities`) for clean PV offsets (`array_name`, `capacity_kw`, `monthly_generation_kwh`), indexes, integrity triggers, grants, and module-level RLS policies (`solar`).
  - `202612080009_phase6_tree_activities.sql`: Adds Table #13 (`tree_activities`) for native/custom tree carbon sinks (`species_key`, `custom_species_name`, `tree_count`, `custom_absorption_rate_kg`), indexes, integrity triggers, grants, and module-level RLS policies (`trees`).
  - `202612080010_phase6_waste_activities.sql`: Adds Table #14 (`waste_activities`) for recycled waste offsets (`material_key`, `monthly_recycled_kg`), indexes, integrity triggers, grants, and module-level RLS policies (`waste`).
  - `202612080011_phase7_emission_factors_and_snapshots.sql`: Adds Table #15 (`emission_factors` seeded with `v1.0.0` coefficients), Table #16 (`calculation_snapshots`), and `SECURITY DEFINER` `recompute_calculation_snapshot(...)` RPC (`calc-v1.0.0`).
  - `202612080012_phase9_storage_and_attachments.sql`: Creates 3 private Storage buckets (`institution-assets`, `activity-evidence`, `reports`), `try_storage_institution_id()` helper, Storage object RLS policies, and Table #17 (`institution_attachments`).
  - `202612080013_phase10_institution_reports.sql`: Adds Table #18 (`institution_reports`) with `validate_institution_report_rules()` trigger enforcing monotonic version numbering, snapshot traceability, immutable finalized reports, and module-level RLS policies (`reports`).
- **Schema Complete:** All 18 relational tables and 3 private Storage buckets are implemented.

---

## 3. State Management & Data Flow (Current)
1. **Navigation:** `CarbonTrackApp` → `SplashScreen` → `MainNavigationShell` (`IndexedStack` with Home, Planner, Dashboard, Calculator, plus Drawer actions for EcoBot, ESG Audit Simulator, and PDF Preview).
2. **Authentication Flow (Real Supabase Auth):** `AuthModalSheet` / `LoginScreen` / `RegisterScreen` → `AuthFormContent` → `AuthProvider` (`ChangeNotifier` + `onAuthStateChange` stream listener) → `AuthService` (validation & error mapping) → `AuthRepository` (Supabase Auth & `public.profiles` sync by `auth.users.id`). Session persistence and restoration happen via Supabase Auth; legacy fake `SharedPreferences` keys are removed on init.
3. **Institution & Workspace Flow (Phase 3):** When `AuthProvider.isLoggedIn` becomes true, `MainNavigationShell` invokes `WorkspaceProvider.syncWithAuth()` which fetches active `institution_members` joined with `institutions`. Users with zero active memberships see `InstitutionOnboardingScreen` (Create Institution via `create_institution_with_period` RPC, or Join with Invite). Active workspaces display `WorkspaceContextBar` and `WorkspaceSwitcherSheet`, store only selected preference IDs (`active_institution_id_<userId>`, `active_period_id_<instId>`), and detect deactivated memberships on refresh.
4. **Staff Invitations & Permissions Flow (Phase 4):** `TeamManagementScreen` & `MembersProvider` allow owners/authorized admins to generate single-use, expiring staff invitations via `create_staff_invitation` RPC (raw token shown once; SHA-256 `token_hash` persisted in `institution_invitations`), revoke pending invites, configure per-module overrides in `institution_member_permissions`, and deactivate members without deleting historical records. Invitees redeem tokens via `accept_institution_invitation` RPC. `WorkspaceProvider` loads effective permissions via `get_my_module_permissions` and enforces category-level view/edit restrictions in `CalculatorScreen` and report actions alongside PostgreSQL RLS.
5. **Vehicle Activity Flow (Phase 5):** When logged into an active workspace, `VehicleLedgerWidget` binds `VehicleProvider` to `(WorkspaceProvider.activeInstitutionId, activePeriodId)`. Form submissions validate via `ActivityValidators`, check permissions in `VehicleProvider`, and write directly to `public.vehicle_activities` through `VehicleRepository` / `ActivityRepositoryBase`, where `validate_activity_period_and_audit()` verifies period ownership/status/month bounds and stamps `created_by`/`updated_by` from `auth.uid()`.
3. **Calculator & Calculation Flow (In-Memory):**
   - `CalculatorEngine()` singleton initializes hardcoded sample data in `_loadDefaults()`.
   - Ledger widgets directly mutate fields on row model instances (`VehicleRow`, `EnergyRow`, etc.) and call `_engine.refresh()`.
   - `CalculatorEngine` exposes getters (`totalScope1Tons`, `totalScope2Tons`, `totalScope3Tons`, `grossTons`, `totalCleanOffsetsTons`, `netTons`, `perCapitaTons`, `perSqmKg`) and `generateCsvReport()`.
4. **Dashboard & Planner Flow (Hardcoded):**
   - `DashboardScreen` initializes `_data = DashboardDataModel.defaultData` (824.0 t gross, 712.5 t net) and does not read `CalculatorEngine` or a database.
   - `NetZeroPlannerScreen` defaults `currentBaselineTons` to `82.5`.
5. **Report Flow (Phase 10):** `PdfReportGenerator.generateFromWorkspaceSnapshot(...)` builds accredited A4 PDFs from real Supabase records & Phase 7 `CalculationSnapshot`. `ReportProvider` archives drafts or finalized versions to the private `reports` Storage bucket + `public.institution_reports` (monotonic versions; finalized rows immutable). `ReportHistoryScreen` lists archived versions with signed-URL download and draft finalize/delete controls. Guest preview retains `generateAccreditedReport(engine)`.
6. **Storage Structure (Phase 9):** Private buckets `institution-assets`, `activity-evidence`, and `reports` enforce `{institution_id}/...` tenant path RLS. `AttachmentProvider` uploads binary files via `FilePicker` / `ImagePicker`, records metadata in `public.institution_attachments`, opens files using short-lived Signed URLs, and deletes both DB rows and Storage objects cleanly.

