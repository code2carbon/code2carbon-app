# CarbonTrack Changelog

All notable changes in `mobile_app/` are documented per phase.

---

## [Phase 0] — Existing Project Audit & Permanent Memory Initialization (2026-12-07)

### Added
- Created `docs/` permanent project memory files:
  - `docs/PROJECT_STATUS.md`
  - `docs/DEVELOPMENT_ROADMAP.md`
  - `docs/TASK_TRACKER.md`
  - `docs/ARCHITECTURE.md`
  - `docs/DECISIONS.md`
  - `docs/CHANGELOG.md`

### Audited (No Application Code Modified in Phase 0)
- Inspected Git status (`main` at `351a554`, preserving unstaged changes in `IMPLEMENTATION_PLAN.md`, `lib/core/constants/api_constants.dart`, and `lib/main.dart`).
- Inspected `pubspec.yaml`, all files in `lib/`, and `test/widget_test.dart`.
- Documented confirmed bugs and gaps: LPG double-factor multiplication, Energy/Generator misclassification, net emissions zero-clamping, paper double-counting risk, LPG preset mismatch, unused `CalculationSummary`, simulated auth/sync/audit, hardcoded dashboard/planner data, and in-memory-only persistence.

### Testing (Baseline Verified Prior to Phase 1)
- `flutter analyze`: Executed — 10 pre-existing issues (2 `unused_import` warnings, 8 `unnecessary_underscores` infos); 0 errors.
- `flutter test`: Executed — 15/15 tests passed (`test/widget_test.dart`).

### Git Commit
- Baseline commit on `main`: `351a554` (*"Initialize project architecture and build core application screens"*).
- Phase 0 `docs/` files created; unstaged external-decoupling edits preserved as requested.


## [Phase 1] — Database Foundation and RLS (2026-12-07)

### Added
- `supabase/migrations/202612070001_phase1_core_tables_and_triggers.sql`: Created Tables 1–6 (`profiles`, `institutions`, `institution_members`, `institution_invitations`, `institution_member_permissions`, `reporting_periods`), indexes, CHECK/UNIQUE constraints, `updated_at` triggers, `handle_new_user()`, `handle_new_institution()`, active-owner constraint trigger, and non-overlapping `reporting_periods` trigger.
- `supabase/migrations/202612070002_phase1_rls_and_helpers.sql`: Enabled RLS on Tables 1–6, created `SECURITY DEFINER` helpers (`is_active_member`, `has_role`, `shares_active_institution`, `can_access_module`, `can_manage_member_permissions`), `create_institution(...)` RPC, and granular RLS policies.

### Security
- Blocked direct client `INSERT`/`DELETE` on `institution_members` so users cannot self-assign `owner` or `admin`.
- Protected `institution_invitations` so `owner` cannot be invited, tokens are stored only as `token_hash`, and `admin` cannot invite or modify `admin` invitations.
- Enforced immediate access revocation when `institution_members.status = 'inactive'`.

### Testing
- `flutter analyze` & `flutter test`: Not re-run for SQL-only phase (no Dart files modified in Phase 1).
- Live Supabase SQL / RLS execution: **Not executed** (no Supabase CLI / live database connection in local environment; SQL verification queries provided for manual/DB verification).

### Git Commit
- Pending user verification and approval.

## [Phase 2] — Real Supabase Authentication (2026-12-07)

### Added
- `lib/core/errors/app_exception.dart` and `lib/core/services/supabase_service.dart` (safe client access & initialization).
- `lib/features/auth/models/auth_user.dart` (`AuthUser`, `AuthResult` using Supabase `auth.users.id`).
- `lib/features/auth/repositories/auth_repository.dart` (Supabase Auth sign-up, sign-in, sign-out, password reset, `onAuthStateChange`, `profiles` fetch/ensure).
- `lib/features/auth/providers/auth_provider.dart` (`ChangeNotifier` session restore & auth-state listener).
- `lib/features/auth/widgets/auth_form_content.dart`, `lib/features/auth/screens/login_screen.dart`, `lib/features/auth/screens/register_screen.dart`.
- `test/auth_test.dart` (6 unit & widget tests for validation, profile ID mapping, legacy `SharedPreferences` cleanup, error mapping, and removal of fake auth UI).

### Changed
- Updated `lib/core/constants/api_constants.dart` & `lib/main.dart` with the independent `mobile_app` Supabase Project URL and public publishable key (`sb_publishable_...`, overridable via `--dart-define`).
- Refactored `lib/features/auth/services/auth_service.dart` to stateless validation, Supabase auth orchestration, error mapping, and legacy key cleanup.
- Updated `lib/features/auth/widgets/auth_modal_sheet.dart` to remove fake Google Sign-in, Instant Demo Assessor Login, and fake `Remember me`, adding confirm-password validation, inline error/info banners, and real password reset flow.
- Wired `AuthProvider` into `lib/app/main_navigation_shell.dart`, `lib/shared/widgets/custom_app_bar.dart`, and `lib/features/splash/screens/splash_screen.dart`.

