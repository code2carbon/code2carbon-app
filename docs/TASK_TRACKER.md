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
- [x] Inactive membership handling & access revocation (`VERIFIED` live)

## 5. Staff Invitations & Permissions
- [x] Server-side secure invitation creation (`create_staff_invitation` SECURITY DEFINER RPC) (`VERIFIED` live)
- [x] Single-use, email-verified invitation acceptance flow (`accept_institution_invitation` RPC) (`VERIFIED` live)
- [x] Member list, role display, and safe member deactivation (`VERIFIED` live)
- [x] Module/category-level permission enforcement in Flutter UI & RLS (`VERIFIED` live)

## 6. Activity Modules (CRUD + Supabase Persistence)
- [x] Common activity repository/provider/validation pattern (`VERIFIED` live)
- [x] Vehicles (`vehicle_activities`) (`VERIFIED` live)
- [x] Energy (`energy_activities`) — exclude diesel generator (`VERIFIED` live)
- [x] Generators (`generator_activities`) (`VERIFIED` live)
- [x] LPG (`lpg_activities`) — fix `'faculty-dining'` preset mismatch (`VERIFIED` live)
- [x] Paper (`paper_activities`) — prevent student/dept double-counting (`VERIFIED` live)
- [x] Solar (`solar_activities`) (`VERIFIED` live)
- [x] Trees (`tree_activities`) (`VERIFIED` live)
- [x] Waste (`waste_activities`) (`VERIFIED` live)

## 7. Emission Calculation Engine
- [x] Formalize calculation specification per category (`DEC-011`) (`IMPLEMENTED`)
- [x] Fix LPG double-factor bug (`IMPLEMENTED` in `LpgActivity` & PostgreSQL RPC)
- [x] Fix Energy vs. Generator scope & factor separation (`IMPLEMENTED`)
- [x] Verify Vehicle formula (`0.0485`) and operating days (`IMPLEMENTED`)
- [x] Remove silent zero-clamping on mathematical `netTons` (`IMPLEMENTED` in `CalculationSnapshot` & RPC)
- [x] Keep guest `CalculationSummary` compatible while superseding live totals via `CalculationSnapshot` (`IMPLEMENTED`)
- [x] Persist `calculation_snapshots` with factor & calculation versions (`VERIFIED` live)

## 8. Dashboard & Net-Zero Planner
- [x] Replace `DashboardDataModel.defaultData` with DB-backed institution/period metrics (`VERIFIED` live)
- [ ] Connect `NetZeroPlannerScreen` baseline to real institution footprint (`NOT STARTED` — Phase 11)
- [x] Implement loading, empty, and error states (`VERIFIED` live)

## 9. Storage, Attachments & PDF Reports
- [x] Private Storage buckets (`institution-assets`, `activity-evidence`, `reports`) + policies (`IMPLEMENTED` — live SQL apply pending)
- [x] Upload/signed-URL preview/delete for institution assets & activity bills (`IMPLEMENTED` — live upload test pending)
- [ ] Generate PDFs from verified DB snapshots + upload to `reports` + `institution_reports` history (`NOT STARTED`)

## 10. Cleanup & Final Verification
- [ ] Remove simulated cloud sync, fake ESG audit delay, and hardcoded sample defaults (`NOT STARTED`)
- [ ] Clean up 10 pre-existing `flutter analyze` issues (`NOT STARTED`)
- [ ] Remove leftover external-folder comments (`carbontrack/...`) (`NOT STARTED`)
- [ ] Execute full Phase 12 verification suite (`NOT STARTED`)

