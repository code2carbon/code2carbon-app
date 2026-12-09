# CarbonTrack Development Roadmap

This roadmap tracks all phases of converting `mobile_app/` into a production-ready, multi-user, multi-institution Flutter + Supabase application.  
**Allowed Statuses:** `NOT STARTED`, `IN PROGRESS`, `IMPLEMENTED`, `TESTING`, `VERIFIED`, `BLOCKED`, `NEEDS IMPROVEMENT`.

---

## Phase 0: Existing Project Audit
- **Status:** `VERIFIED`
- **Description:** Inspect Git status, `pubspec.yaml`, `lib/` architecture, auth, `CalculatorEngine`, all 8 activity categories, dashboard, planner, PDF/CSV exports, Supabase init, bugs, and security risks strictly within `mobile_app/`. Establish `docs/`.
- **Completion Criteria:** Complete audit presented and `docs/*.md` initialized while preserving existing files and unstaged changes.
- **Testing Requirements:** Baseline `flutter analyze` and `flutter test` executed and actual results recorded.

## Phase 1: Database Foundation and RLS
- **Status:** `VERIFIED` *(Applied and verified on dedicated `mobile_app` Supabase project)*
- **Dependencies:** Phase 0 approved
- **Description:** Create independent `mobile_app/supabase/migrations/` for tables 1–6 (`profiles`, `institutions`, `institution_members`, `institution_invitations`, `institution_member_permissions`, `reporting_periods`), triggers (`updated_at`, auto-profile on auth user creation, auto-owner on institution creation, non-overlapping periods), and `SECURITY DEFINER` RLS helper functions + policies.
- **Completion Criteria:** SQL migrations written, relationships and RLS explained, dashboard config documented, SQL verification queries & manual checklist delivered.
- **Testing Requirements:** SQL verification queries, RLS isolation tests across users.

## Phase 2: Real Supabase Authentication
- **Status:** `TESTING` *(22/22 unit & widget tests passed; Register, `profiles` sync, Logout, Invalid Credentials, Login & Session Restore verified live; Password Reset recovery UI & `redirectTo` fix awaiting re-test)*
- **Dependencies:** Phase 1
- **Description:** Implement real Supabase email + password registration, login, logout, session restore, password reset, auth-state listener, profile creation, validation, and error/loading states. Remove fake login, demo-assessor, simulated Google sign-in, and password/fake auth `SharedPreferences` only after real auth works.
- **Completion Criteria:** Auth repository, service, provider, and UI wired to Supabase Auth with preserved UI design.
- **Testing Requirements:** Unit/widget/integration tests + manual Auth & `profiles` row verification.

## Phase 3: Institution Onboarding and Workspace
- **Status:** `VERIFIED` *(Verified live: multi-institution switching, restart persistence, and User B isolation)*
- **Dependencies:** Phase 2
- **Description:** Post-login membership check; onboarding flow (**Create institution** or **Join with invitation**); initial reporting period creation; active workspace state and institution switcher; inactive membership handling.
- **Completion Criteria:** Multi-institution workspace isolation in Flutter and RLS.
- **Testing Requirements:** Multi-user membership isolation tests, persistence across restart.

## Phase 4: Staff Invitations and Permissions
- **Status:** `VERIFIED` *(Verified live across Owner, Editor, Viewer, and Deactivated accounts)*
- **Dependencies:** Phase 3
- **Description:** Secure server-side invitation token generation (`token_hash`, expiry, single-use, verified email match), member list, deactivation (preserving historical records), and category-level permission checks (`institution_member_permissions`) in both Flutter UI and RLS.
- **Completion Criteria:** Owner/admin/editor/viewer workflows enforced in DB and UI without service-role key in Flutter.
- **Testing Requirements:** Multi-account tests (owner, scoped editor, viewer, inactive member).

## Phase 5: Common Activity Architecture and Vehicle CRUD
- **Status:** `VERIFIED` *(Verified live: Vehicle CRUD, period creation fix, multi-member sharing, and RLS)*
- **Dependencies:** Phase 4
- **Description:** Reusable activity repository/provider/validation pattern; `vehicle_activities` migration, RLS, model, repository, and form integration with `auth.uid()` attribution and institution/period scoping.
- **Completion Criteria:** Vehicle form reads/writes directly to Supabase.
- **Testing Requirements:** CRUD persistence, refresh, multi-member visibility, unauthorized rejection.