### Security
- Removed all simulated/password-ignoring logins and local `SharedPreferences` auth persistence.
- No `service_role` or secret keys stored in Flutter source.

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 2 files (10 pre-existing lint/warning items in unrelated files).
- `flutter test`: Executed — 21/21 passed (`test/auth_test.dart`: 6/6, `test/widget_test.dart`: 15/15).
- Live Supabase Auth manual flow (register, verify Auth user + `profiles` row, logout, login, app restart restore, invalid credentials, password reset): **Pending manual device verification**.

### Git Commit
- Pending user manual verification and approval.

### Phase 2 Password Recovery Update (2026-12-07)
- Updated `ApiConstants.supabaseAnonKey` to full publishable key `sb_publishable_N8Vz2cICuvNovpPAn-b2oA_uyr178H3`.
- Added `redirectTo: kIsWeb ? Uri.base.origin : null` in `AuthService.resetPassword()`, `AuthChangeEvent.passwordRecovery` handling in `AuthProvider`, `SetNewPasswordSheet` (`updateUser(UserAttributes(password: ...))`), optional recovery OTP verification (`verifyOTP` with `OtpType.recovery`), and Web `otp_expired` query/fragment error detection.
- Executed `flutter analyze` (0 errors, 10 pre-existing unrelated lints) and `flutter test` (`22/22` passed: `test/auth_test.dart` 7/7, `test/widget_test.dart` 15/15).
- Live verified by user: Registration, Supabase Auth UUID + `public.profiles` row creation, Logout, Invalid Credentials error banner, and Login + Session Restore across restart. Password Reset re-test pending.

## [Phase 3] — Institution Onboarding and Workspace (2026-12-07)

### Added
- `lib/features/institutions/models/institution_model.dart` (`Institution`, `InstitutionMembership`, `ReportingPeriod`, `CreateInstitutionInput`).
- `lib/features/institutions/repositories/institution_repository.dart` (active membership queries, `create_institution` RPC + initial `reporting_periods` creation, period queries).
- `lib/features/institutions/services/institution_service.dart` (form/number/date validation, fiscal-year defaults, RLS/overlap error mapping).
- `lib/features/institutions/providers/workspace_provider.dart` (active workspace management, institution/period switching, preference persistence, inactive-membership detection).
- `lib/features/institutions/screens/institution_onboarding_screen.dart` (**Create Institution** and **Join with Invite** onboarding UI).
- `lib/features/institutions/widgets/workspace_switcher_sheet.dart` and `lib/features/institutions/widgets/workspace_context_bar.dart`.
- `test/institution_test.dart` (5 unit & widget tests for models, validation, fiscal year helper, error mapping, onboarding UI, and context bar).

### Changed
- `lib/app/main_navigation_shell.dart`: Wired `WorkspaceProvider` to `AuthProvider`; shows loading indicator while checking memberships, shows `InstitutionOnboardingScreen` when a logged-in user has 0 active institutions, displays `WorkspaceContextBar` when active, surfaces membership deactivation alerts, and updates drawer header with active institution & role.
- `lib/shared/widgets/custom_app_bar.dart`: Displays active institution & role in the user profile sheet, adds **Switch Institution / Period** action, and resets `WorkspaceProvider` on sign-out.

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 3 files (10 pre-existing lints in unrelated files).
- `flutter test`: Executed — 27/27 passed (`test/institution_test.dart` 5/5, `test/auth_test.dart` 7/7, `test/widget_test.dart` 15/15).
- Live multi-user Supabase workspace test (User A creates institution & is owner; User B cannot see it; inactive membership revocation): **Pending manual device verification**.

### Git Commit
- Pending user verification and approval.

### Phase 3 Atomic RPC & RLS Grant Fix (2026-12-07)
- Added `supabase/migrations/202612070003_fix_institution_creation_and_rls_grants.sql` (`GRANT SELECT, INSERT, UPDATE, DELETE` on Tables 1–6 to `authenticated`, `SECURITY DEFINER` on `prevent_overlapping_reporting_periods()`, and atomic `create_institution_with_period(...)` RPC).
- Updated `InstitutionRepository.createInstitutionWithInitialPeriod` to call `create_institution_with_period` so institution + owner membership + initial reporting period commit in one transaction.
- Updated `InstitutionService.mapErrorMessage` to surface exact PostgREST error details and updated `test/institution_test.dart`.
- Executed `flutter analyze` (0 errors, 10 pre-existing lints) and `flutter test` (`27/27` passed).

## [Phase 4] — Staff Invitations and Permissions (2026-12-08)

### Added
- `supabase/migrations/202612080001_phase4_invitations_and_permissions.sql`: `pgcrypto` extension, `get_my_module_permissions`, `get_institution_members_details`, `create_staff_invitation`, `accept_institution_invitation`, and `get_my_pending_invitations` RPCs.
- `lib/features/members/` (`member_models.dart`, `member_repository.dart`, `member_service.dart`, `members_provider.dart`, `team_management_screen.dart`, `invite_staff_dialog.dart`, `member_permissions_sheet.dart`).
- `test/members_test.dart` (4 unit & widget tests for invite role rules, validation, module permission matrix defaults/overrides, and `InviteStaffDialog`).

