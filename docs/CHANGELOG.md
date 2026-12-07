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