## Phase 6: Remaining Activity Categories
- **Status:** `VERIFIED` *(All 7 categories `energy_activities` through `waste_activities` verified live)*
- **Dependencies:** Phase 5
- **Description:** Implement migrations, RLS, indexes, models, repositories, and form wiring one category at a time for: Energy (`energy_activities`), Generator (`generator_activities`), LPG (`lpg_activities`), Paper (`paper_activities`), Solar (`solar_activities`), Trees (`tree_activities`), and Waste (`waste_activities`).
- **Completion Criteria:** All 7 categories verified individually for CRUD, RLS, and multi-user visibility.
- **Testing Requirements:** Per-category CRUD + RLS + unit/widget tests before advancing to next category.

## Phase 7: Emission Calculation Engine
- **Status:** `VERIFIED` *(Seeded `emission_factors` #15, `calculation_snapshots` #16, and `recompute_calculation_snapshot` RPC verified live)*
- **Dependencies:** Phase 6
- **Description:** Produce calculation specification per category; seed and use centralized `emission_factors` table; resolve confirmed bugs (LPG double-factor, energy/generator separation, paper overlap, vehicle formula/days, negative net emissions preservation); persist `calculation_snapshots` via secure server-side/PostgreSQL function.
- **Completion Criteria:** Methodological decisions approved and recorded in `docs/DECISIONS.md`; deterministic calculation tests pass.
- **Testing Requirements:** Known-input/expected-output calculation tests across all categories and scopes.

## Phase 8: Real Dashboard
- **Status:** `VERIFIED` *(Real Dashboard live analytics, zero-data handling, and comparisons verified)*
- **Dependencies:** Phase 7
- **Description:** Replace hardcoded `DashboardDataModel.defaultData` with queries over saved institution + reporting period records and snapshots. Support Scope 1/2/3, gross, offsets, net, category breakdown, monthly trends, period comparisons, per-capita and spatial intensity metrics, plus loading/empty/error states.
- **Completion Criteria:** Zero hardcoded sample values on `DashboardScreen`.
- **Testing Requirements:** Empty institution, partial/full categories, multi-staff, period/institution switching.

## Phase 9: Attachments and Supabase Storage
- **Status:** `VERIFIED` *(Private Storage buckets, signed URLs, and `institution_attachments` verified live)*
- **Dependencies:** Phase 6
- **Description:** Private Storage buckets (`institution-assets`, `activity-evidence`, `reports`) with `{institution_id}/{reporting_period_id}/...` paths, RLS/Storage policies, signed URLs, metadata in `institution_attachments`, progress/validation/error handling.
- **Completion Criteria:** No local device paths stored as cloud references; cross-institution access blocked.
- **Testing Requirements:** Upload/view/delete across authorized and unauthorized accounts.

## Phase 10: PDF Reports and Report History
- **Status:** `VERIFIED` *(Verified live: Draft/Finalized archiving, Report History, signed-URL PDF open, institution logo & multi-page tables)*
- **Dependencies:** Phase 7, Phase 9
- **Description:** Generate accredited PDFs from saved Supabase records and verified `calculation_snapshots`; upload to private `reports` bucket; persist `institution_reports` rows without silently overwriting finalized reports; add report history view/download.
- **Completion Criteria:** Traceable snapshots and immutable finalized report records.
- **Testing Requirements:** Generate, verify numbers against DB snapshot, upload, history download, access control.

## Phase 11: Remove Simulated and Local-Only Implementations
- **Status:** `VERIFIED` *(Verified live; 0 `flutter analyze` issues; 83/83 automated tests passing)*
- **Dependencies:** Phase 10
- **Description:** Project-wide audit and removal of remaining fake auth, simulated cloud sync, in-memory `CalculatorEngine` defaults, hardcoded baselines (`82.5`), fake audit delays, and conflicting models. Preserve legitimate local preferences.
- **Completion Criteria:** Supabase confirmed as single source of truth across all screens.
- **Testing Requirements:** Full regression suite + persistence after restart.

## Phase 12: Final Testing and Production Readiness
- **Status:** `VERIFIED` *(0 `flutter analyze` issues, 83/83 tests passing across 17 suites, clean `flutter build web` release build, security & deployment checklist documented in `docs/VERIFICATION_AND_DEPLOYMENT.md`)*
- **Dependencies:** Phase 11
- **Description:** End-to-end verification across Auth, Institutions, Permissions, Activities, Calculations, Dashboard, Reports, Security/RLS, `flutter analyze` (0 issues), `flutter test`, and performance.
- **Completion Criteria:** All executed tests pass with security and deployment checklist documented.
- **Testing Requirements:** Comprehensive automated + manual multi-user test execution report.