### Changed
- `lib/features/institutions/providers/workspace_provider.dart`: Loads active user's effective module permissions (`get_my_module_permissions`), exposes `canView`/`canCreate`/`canUpdate`/`canDelete`/`canManageMembers`, and adds `acceptInvitationAndActivate()` + `loadPendingInvitationsForUser()`.
- `lib/features/institutions/screens/institution_onboarding_screen.dart`: Wired **Join with Invite** to real token redemption and pending-invite notices.
- `lib/features/institutions/widgets/workspace_switcher_sheet.dart` & `lib/app/main_navigation_shell.dart`: Added **Team & Permissions** navigation and **Join with Invite** access, plus report view gating.
- `lib/features/calculator/screens/calculator_screen.dart`: Enforced category-level view & read-only restrictions when logged into an active workspace.
- Updated `test/institution_test.dart` button assertion for **Accept & Join Institution**.

### Security
- Zero `service_role` key in Flutter; raw invitation tokens are never persisted in DB (`token_hash` only).
- Inviter role limits (`admin` cannot invite `admin`/`owner`), single-use token consumption, and authenticated email matching enforced server-side.
- Category-level permissions enforced in both Flutter UI (`WorkspaceProvider`) and PostgreSQL RLS (`can_access_module`).

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 4 files (10 pre-existing lints in unrelated files).
- `flutter test`: Executed — 31/31 passed (`test/auth_test.dart` 7/7, `test/institution_test.dart` 5/5, `test/members_test.dart` 4/4, `test/widget_test.dart` 15/15).
- Live multi-account test (Owner, Editor with limited modules, Viewer, member deactivation): **Pending SQL migration apply & manual device verification**.

### Git Commit
- Pending user verification and approval.

### Phase 4 Viewer Read-Only & Role Sync Fix (2026-12-08)
- Added `supabase/migrations/202612080002_phase4_viewer_cap_and_role_sync.sql` to cap `viewer` to read-only in `can_access_module()` and auto-clear stale `institution_member_permissions` rows when a member's role changes.
- Updated `WorkspaceProvider.canCreate`/`canUpdate`/`canDelete` to enforce read-only for `viewer`, and updated `CalculatorScreen` to wrap with `ListenableBuilder`, lock Tab 0 (`Profile`) for `viewer`, and use `ExcludeFocus` + `AbsorbPointer`.
- Executed `flutter analyze` (0 errors, 10 pre-existing lints) and `flutter test` (`31/31` passed).

## [Phase 5] — Common Activity Architecture & Vehicle CRUD (2026-12-08)

### Added
- `supabase/migrations/202612080003_phase5_activity_integrity_and_vehicles.sql`: Reusable `validate_activity_period_and_audit()` trigger and Table #7 (`vehicle_activities`) with constraints, indexes, grants, and module-level RLS.
- `lib/features/calculator/services/activity_validators.dart`: Shared numeric, operating-days, SQL date, and period-month range helpers.
- `lib/features/calculator/repositories/activity_repository_base.dart`: Reusable Supabase CRUD + PostgREST error mapper.
- `lib/features/calculator/models/vehicle_activity_model.dart`, `lib/features/calculator/repositories/vehicle_repository.dart`, `lib/features/calculator/providers/vehicle_provider.dart`.
- `test/vehicle_activity_test.dart` (5 unit & widget tests for model parsing, payload normalization, validators/errors, workspace guards, and `VehicleLedgerWidget`).

### Changed
- `lib/features/calculator/widgets/vehicle_ledger_widget.dart`: Connected directly to `VehicleProvider` & Supabase when in an active workspace (preserving guest preview mode when logged out), with Add/Edit modal sheet, Reporting Month selector, operating days, notes, loading/error/empty states, and delete confirmation.
- `lib/features/calculator/widgets/ledger_shared_widgets.dart`: Fixed `LedgerSummaryPill` horizontal `RenderFlex` overflow on narrow widths using `Flexible`.
- `lib/app/main_navigation_shell.dart`: Synced `VehicleProvider` with `WorkspaceProvider` changes/sign-out.

### Security
- `vehicle_activities` RLS enforces `can_access_module(institution_id, 'vehicles', ...)` on SELECT/INSERT/UPDATE/DELETE.
- `validate_activity_period_and_audit()` stamps `created_by`/`updated_by` from `auth.uid()` and prevents cross-institution period mismatches, closed-period edits, and `institution_id`/`reporting_period_id`/`created_by` tampering.

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 5 files (9 pre-existing lints in unrelated files).
- `flutter test`: Executed — 36/36 passed (`test/auth_test.dart` 7/7, `test/institution_test.dart` 5/5, `test/members_test.dart` 4/4, `test/vehicle_activity_test.dart` 5/5, `test/widget_test.dart` 15/15).
- Live Supabase vehicle CRUD & multi-user isolation test: **Pending SQL migration apply & manual device verification**.

### Git Commit
- Pending user verification and approval.

## [Phase 6 — Category 1/7: Energy] — Electricity & Energy CRUD (2026-12-08)

### Added
- `supabase/migrations/202612080004_phase6_energy_activities.sql`: Table #8 (`energy_activities`) with CHECK constraint excluding `diesel-generator`, indexes, `validate_activity_period_and_audit()` integrity trigger, grants, and module-level RLS policies (`'energy'`).
- `lib/features/calculator/models/energy_activity_model.dart`, `lib/features/calculator/repositories/energy_repository.dart`, `lib/features/calculator/providers/energy_provider.dart`.
- `test/energy_activity_test.dart` (4 unit & widget tests for model parsing, `diesel-generator` exclusion, payload normalization, workspace guards, and `EnergyLedgerWidget`).

