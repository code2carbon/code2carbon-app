# CarbonTrack Task Tracker

**Allowed Statuses:** `NOT STARTED`, `IN PROGRESS`, `IMPLEMENTED`, `TESTING`, `VERIFIED`, `BLOCKED`, `NEEDS IMPROVEMENT`

---

## 1. Phase 0: Audit & Project Memory
- [x] Inspect Git status, `pubspec.yaml`, and full `lib/` structure (`VERIFIED`)
- [x] Audit `CalculatorEngine`, all 8 activity models/widgets, Dashboard, Planner, Reports, EcoBot (`VERIFIED`)
- [x] Identify calculation bugs, simulated flows, and security/data-loss risks (`VERIFIED`)
- [x] Run baseline `flutter analyze` and `flutter test` (`VERIFIED`)
- [x] Initialize `docs/` permanent project memory (`VERIFIED`)

## 2. Database Foundation & RLS (Tables 1–18)
- [x] `profiles` table + auto-create trigger on `auth.users` (`VERIFIED`)
- [x] `institutions` table + auto-owner trigger + `create_institution` RPC (`VERIFIED`)
- [x] `institution_members` table + constraints + active-owner guard (`VERIFIED`)
- [x] `institution_invitations` table (`token_hash`, expiry, single-use) (`VERIFIED`)
- [x] `institution_member_permissions` table (`VERIFIED`)
- [x] `reporting_periods` table + non-overlapping date-range trigger (`VERIFIED`)
- [x] `SECURITY DEFINER` RLS helper functions (`is_active_member`, `has_role`, `shares_active_institution`, `can_access_module`, `can_manage_member_permissions`) (`VERIFIED`)
- [ ] Activity tables 7–14 (`vehicle`, `energy`, `generator`, `lpg`, `paper`, `solar`, `tree`, `waste`) (`NOT STARTED`)
- [ ] Calculation & reporting tables 15–18 (`emission_factors`, `calculation_snapshots`, `institution_reports`, `institution_attachments`) (`NOT STARTED`)

## 3. Authentication
- [x] Real email + password registration & login via Supabase Auth (`VERIFIED` live)
- [x] Session persistence & restore across app restart (`VERIFIED` live)
- [x] Password reset flow (`TESTING` — `redirectTo`, `SetNewPasswordSheet`, recovery OTP & `otp_expired` handling added; re-test pending)
- [x] Auth state listener & `profiles` row sync (`VERIFIED` live)
- [x] Remove simulated `SharedPreferences` auth, fake Google login, and demo-assessor login (`VERIFIED` in `test/auth_test.dart`)

## 4. Institution Management & Workspace
- [x] Post-login membership check & onboarding screen (Create or Join) (`VERIFIED` live)
- [x] Institution creation form saved to Supabase + initial reporting period (`VERIFIED` live)
- [x] Active institution & reporting period workspace switcher (`VERIFIED` live)
- [x] Inactive membership handling & access revocation (`IMPLEMENTED` — live multi-account test in Phase 4)

## 5. Staff Invitations & Permissions
- [x] Server-side secure invitation creation (`create_staff_invitation` SECURITY DEFINER RPC) (`IMPLEMENTED` — live test pending)
- [x] Single-use, email-verified invitation acceptance flow (`accept_institution_invitation` RPC) (`IMPLEMENTED` — live test pending)
- [x] Member list, role display, and safe member deactivation (`IMPLEMENTED` — live test pending)
- [x] Module/category-level permission enforcement in Flutter UI & RLS (`IMPLEMENTED` — live multi-account test pending)

## 6. Activity Modules (CRUD + Supabase Persistence)
- [ ] Common activity repository/provider/validation pattern (`NOT STARTED`)
- [ ] Vehicles (`vehicle_activities`) (`NOT STARTED`)
- [ ] Energy (`energy_activities`) — exclude diesel generator (`NOT STARTED`)
- [ ] Generators (`generator_activities`) (`NOT STARTED`)
- [ ] LPG (`lpg_activities`) — fix `'faculty-dining'` preset mismatch (`NOT STARTED`)
- [ ] Paper (`paper_activities`) — prevent student/dept double-counting (`NOT STARTED`)
- [ ] Solar (`solar_activities`) (`NOT STARTED`)
- [ ] Trees (`tree_activities`) (`NOT STARTED`)
- [ ] Waste (`waste_activities`) (`NOT STARTED`)

## 7. Emission Calculation Engine
- [ ] Formalize calculation specification per category (`NOT STARTED`)
- [ ] Fix LPG double-factor bug (`NOT STARTED`)
- [ ] Fix Energy vs. Generator scope & factor separation (`NOT STARTED`)
- [ ] Verify Vehicle formula (`0.0485`) and operating days (`NOT STARTED`)
- [ ] Remove silent zero-clamping on mathematical `netTons` (`NOT STARTED`)
- [ ] Fix or retire unused `CalculationSummary` (`NOT STARTED`)
- [ ] Persist `calculation_snapshots` with factor & calculation versions (`NOT STARTED`)

## 8. Dashboard & Net-Zero Planner
- [ ] Replace `DashboardDataModel.defaultData` with DB-backed institution/period metrics (`NOT STARTED`)
- [ ] Connect `NetZeroPlannerScreen` baseline to real institution footprint (`NOT STARTED`)
- [ ] Implement loading, empty, and error states (`NOT STARTED`)

## 9. Storage, Attachments & PDF Reports
- [ ] Private Storage buckets (`institution-assets`, `activity-evidence`, `reports`) + policies (`NOT STARTED`)
- [ ] Upload/signed-URL preview/delete for institution assets & activity bills (`NOT STARTED`)
- [ ] Generate PDFs from verified DB snapshots + upload to `reports` + `institution_reports` history (`NOT STARTED`)

## 10. Cleanup & Final Verification
- [ ] Remove simulated cloud sync, fake ESG audit delay, and hardcoded sample defaults (`NOT STARTED`)
- [ ] Clean up 10 pre-existing `flutter analyze` issues (`NOT STARTED`)
- [ ] Remove leftover external-folder comments (`carbontrack/...`) (`NOT STARTED`)
- [ ] Execute full Phase 12 verification suite (`NOT STARTED`)

