# CarbonTrack — Final Verification, Security & Deployment Checklist

**Project:** CarbonTrack (`mobile_app/`)  
**Verification Date:** 2026-12-09  
**Architecture:** Flutter (`^3.13.0`) + Supabase Auth, PostgreSQL RLS (Tables 1–18), RPCs, Private Storage (3 Buckets)

---

## 1. Automated Verification Summary

| Check | Command | Latest Result | Scope |
| --- | --- | --- | --- |
| Static Analysis | `flutter analyze` | **0 issues found** (`26.5s`) | All `lib/` & `test/` Dart files |
| Unit & Widget Tests | `flutter test` | **83 / 83 passed** (`29s`) | 17 test suites across Auth, Institutions, Members, 8 Activity Categories, Emission Math, Dashboard, Storage Attachments, PDF Reports, CSV/Planner/Audit/EcoBot |
| Release Web Bundle | `flutter build web` | **`Built build\web`** (`129.1s`, exit code `0`, Wasm dry-run succeeded) | Full Web release tree-shaken build |

### Executed Test Files (`17` suites, `83` test cases)
1. `test/attachments_test.dart` (4) — Model parsing, file extension/size guards, tenant path formatting, Storage error mapping, UI button
2. `test/auth_test.dart` (7) — Supabase Auth validation, profile ID usage, legacy preference cleanup, error mapping, login/register/reset forms
3. `test/dashboard_test.dart` (3) — Snapshot-to-dashboard mapping, empty & net-negative period handling, chart crash protection
4. `test/emission_calculation_test.dart` (4) — Full 8-category math, Scope 1/2/3 separation, unfloored net balance, LPG single factor, snapshot JSON & widget guards
5. `test/energy_activity_test.dart` (4) — Electricity JSON, diesel exclusion, period/meter normalization, widget render
6. `test/generator_activity_test.dart` (4) — Generator fuel factors, Scope 1 assignment, provider guards, widget render
7. `test/institution_test.dart` (5) — Institution/membership/period parsing, fiscal year helpers, RLS/overlap error mapping, onboarding/switcher UI
8. `test/lpg_activity_test.dart` (4) — LPG single factor (`2.988`), `'faculty-dining'` preset mapping, provider guards, widget render
9. `test/members_test.dart` (4) — Invite permissions, role permission matrix, viewer cap, team screen UI
10. `test/paper_activity_test.dart` (4) — Departmental vs student headcount paper calculation, normalization, provider guards, widget render
11. `test/phase11_real_truth_test.dart` (4) — `WorkspaceCsvExporter` escaping, `NetZeroPlannerScreen` zero/negative baselines, dynamic `InitiativeModel.fromSnapshot(...)` scaling, `EsgAuditSimulatorSheet` readiness, instant `EcoBotChatDrawer` summary, `InstitutionProfileCard` guest fallback
12. `test/reports_test.dart` (4) — `InstitutionReport` parsing/paths, multi-page logo-branded PDF generation across 8 ledgers, finalized immutability guards, `ReportHistoryScreen`
13. `test/solar_activity_test.dart` (4) — Solar generation offsets (`0.792`), provider guards, widget render
14. `test/tree_activity_test.dart` (4) — Botanical & custom species rates, provider guards, widget render
15. `test/vehicle_activity_test.dart` (5) — Vehicle scope resolution, normalization, `ActivityValidators`, RLS/closed-period error mapping, widget render
16. `test/waste_activity_test.dart` (4) — Waste material coefficients, provider guards, widget render
17. `test/widget_test.dart` (15) — App shell, splash, model baselines, CSV export & peer benchmark checks

---

## 2. Supabase Schema & Storage Inventory (`mobile_app/supabase/migrations/`)

All 16 migrations must be applied in chronological order on the target Supabase project:

1. `202612070001_phase1_core_tables_and_triggers.sql` — Tables 1–6 (`profiles`, `institutions`, `institution_members`, `institution_invitations`, `institution_member_permissions`, `reporting_periods`), triggers, overlap & owner protection
2. `202612070002_phase1_rls_and_helpers.sql` — Helper functions (`is_active_member`, `has_role`, `can_access_module`, etc.) & RLS policies
3. `202612070003_fix_institution_creation_and_rls_grants.sql` — `authenticated` grants + atomic `create_institution_with_period` RPC
4. `202612080001_phase4_invitations_and_permissions.sql` — Staff invitation & permission management RPCs
5. `202612080002_phase4_viewer_cap_and_role_sync.sql` — Strict viewer read-only enforcement & permission override reset
6. `202612080003_phase5_activity_integrity_and_vehicles.sql` — Table #7 (`vehicle_activities`) + shared `validate_activity_period_and_audit()`
7. `202612080004_phase6_energy_activities.sql` — Table #8 (`energy_activities`)
8. `202612080005_phase6_generator_activities.sql` — Table #9 (`generator_activities`)
9. `202612080006_phase6_lpg_activities.sql` — Table #10 (`lpg_activities`)
10. `202612080007_phase6_paper_activities.sql` — Table #11 (`paper_activities`)
11. `202612080008_phase6_solar_activities.sql` — Table #12 (`solar_activities`)
12. `202612080009_phase6_tree_activities.sql` — Table #13 (`tree_activities`)
13. `202612080010_phase6_waste_activities.sql` — Table #14 (`waste_activities`)
14. `202612080011_phase7_emission_factors_and_snapshots.sql` — Table #15 (`emission_factors`), Table #16 (`calculation_snapshots`), & `recompute_calculation_snapshot` RPC
15. `202612080012_phase9_storage_and_attachments.sql` — Private buckets (`institution-assets`, `activity-evidence`, `reports`), Storage RLS, & Table #17 (`institution_attachments`)
16. `202612080013_phase10_institution_reports.sql` — Table #18 (`institution_reports`) + immutable finalized report triggers & RLS

---

## 3. Security Verification Checklist

- [x] **Zero Secrets in Client:** Only Supabase URL and public publishable/anon key exist in `lib/core/constants/api_constants.dart` (overridable via `--dart-define`); zero `service_role` keys or private credentials anywhere in `lib/` or `test/`.
- [x] **Strict Tenant Isolation (RLS):** All 18 relational tables enable RLS and scope rows by active `institution_id` membership + role/module permissions.
- [x] **Private Storage Isolation:** All 3 Storage buckets are private (`public = false`); objects enforce `{institution_id}/...` paths and are accessed exclusively via short-lived Signed URLs or authenticated `download(...)` calls.
- [x] **Immutable Finalized Audit Trail:** `institution_reports` blocks `UPDATE` and `DELETE` once `status = 'finalized'` at database trigger, RLS, repository, and provider layers; finalized PDFs use `upsert: false`.
- [x] **Server-Side Sensitive Mutations:** Institution creation, staff invitations (`token_hash`, expiry, email verification), and snapshot recomputations run via PostgreSQL `SECURITY DEFINER` RPCs.
- [x] **Authoritative Calculation Integrity:** All 5 Phase 0 calculation defects (LPG double factor, Energy vs Generator misclassification, zero-clamped net sink, vehicle days consistency, student vs department paper overlap) are resolved in both client services and `recompute_calculation_snapshot`.

---

## 4. Production Deployment Steps

1. **Build Configuration (`--dart-define`):**
   - Pass explicit production Supabase credentials at build time when deploying:
     ```bash
     flutter build web --release \
       --dart-define=SUPABASE_URL=https://<your-project>.supabase.co \
       --dart-define=SUPABASE_ANON_KEY=<your-publishable-key>
     ```
2. **Supabase Auth URL Configuration:**
   - In Supabase Dashboard → **Authentication → URL Configuration**:
     - Set **Site URL** to your production Web origin (and mobile deep-link scheme if building Android/iOS).
     - Add your production domain(s) under **Redirect URLs** so Password Reset recovery links redirect back cleanly into `SetNewPasswordSheet`.
3. **Database Backups & Final Smoke Test:**
   - Enable automated daily backups in Supabase Project Settings.
   - After deploying to your production domain, perform one quick **Password Reset email link** test (`Reset Password` -> email link -> `SetNewPasswordSheet`) against your production Site URL to verify the deferred Phase 2 recovery check in your live hosted environment.