### Changed
- `lib/features/calculator/widgets/energy_ledger_widget.dart`: Connected directly to `EnergyProvider` & Supabase when in an active workspace, removed `diesel-generator` from Energy sources, and added Add/Edit form modal + Delete confirmation + Refresh + loading/error/empty states.
- `lib/app/main_navigation_shell.dart`: Synced `EnergyProvider` with `WorkspaceProvider` changes/sign-out.

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 6 Energy files (8 pre-existing lints in unrelated files).
- `flutter test`: Executed — 40/40 passed (`test/auth_test.dart` 7/7, `test/institution_test.dart` 5/5, `test/members_test.dart` 4/4, `test/vehicle_activity_test.dart` 5/5, `test/energy_activity_test.dart` 4/4, `test/widget_test.dart` 15/15).
- Live Supabase Energy CRUD & multi-user isolation test: **Verified live by user**.

## [Phase 6 — Category 2/7: Generators] — Diesel & Backup Generator CRUD (2026-12-08)

### Added
- `supabase/migrations/202612080005_phase6_generator_activities.sql`: Table #9 (`generator_activities`) with fuel type CHECK (`diesel`, `petrol`, `natural-gas`), indexes, `validate_activity_period_and_audit()` integrity trigger, grants, and module-level RLS policies (`'generators'`).
- `lib/features/calculator/models/generator_activity_model.dart`, `lib/features/calculator/repositories/generator_repository.dart`, `lib/features/calculator/providers/generator_provider.dart`.
- `test/generator_activity_test.dart` (4 unit & widget tests for model parsing & emission factors, payload normalization & trimming, workspace guards, and `GeneratorLedgerWidget` UI).

### Changed
- `lib/features/calculator/widgets/generator_ledger_widget.dart`: Connected directly to `GeneratorProvider` & Supabase when in an active workspace (preserving guest preview mode), added Add/Edit form modal + Delete confirmation + Refresh + loading/error/empty states, and cleaned `unnecessary_underscores`.
- `lib/app/main_navigation_shell.dart`: Synced `GeneratorProvider` with `WorkspaceProvider` changes/sign-out.

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 6 Generator files (7 pre-existing lints in unrelated files).
- `flutter test`: Executed — 44/44 passed (`test/auth_test.dart` 7/7, `test/institution_test.dart` 5/5, `test/members_test.dart` 4/4, `test/vehicle_activity_test.dart` 5/5, `test/energy_activity_test.dart` 4/4, `test/generator_activity_test.dart` 4/4, `test/widget_test.dart` 15/15).
- Live Supabase Generator CRUD & multi-user isolation test: **Verified live by user**.

## [Phase 6 — Category 3/7: LPG] — LPG Dining & Kitchen CRUD (2026-12-08)

### Added
- `supabase/migrations/202612080006_phase6_lpg_activities.sql`: Table #10 (`lpg_activities`) with location preset CHECK (`boys-hostel-mess`, `girls-hostel-mess`, `canteen`, `faculty-dining`, `other`), custom location check, indexes, `validate_activity_period_and_audit()` integrity trigger, grants, and module-level RLS policies (`'lpg'`).
- `lib/features/calculator/models/lpg_activity_model.dart`, `lib/features/calculator/repositories/lpg_repository.dart`, `lib/features/calculator/providers/lpg_provider.dart`.
- `test/lpg_activity_test.dart` (4 unit & widget tests for JSON parsing & single-factor emission math, payload normalization & custom location handling, workspace guards, and `LpgLedgerWidget` UI).

### Changed
- `lib/features/calculator/widgets/lpg_ledger_widget.dart`: Connected directly to `LpgProvider` & Supabase when in an active workspace (preserving guest preview mode), fixed single-factor Scope 1 calculation (`totalLpgKg * 2.988`) & preset mismatch (`faculty-dining`), added Add/Edit form modal + Delete confirmation + Refresh + loading/error/empty states, and cleaned `unnecessary_underscores`.
- `lib/app/main_navigation_shell.dart`: Synced `LpgProvider` with `WorkspaceProvider` changes/sign-out.

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 6 LPG files (6 pre-existing lints in unrelated files).
- `flutter test`: Executed — 48/48 passed (`test/auth_test.dart` 7/7, `test/institution_test.dart` 5/5, `test/members_test.dart` 4/4, `test/vehicle_activity_test.dart` 5/5, `test/energy_activity_test.dart` 4/4, `test/generator_activity_test.dart` 4/4, `test/lpg_activity_test.dart` 4/4, `test/widget_test.dart` 15/15).
- Live Supabase LPG CRUD & multi-user isolation test: **Verified live by user**.

## [Phase 6 — Category 4/7: Paper] — Department Paper & Headcount CRUD (2026-12-08)

