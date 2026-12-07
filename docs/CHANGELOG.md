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
