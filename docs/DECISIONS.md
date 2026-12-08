# CarbonTrack Architectural & Methodological Decisions

Each significant decision is recorded here with context, alternatives, and consequences. Approved decisions must not be reversed silently.

---

## DEC-001: Independent `mobile_app/` Backend & Codebase Boundary
- **Date:** 2026-12-07
- **Decision:** Keep all Flutter code, Supabase configuration, SQL migrations, Edge Functions, and documentation strictly independent and self-contained within `mobile_app/`. Never reference or copy from folders outside `mobile_app/`.
- **Reason:** External folders outside `mobile_app/` are not implemented correctly and contain invalid/wrong Supabase setup.
- **Alternatives Considered:** Reusing external Supabase URLs, keys, or schema references.
- **Consequences:** `mobile_app/` configures Supabase via `--dart-define` / independent `mobile_app/supabase/migrations/` and owns its full schema cleanly.

## DEC-002: 18-Table Relational PostgreSQL Schema with RLS
- **Date:** 2026-12-07
- **Decision:** Adopt the approved 18-table Supabase PostgreSQL architecture (6 user/institution/period tables, 8 separate category activity tables, 4 calculation/reporting/attachment tables) with RLS enforced on every user-facing table via `SECURITY DEFINER` helper functions.
- **Reason:** Multi-institution, multi-staff carbon accounting requires strict tenant isolation, role/module permissions, auditability, and separation of raw activity measurements from calculated emissions.
- **Alternatives Considered:** Storing all activities in a single generic JSON table or relying on client-side filtering.
- **Consequences:** Cleaner SQL constraints, indexed queries, database-enforced tenant and module security, and reproducible `calculation_snapshots`.

## DEC-003: Individual User Accounts (No Shared Institution Logins)
- **Date:** 2026-12-07
- **Decision:** Authenticate every person via individual Supabase Auth accounts (`auth.uid()`), connected to one or more institutions through `institution_members` and `institution_member_permissions`.
- **Reason:** Enables per-user creator attribution (`created_by`, `updated_by`), role-based and category-level access control, and safe member deactivation without losing historical records.
- **Alternatives Considered:** Shared institution email/password login.
- **Consequences:** Requires an onboarding/invitation workflow (Phases 3–4) and `profiles` auto-provisioning (Phase 1).

## DEC-004: Monthly Activity Records Inside Annual Reporting Periods
- **Date:** 2026-12-07
- **Decision:** Store monthly activity observations scoped to an `institution_id` and `reporting_period_id` (enforcing same-institution and date-range integrity), aggregating to annual reporting and monthly trend analytics.
- **Reason:** Supports monthly operational tracking, period locking (`draft`/`active`/`closed`), and year-over-year comparisons without mixing periods.
- **Alternatives Considered:** Storing only annual totals in memory.
- **Consequences:** Activity queries filter by `(institution_id, reporting_period_id)` and support real monthly trend charts on the dashboard.

## DEC-005: Centralized Versioned Emission Factors & Unfloored Mathematical Net
- **Date:** 2026-12-07
- **Decision:** Centralize all emission factors in `emission_factors` with source/unit/region/version traceability, keep raw measurements separate from calculated emissions, and preserve mathematical `net_emissions = gross_emissions - total_offsets` (allowing negative values when offsets exceed gross, distinct from any floored reporting view).
- **Reason:** Prevents hardcoded factor drift across widgets, eliminates silent hiding of excess offsets, and enables reproducible audits via `calculation_snapshots`.
- **Alternatives Considered:** Scattering constants in Dart models/widgets and clamping `netTons` to `0.0`.
- **Consequences:** Phase 7 will resolve existing calculation bugs (LPG double-factor, Energy/Generator mixing, Paper overlap, net clamping) after explicit methodological sign-off.


## DEC-006: Non-Overlapping Reporting Periods via Locked Trigger & Atomic Institution RPC
- **Date:** 2026-12-07
- **Decision:** Enforce non-overlapping `reporting_periods` using a `BEFORE INSERT OR UPDATE` trigger that locks the parent `institutions` row (`FOR UPDATE`) and checks inclusive `daterange(start_date, end_date, '[]') &&`, and provide a `SECURITY DEFINER` `create_institution(...)` RPC alongside the `AFTER INSERT` owner trigger.
- **Reason:** Avoids `btree_gist` extension schema/search_path differences across PostgreSQL/Supabase setups and avoids the PostgreSQL `INSERT ... RETURNING` vs. `AFTER INSERT` trigger RLS conflict without weakening `institutions` `SELECT` RLS (`is_active_member(id)` only).
- **Alternatives Considered:** `EXCLUDE USING gist` constraint; adding `created_by = auth.uid()` to `institutions` `SELECT` policy (rejected because deactivated creators would retain permanent read access).
- **Consequences:** Institution creation from Flutter (Phase 3) will call `rpc('create_institution', ...)` while direct SQL inserts also remain protected.