### Added
- `supabase/migrations/202612080007_phase6_paper_activities.sql`: Table #11 (`paper_activities`) with non-empty `department_name`, non-negative `ream_count`, positive `ream_weight_kg`, indexes, `validate_activity_period_and_audit()` integrity trigger, grants, and module-level RLS policies (`'paper'`).
- `lib/features/calculator/models/paper_activity_model.dart`, `lib/features/calculator/repositories/paper_repository.dart`, `lib/features/calculator/providers/paper_provider.dart`.
- `test/paper_activity_test.dart` (4 unit & widget tests for JSON parsing & student baseline math, payload normalization, workspace guards, and `PaperLedgerWidget` UI).

### Changed
- `lib/features/calculator/widgets/paper_ledger_widget.dart`: Connected directly to `PaperProvider` & Supabase when in an active workspace (preserving guest preview mode), synced Student Headcount Baseline with `WorkspaceProvider.activeInstitution?.studentCount` with double-counting prevention hint, added Add/Edit form modal + Delete confirmation + Refresh + loading/error/empty states, and cleaned `unnecessary_underscores`.
- `lib/app/main_navigation_shell.dart`: Synced `PaperProvider` with `WorkspaceProvider` changes/sign-out.

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 6 Paper files (5 pre-existing lints in unrelated files).
- `flutter test`: Executed — 52/52 passed (`test/auth_test.dart` 7/7, `test/institution_test.dart` 5/5, `test/members_test.dart` 4/4, `test/vehicle_activity_test.dart` 5/5, `test/energy_activity_test.dart` 4/4, `test/generator_activity_test.dart` 4/4, `test/lpg_activity_test.dart` 4/4, `test/paper_activity_test.dart` 4/4, `test/widget_test.dart` 15/15).
- Live Supabase Paper CRUD & multi-user isolation test: **Verified live by user**.

## [Phase 6 — Category 5/7: Solar PV] — Solar Generation & Clean Offsets CRUD (2026-12-08)

### Added
- `supabase/migrations/202612080008_phase6_solar_activities.sql`: Table #12 (`solar_activities`) with non-empty `array_name`, non-negative `capacity_kw` and `monthly_generation_kwh`, indexes, `validate_activity_period_and_audit()` integrity trigger, grants, and module-level RLS policies (`'solar'`).
- `lib/features/calculator/models/solar_activity_model.dart`, `lib/features/calculator/repositories/solar_repository.dart`, `lib/features/calculator/providers/solar_provider.dart`.
- `test/solar_activity_test.dart` (4 unit & widget tests for JSON parsing & offset factor, payload normalization, workspace guards, and `SolarOffsetWidget` UI).

### Changed
- `lib/features/calculator/widgets/solar_offset_widget.dart`: Connected directly to `SolarProvider` & Supabase when in an active workspace (preserving guest preview mode), added Add/Edit form modal + Delete confirmation + Refresh + loading/error/empty states, and cleaned `unnecessary_underscores`.
- `lib/app/main_navigation_shell.dart`: Synced `SolarProvider` with `WorkspaceProvider` changes/sign-out.

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 6 Solar files (4 pre-existing lints in unrelated files).
- `flutter test`: Executed — 56/56 passed (`test/auth_test.dart` 7/7, `test/institution_test.dart` 5/5, `test/members_test.dart` 4/4, `test/vehicle_activity_test.dart` 5/5, `test/energy_activity_test.dart` 4/4, `test/generator_activity_test.dart` 4/4, `test/lpg_activity_test.dart` 4/4, `test/paper_activity_test.dart` 4/4, `test/solar_activity_test.dart` 4/4, `test/widget_test.dart` 15/15).
- Live Supabase Solar CRUD & multi-user isolation test: **Verified live by user**.

## [Phase 6 — Category 6/7: Native Trees] — Botanical Tree Sinks CRUD (2026-12-08)

### Added
- `supabase/migrations/202612080009_phase6_tree_activities.sql`: Table #13 (`tree_activities`) supporting native/custom species keys, `tree_count >= 0`, positive `custom_absorption_rate_kg` check for `'other'`, indexes, `validate_activity_period_and_audit()` integrity trigger, grants, and module-level RLS policies (`'trees'`).
- `lib/features/calculator/models/tree_activity_model.dart`, `lib/features/calculator/repositories/tree_repository.dart`, `lib/features/calculator/providers/tree_provider.dart`.
- `test/tree_activity_test.dart` (4 unit & widget tests for JSON parsing & native/custom species absorption rates, payload formatting, workspace guards, and `TreeOffsetWidget` UI).

### Changed
- `lib/features/calculator/widgets/tree_offset_widget.dart`: Connected directly to `TreeProvider` & Supabase when in an active workspace (preserving guest preview mode), added Add/Edit form modal + Delete confirmation + Refresh + loading/error/empty states, and cleaned `unnecessary_underscores`.
- `lib/app/main_navigation_shell.dart`: Synced `TreeProvider` with `WorkspaceProvider` changes/sign-out.

### Testing
- `flutter analyze`: Executed — 0 errors, 0 issues in Phase 6 Tree files (3 pre-existing lints in unrelated files).
- `flutter test`: Executed — 60/60 passed (`test/auth_test.dart` 7/7, `test/institution_test.dart` 5/5, `test/members_test.dart` 4/4, `test/vehicle_activity_test.dart` 5/5, `test/energy_activity_test.dart` 4/4, `test/generator_activity_test.dart` 4/4, `test/lpg_activity_test.dart` 4/4, `test/paper_activity_test.dart` 4/4, `test/solar_activity_test.dart` 4/4, `test/tree_activity_test.dart` 4/4, `test/widget_test.dart` 15/15).
- Live Supabase Tree CRUD & multi-user isolation test: **Verified live by user**.

