# CarbonTrack Project Status

**Project Name:** CarbonTrack (`code2carbon` in `mobile_app/`)  
**Objective:** Convert the existing CarbonTrack Flutter mobile application into a production-ready, multi-user, multi-institution carbon accounting system backed independently by Supabase (Auth, PostgreSQL with RLS, private Storage, and Edge Functions).  
**Last Updated:** 2026-12-07

---

## Current Phase & Task
- **Current Phase:** Phase 2 — Real Supabase Authentication (`TESTING` — Register, `profiles` sync, Logout, Invalid Credentials, Login & Session Restore verified on device/Web; Password Reset recovery UI & `redirectTo` fix added and awaiting re-test)
- **Current Task:** Re-test Password Reset flow with fixed Web `redirectTo` & Supabase URL Configuration, then approve Phase 3
- **Next Recommended Action:** Verify Password Reset (after adding `http://localhost:**` to Supabase Redirect URLs & running on a fixed port like `--web-port=8080`), then commit Phase 2 and approve **Phase 3: Institution onboarding and workspace**.

---

## Current Architecture Summary
- **Frontend:** Flutter (Dart SDK `^3.13.0`), feature-based structure (`lib/app/`, `lib/core/`, `lib/shared/`, `lib/features/`).
- **State Management:** Singleton `ChangeNotifier` (`CalculatorEngine` for in-memory calculator; `AuthProvider` for real Supabase Auth state & session listening) and local widget `StatefulWidget` state (`DashboardScreen`, `NetZeroPlannerScreen`, `EcoBotChatDrawer`, `EsgAuditSimulatorSheet`).
- **Backend / Supabase:** `supabase_flutter` (`^2.18.3`) initialized via `SupabaseService.initialize()` in `lib/main.dart` using dedicated `mobile_app` project URL & publishable key (overridable via `--dart-define`). Phase 1 tables (1–6) and RLS policies are deployed and verified on Supabase. Real Supabase Auth (`AuthRepository`, `AuthService`, `AuthProvider`, `LoginScreen`, `RegisterScreen`, `AuthModalSheet`) is wired to Supabase Auth and `public.profiles`. Activity tables (7–18), institution onboarding, and activity repositories are not yet implemented.
- **Persistence:** User auth session is persisted by Supabase Auth and restored on startup; `public.profiles` rows are fetched/ensured via `AuthRepository`. Legacy simulated `SharedPreferences` auth keys (`auth_user_email`, `auth_user_name`, `auth_user_institution`) are scrubbed on startup. Institutions, activities, calculations, and attachments remain in-memory until Phases 3–9.

---

## Phase Completion Summary
- **Overall Completion:** Phase 2 of 12 implemented (Phase 0–1 verified; Phase 2 unit/widget tests passed, live Auth manual check pending)
- **Completed Phases:** Phase 0 (`VERIFIED`), Phase 1 (`VERIFIED` in Supabase)
- **In-Progress Tasks:** Phase 2 (`IMPLEMENTED` — awaiting manual end-to-end Supabase Auth check)
- **Pending Phases:** Phases 3–12
- **Blocked Tasks:** None

---

## Known Issues & Confirmed Bugs (Verified in Phase 0)
1. **LPG Double-Factor Bug:** `LpgRow.annualKg` (`lib/features/calculator/models/ledger_models.dart:161`) multiplies `monthlyKg` (which already includes `factor = 2.988`) by `factor` a second time (`monthlyKg * 12.0 * factor`).
2. **Energy Ledger Misclassification:** `EnergyLedgerWidget` (`lib/features/calculator/widgets/energy_ledger_widget.dart:243-280`) allows `'diesel-generator'` and `'natural-gas'`. `'diesel-generator'` is missing from `EmissionFactors.energyCoefficients` (falls back to `0.792`), and `CalculatorEngine.totalScope2Tons` adds all `energyRows` into Scope 2.
3. **Net Emissions Clamped at Zero:** `CalculatorEngine.netTons` (`lib/features/calculator/services/calculator_engine.dart:241`) calls `.clamp(0.0, double.infinity)`, hiding excess offsets.
4. **Vehicle Formula & Hardcoded Days:** `VehicleRow.dailyKg` uses an undocumented `0.0485` multiplier across all vehicle types and hardcodes `20` working days/month (`240` days/year).
5. **Paper Double-Counting Risk:** `CalculatorEngine.totalPaperTonsAnnual` sums `studentPaperTonsAnnual` (`studentsCount * 0.75 * 3.591 / 1000`) plus all `paperDeptRows` without overlap protection.
6. **LPG Location Preset Mismatch:** `LpgLedgerWidget` includes `'faculty-dining'`, which `LpgRow` maps to `'Other Facility'`.
7. **Unused / Incomplete `CalculationSummary`:** `lib/shared/models/calculation_summary.dart:38` computes `scope1Kg => generatorKg + lpgKg` (omitting Scope 1 vehicles) and is unused by `CalculatorEngine`.
8. **Simulated Sync, Dashboard & Audit:** `FinalSummaryTab` still simulates Supabase sync with `Future.delayed`; `DashboardScreen` uses hardcoded `DashboardDataModel.defaultData`; `NetZeroPlannerScreen` uses hardcoded `82.5` baseline; `EsgAuditSimulatorSheet` simulates verification steps. (Simulated Auth has been replaced in Phase 2.)
9. **Analyzer Issues:** `flutter analyze` currently reports 10 pre-existing items (2 `unused_import` warnings in `home_screen.dart` and `splash_screen.dart`; 8 `unnecessary_underscores` infos in calculator ledger widgets).

---

## Important Notes
- **Scope Rule:** Only `mobile_app/` is authoritative. External folders outside `mobile_app/` must **not** be referenced for Supabase configuration, schema, or backend code.
- **Unstaged Changes Preserved:** Local unstaged edits in `IMPLEMENTATION_PLAN.md`, `lib/core/constants/api_constants.dart`, and `lib/main.dart` were intentionally kept uncommitted per user instruction.
- **Test Baseline:** `flutter test` passes 22/22 tests (`test/auth_test.dart`: 7/7, `test/widget_test.dart`: 15/15).