## DEC-007: Layered Auth Architecture (`models` / `repositories` / `services` / `providers`) & Safe `SupabaseService`
- **Date:** 2026-12-07
- **Decision:** Separate Supabase Auth & `profiles` queries into `AuthRepository`, validation & error mapping into `AuthService`, and reactive `ChangeNotifier` state + `onAuthStateChange` stream listening into `AuthProvider`, backed by a null-safe `SupabaseService` wrapper.
- **Reason:** Keeps Supabase/database calls out of UI widgets, enables unit/widget testing without crashing when `Supabase.initialize` is not called, and removes all simulated auth flows cleanly.
- **Alternatives Considered:** Calling `Supabase.instance.client` directly inside `AuthModalSheet` or keeping simulated fallback logic inside `AuthService`.
- **Consequences:** Clean separation ready for Phase 3 (`institutions` & `members`) and reliable widget tests (`21/21` passing).

## DEC-008: Workspace Preference Persistence vs. Server-Side Truth
- **Date:** 2026-12-07
- **Decision:** Persist only non-sensitive workspace selector IDs (`active_institution_id_<userId>` and `active_period_id_<institutionId>`) in `SharedPreferences`, while fetching all institution details, roles, active status, and reporting periods fresh from Supabase on login/refresh/switch.
- **Reason:** Preserves the user's active workspace across app restarts without caching stale tenant data or trusting client-stored roles/memberships, and immediately revokes UI access when a membership becomes `inactive` in PostgreSQL.
- **Alternatives Considered:** Caching full institution JSON or memberships in `SharedPreferences`.
- **Consequences:** Workspace switching always clears previous institution state first and loads only the newly selected institution's data.

## DEC-009: Server-Side `SECURITY DEFINER` Invitation Token Generation & Acceptance RPCs
- **Date:** 2026-12-08
- **Decision:** Implement staff invitation creation (`create_staff_invitation`) and single-use acceptance (`accept_institution_invitation`) as PostgreSQL `SECURITY DEFINER` RPCs using `pgcrypto` (`gen_random_bytes` + SHA-256 `digest`), returning the raw token once to the inviter and storing only `token_hash` in `institution_invitations`.
- **Reason:** Keeps `service_role` keys completely out of Flutter, enforces inviter role restrictions (`owner` vs `admin`), verifies the accepting user's authenticated email (`auth.uid()` -> `auth.users.email`), reads the assigned role strictly from the stored invitation row, and marks the invite single-use atomically.
- **Alternatives Considered:** Edge Function with `service_role` secret (still compatible later for automated invite emails without changing the table schema).
- **Consequences:** Owners/admins share the generated token directly with invitees (or via email once custom invite delivery is added), and inactive former members can be safely re-invited without losing historical records.

## DEC-010: Reusable `ActivityRepositoryBase` + DB Trigger `validate_activity_period_and_audit()`
- **Date:** 2026-12-08
- **Decision:** Centralize Supabase period-scoped activity CRUD and error mapping in `ActivityRepositoryBase<T>`, and enforce cross-table activity integrity (`reporting_period_id` belongs to `institution_id`, non-closed period check, `reporting_month` within period range, `auth.uid()` `created_by`/`updated_by` stamping, immutable keys) in one shared PostgreSQL trigger `validate_activity_period_and_audit()`.
- **Reason:** Avoids duplicating boilerplate SQL trigger logic and Supabase query/error code across all 8 activity categories (Phases 5–6) while guaranteeing strict server-side tenant & period integrity.
- **Alternatives Considered:** Implementing separate custom triggers and separate Supabase error handlers per category table.
- **Consequences:** Phase 6 categories (energy, generator, LPG, paper, solar, tree, waste) can reuse `ActivityRepositoryBase` and attach `trg_*_integrity` directly.

## DEC-011: Phase 7 Emission Calculation Methodology (`v1.0.0` / `calc-v1.0.0`)
- **Date:** 2026-12-08
- **Decision:** Standardize verified period calculations across both PostgreSQL (`recompute_calculation_snapshot`) and Dart (`EmissionCalculationService`) with:
  1. Seeded `public.emission_factors` (`v1.0.0`) as authoritative DB coefficients.
  2. Vehicles: `vehicle_count * distance_km_per_day * fuel_factor * 0.0485 * operating_days_per_month` (Scope 1 for non-EV institute vehicles, Scope 2 for institute EVs, Scope 3 for staff/student/other).
  3. Energy vs. Generator separation: Electricity/Grid utilities remain in `energy_activities` (`natural-gas` = Scope 1; `purchased-grid` / `coal-power` = Scope 2; `solar-power` / `wind-power` = 0); Backup generators remain strictly in `generator_activities` (Scope 1 direct fuel combustion).
  4. LPG single-factor fix: `cylinder_count * cylinder_weight_kg * 2.988` (eliminates the legacy `monthlyKg * 12 * 2.988` double-factor error).
  5. Paper double-counting control: Explicit `include_student_paper_baseline` toggle on `calculation_snapshots` & UI (`student_count * 0.75 * 3.591`), kept alongside itemized departmental paper reams in `breakdown_json`.
  6. Unfloored mathematical `net_emissions_kg = gross_emissions_kg - total_offsets_kg` (negative values preserved when offsets exceed gross).
- **Reason:** Guarantees exact numerical parity between offline/live Flutter previews, saved Supabase `calculation_snapshots`, and future Phase 8/10 Dashboard and PDF Reports.
- **Alternatives Considered:** Computing totals only on the client or continuing to clamp `netTons` to `0.0`.
- **Consequences:** `DockedSummaryBar` and `FinalSummaryTab` display real multi-user workspace totals and save traceable server snapshots, while legacy guest preview retains compatibility in `CalculatorEngine`.