## [Phase 6 — Category 7/7: Waste Recycling] — Waste Recycling & Circular Offsets CRUD (2026-12-08)

### Added
- `supabase/migrations/202612080010_phase6_waste_activities.sql`: Table #14 (`waste_activities`) with material CHECK (`paper`, `plastic`, `organic`, `metal`, `glass`, `ewaste`, `battery`, `biomedical`, `hazardous`), `monthly_recycled_kg >= 0`, indexes, `validate_activity_period_and_audit()` integrity trigger, grants, and module-level RLS policies (`'waste'`).
- `lib/features/calculator/models/waste_activity_model.dart`, `lib/features/calculator/repositories/waste_repository.dart`, `lib/features/calculator/providers/waste_provider.dart`.
- `test/waste_activity_test.dart` (4 unit & widget tests for JSON parsing & material coefficients, payload normalization, workspace guards, and `WasteOffsetWidget` UI).

### Changed
- `lib/features/calculator/widgets/waste_offset_widget.dart`: Connected directly to `WasteProvider` & Supabase when in an active workspace (preserving guest preview mode), added Add/Edit form modal + Delete confirmation + Refresh + loading/error/empty states, and cleaned `unnecessary_underscores`.
- `lib/app/main_navigation_shell.dart`: Synced `WasteProvider` with `WorkspaceProvider` changes/sign-out.

### Testing
- `flutter analyze`: Executed — 0 errors, 2 pre-existing `unused_import` warnings in `home_screen.dart` and `splash_screen.dart` (0 lints/errors across all calculator widgets).
- `flutter test`: Executed — 64/64 passed (`test/auth_test.dart` 7/7, `test/institution_test.dart` 5/5, `test/members_test.dart` 4/4, `test/vehicle_activity_test.dart` 5/5, `test/energy_activity_test.dart` 4/4, `test/generator_activity_test.dart` 4/4, `test/lpg_activity_test.dart` 4/4, `test/paper_activity_test.dart` 4/4, `test/solar_activity_test.dart` 4/4, `test/tree_activity_test.dart` 4/4, `test/waste_activity_test.dart` 4/4, `test/widget_test.dart` 15/15).
- Live Supabase Waste CRUD & multi-user isolation test: **Verified live by user**.

## [Phase 7] — Emission Calculation Engine & Calculation Snapshots (2026-12-08)

### Added
- `supabase/migrations/202612080011_phase7_emission_factors_and_snapshots.sql`: Created Table #15 (`emission_factors` seeded with `v1.0.0` coefficients), Table #16 (`calculation_snapshots` with RLS and unfloored `net_emissions_kg`), and `SECURITY DEFINER` RPC `recompute_calculation_snapshot(p_institution_id, p_reporting_period_id, p_include_student_baseline)`.
- `lib/features/calculator/models/calculation_snapshot_model.dart` (`CalculationSnapshot`, `MonthlyEmissionPoint`).
- `lib/features/calculator/services/emission_calculation_service.dart` (pure deterministic `calc-v1.0.0` calculator matching PostgreSQL aggregation).
- `lib/features/calculator/repositories/calculation_snapshot_repository.dart` & `lib/features/calculator/providers/calculation_snapshot_provider.dart`.
- `test/emission_calculation_test.dart` (4 unit & widget tests verifying all 8 categories, LPG single-factor fix, student baseline toggle, unfloored negative net emissions, `fromJson` parsing, and summary widgets).

### Changed
- `lib/features/calculator/widgets/docked_summary_bar.dart`: Wired to `CalculationSnapshotProvider` for active workspaces (preserving guest preview) and negative net highlight.
- `lib/features/calculator/widgets/final_summary_tab.dart`: Wired to live `CalculationSnapshotProvider` totals, Scope/Category breakdowns, student baseline toggle, and real server-side **Recompute & Save Verified Snapshot** RPC (replacing simulated AI sync stub).
- `lib/app/main_navigation_shell.dart`: Synced `CalculationSnapshotProvider` with `WorkspaceProvider`.

### Testing
- `flutter analyze`: Executed — 0 errors, 2 pre-existing `unused_import` warnings in `home_screen.dart` and `splash_screen.dart` (0 issues in Phase 7 files).
- `flutter test`: Executed — 68/68 passed (`test/emission_calculation_test.dart` 4/4, plus all 64 prior tests).
- Live Supabase `emission_factors` & `recompute_calculation_snapshot` test: **Verified live by user**.

## [Phase 8] — Real Dashboard (2026-12-08)

### Added
- `lib/features/dashboard/repositories/dashboard_repository.dart`: Fetches institution-wide `calculation_snapshots` across reporting periods for period-over-period comparisons.
- `lib/features/dashboard/services/dashboard_mapper.dart`: Maps `CalculationSnapshot` + `Institution` + `ReportingPeriod` + optional prior period snapshot into `DashboardDataModel` (dynamic KPI values, real YoY/period % deltas, ranked non-zero category hotspots, monthly trend points, and dynamic ESG grading).
- `lib/features/dashboard/providers/dashboard_provider.dart`: Workspace-scoped dashboard provider combining `CalculationSnapshotProvider` live inventory totals and persisted period snapshots.
- `test/dashboard_test.dart` (3 unit & widget tests for snapshot-to-dashboard mapping, period comparison math, empty & net-negative periods, and zero/single-point chart safety).

### Changed
- `lib/features/dashboard/screens/dashboard_screen.dart`: Replaced hardcoded sample defaults with reactive `DashboardProvider` + `CalculationSnapshotProvider` + all 8 Supabase activity providers, adding pull-to-refresh, context labels, loading spinner, error/retry banner, empty-period CTA, and logged-out preview notice.
- `lib/features/dashboard/models/dashboard_data_model.dart`: Extended with institution, active period, audit status, comparison flags, and `isEmpty`.
- `lib/features/dashboard/widgets/dashboard_kpi_grid.dart`, `scope_donut_chart.dart`, `monthly_trend_chart.dart`, `emission_sources_breakdown.dart`, `intensity_benchmark_card.dart`: Fixed zero-data / single-point `fl_chart` assertions, removed hardcoded `FY 2025-26` / `Compliant` strings, handled negative net labels and empty states cleanly, and improved decimal precision.
- `lib/app/main_navigation_shell.dart`: Synced `DashboardProvider` with `WorkspaceProvider`.

### Testing
- `flutter analyze`: Executed — 0 errors, 2 pre-existing `unused_import` warnings in `home_screen.dart` and `splash_screen.dart` (0 issues in Phase 8 files).
- `flutter test`: Executed — 71/71 passed (`test/dashboard_test.dart` 3/3, plus all 68 prior tests).
- Live Supabase Dashboard verification across empty, partial/full, multi-staff, and period switching: **Verified live by user**.

## [Phase 9] — Attachments & Private Supabase Storage (2026-12-08)

### Added
- `supabase/migrations/202612080012_phase9_storage_and_attachments.sql`: Created 3 private Storage buckets (`institution-assets`, `activity-evidence`, `reports`), `try_storage_institution_id()` helper, `storage.objects` tenant/module RLS policies, `validate_attachment_period_and_audit()` trigger, and Table #17 (`institution_attachments`).
- `lib/features/attachments/` (`attachment_model.dart`, `attachment_repository.dart`, `attachment_provider.dart`, `record_attachments_sheet.dart`).
- `test/attachments_test.dart` (4 unit & widget tests for model parsing, file extension/size validation, sanitized `{institution_id}/...` storage paths, `StorageException` error mapping, and `RecordAttachmentsButton` UI).

### Changed
- `lib/features/calculator/widgets/institution_profile_card.dart`: Wired **College Logo**, **Campus Photo**, and **Layout Plan** tiles to `AttachmentProvider` (`institution-assets` private bucket) with signed-URL open & delete when signed in (preserving guest preview mode).
- `lib/features/calculator/widgets/energy_ledger_widget.dart` & `generator_ledger_widget.dart`: Added `RecordAttachmentsButton` onto persisted records for uploading/viewing/deleting utility bills and fuel receipts in `activity-evidence`.
- `lib/app/main_navigation_shell.dart`: Synced `AttachmentProvider` with `WorkspaceProvider`.

### Testing
- `flutter analyze`: Executed — 0 errors, 2 pre-existing `unused_import` warnings in `home_screen.dart` and `splash_screen.dart` (0 issues in Phase 9 files).
- `flutter test`: Executed — 75/75 passed (`test/attachments_test.dart` 4/4, plus all 71 prior tests).
- Live Supabase Storage bucket upload, signed-URL preview, delete & cross-institution RLS test: **Verified live by user**.

## [Phase 10] — Snapshot-Backed PDF Reports & Immutable Report Archive (2026-12-08)

### Added
- `supabase/migrations/202612080013_phase10_institution_reports.sql`: Table #18 (`institution_reports`), `validate_institution_report_rules()` trigger enforcing monotonic per-period version numbering, snapshot linkage, and immutable finalized report protection (`UPDATE`/`DELETE` blocked on `status = 'finalized'`), plus module-level RLS (`reports`).
- `lib/features/reports/models/institution_report_model.dart`, `repositories/report_repository.dart`, `providers/report_provider.dart`, and `screens/report_history_screen.dart`.
- `test/reports_test.dart` (4 unit & widget tests for `InstitutionReport` parsing/paths, `PdfReportGenerator.generateFromWorkspaceSnapshot` valid PDF output, finalized report immutability guards, and `ReportHistoryScreen`).

### Changed
- `lib/features/reports/services/pdf_report_generator.dart`: Added `generateFromWorkspaceSnapshot(...)` using real Supabase `Institution`, `ReportingPeriod`, `CalculationSnapshot`, and activity providers while preserving guest preview mode; upgraded into a multi-page institutional report embedding optional `AttachmentKind.logo` bytes, executive profile/boundary metadata, GHG Scope breakdown, monthly series table, itemized 8-category emission/offset ledgers, and methodological disclosures.
- `lib/features/attachments/repositories/attachment_repository.dart` & `attachment_provider.dart`: Added `downloadBytes(...)` and `downloadAttachmentBytes(...)` to fetch private `institution-assets` logos directly for PDF generation.
- `lib/features/reports/providers/report_provider.dart`, `screens/pdf_preview_screen.dart`, `screens/report_history_screen.dart`: Fixed `ReportProvider.load()` workspace fallback after hot reload/navigation, added `forceRefresh: true` on `ReportHistoryScreen` init, surfaced visible `_archiveError` banners + `View History` snackbar action in `PdfPreviewScreen`, and used `LaunchMode.platformDefault` on Web for signed-URL downloads.
- `lib/features/calculator/widgets/final_summary_tab.dart` & `lib/app/main_navigation_shell.dart`: Added **Report Archive & History** navigation and `ReportProvider` workspace sync.

### Testing
- `flutter analyze`: Executed — 0 errors, 2 pre-existing `unused_import` warnings in `home_screen.dart` and `splash_screen.dart` (0 issues in Phase 10 files).
- `flutter test`: Executed — 79/79 passed (`test/reports_test.dart` 4/4 including logo-embedded multi-page PDF & all 8 itemized ledger tables, plus all 75 prior tests).
- Live Supabase PDF archive, version immutability, Report History reload, and signed-URL download test: **Verified live by user** (plus `PdfPreviewScreen` bottom bar overlap fix).

## [Phase 11] — Remove Simulated & Local-Only Implementations (2026-12-09)

### Added
- `lib/features/calculator/services/workspace_csv_exporter.dart`: Builds properly CSV-escaped institutional ledgers from real Supabase workspace records, active period metadata, and `CalculationSnapshot`.
- `test/phase11_real_truth_test.dart`: Unit & widget tests verifying `WorkspaceCsvExporter`, zero/negative baselines in `NetZeroPlannerScreen` & `TrajectoryChartWidget`, dynamic `InitiativeModel.fromSnapshot(...)` scaling, `InstitutionProfileCard` guest fallback, live `EsgAuditSimulatorSheet`, and immediate `EcoBotChatDrawer` workspace summary responses.

### Changed
- `lib/features/institutions/repositories/institution_repository.dart`, `workspace_provider.dart`, & `lib/features/calculator/widgets/institution_profile_card.dart`: Replaced dummy `_engine.profile` text fields in `Calculator -> Profile` with a real synced Supabase Institution summary card featuring **Change / Switch** (`WorkspaceSwitcherSheet`) and owner/admin inline **Edit -> Save Changes to Cloud** (which updates `public.institutions` and recomputes `calculation_snapshots`).
- `lib/features/calculator/screens/calculator_screen.dart`: Wired `_exportCsv()` to `WorkspaceCsvExporter` when signed into an active workspace (retaining `CalculatorEngine` only in guest preview).
- `lib/features/planner/screens/net_zero_planner_screen.dart`, `models/initiative_model.dart`, `widgets/trajectory_chart_widget.dart`, & `widgets/forecast_kpi_row.dart`: Removed hardcoded `82.5` baseline defaults; bound Planner baseline and `InitiativeModel.fromSnapshot(...)` reduction amounts dynamically to real `CalculationSnapshot` category totals with explicit empty and net-carbon-negative chart states.
- `lib/features/dashboard/widgets/esg_audit_simulator_sheet.dart`: Replaced simulated `Future.delayed` steps and `82.50` fallback with real Supabase readiness checks (organizational boundary, activity ledgers, Storage attachments/logo, snapshot & report sync) and live `recomputeAndSaveSnapshot` verification.
- `lib/features/chatbot/widgets/ecobot_chat_drawer.dart`: Removed fake `Future.delayed` typing indicator and grounded Q&A responses in real active workspace snapshot, attachment, and archived report counts.
- `lib/features/home/screens/home_screen.dart` & `lib/features/splash/screens/splash_screen.dart`: Removed the last 2 pre-existing `unused_import` warnings.

### Testing
- `flutter analyze`: Executed — **0 issues found** (0 errors, 0 warnings, 0 infos).
- `flutter test`: Executed — **83/83 passed** (`test/phase11_real_truth_test.dart` 4/4, plus all 79 prior tests).
- Live Planner, Profile edit/switch, ESG readiness & CSV verification: **Approved to advance to Phase 12**.

## [Phase 12] — Final Testing & Production Readiness (2026-12-09)

### Added
- `docs/VERIFICATION_AND_DEPLOYMENT.md`: Complete automated test report (17 suites / 83 cases), 16-migration Supabase schema & Storage inventory, security/RLS audit checklist, and production `--dart-define` & Auth Redirect URL deployment steps.

### Changed
- `lib/core/constants/emission_factors.dart` & `test/widget_test.dart`: Removed the last external-folder comments referencing `carbontrack/`.
- `docs/DEVELOPMENT_ROADMAP.md`, `docs/PROJECT_STATUS.md`, `docs/TASK_TRACKER.md`, `docs/CHANGELOG.md`: Marked Phases 11 & 12 `VERIFIED` and synchronized all completion statuses.

### Testing
- `flutter analyze`: Executed — **0 issues found** (`26.5s`).
- `flutter test`: Executed — **83/83 passed** (`29s` across all 17 test files).
- `flutter build web`: Executed — **`√ Built build\web`** (`129.1s`, exit code `0`, Wasm dry-run succeeded).
