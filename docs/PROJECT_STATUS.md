# CarbonTrack Project Status

**Project Name:** CarbonTrack (`code2carbon` in `mobile_app/`)  
**Objective:** Convert the existing CarbonTrack Flutter mobile application into a production-ready, multi-user, multi-institution carbon accounting system backed independently by Supabase (Auth, PostgreSQL with RLS, private Storage, and Edge Functions).  
**Last Updated:** 2026-12-07

---

## Current Phase & Task
- **Current Phase:** Phase 1 — Database Foundation and RLS (`IMPLEMENTED` — SQL migrations written; live Supabase execution & RLS tests pending manual/DB run)
- **Current Task:** Deliver Phase 1 SQL migrations, verification queries, and Supabase dashboard checklist; await user verification & approval before Phase 2
- **Next Recommended Action:** Apply `supabase/migrations/202612070001_phase1_core_tables_and_triggers.sql` and `202612070002_phase1_rls_and_helpers.sql` to a dedicated `mobile_app` Supabase project, run the SQL verification queries, then approve **Phase 2: Real Supabase Authentication**.

---

## Current Architecture Summary
- **Frontend:** Flutter (Dart SDK `^3.13.0`), feature-based structure (`lib/app/`, `lib/core/`, `lib/shared/`, `lib/features/`).
- **State Management:** Singleton `ChangeNotifier` (`CalculatorEngine`, `AuthService`) and local widget `StatefulWidget` state (`DashboardScreen`, `NetZeroPlannerScreen`, `EcoBotChatDrawer`, `EsgAuditSimulatorSheet`).
- **Backend / Supabase:** `supabase_flutter` (`^2.18.3`) is conditionally initialized in `lib/main.dart` via `--dart-define` values (`SUPABASE_URL`, `SUPABASE_ANON_KEY`) in `lib/core/constants/api_constants.dart`. Phase 1 SQL migrations for Tables 1–6, triggers, and `SECURITY DEFINER` RLS policies are written in `mobile_app/supabase/migrations/`. Activity tables (7–18), repositories, and Edge Functions are not yet implemented.
- **Persistence:** None for institutions, activities, calculations, or attachments (in-memory only). `SharedPreferences` is only used for simulated auth metadata (`auth_user_email`, `auth_user_name`, `auth_user_institution`).

---

## Phase Completion Summary
- **Overall Completion:** Phase 1 of 12 implemented locally (SQL migrations awaiting live DB execution & verification)
- **Completed Phases:** Phase 0 (`VERIFIED`)
- **In-Progress Tasks:** Phase 1 (`IMPLEMENTED` — awaiting Supabase DB apply & SQL verification)
- **Pending Phases:** Phases 2–12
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
8. **Simulated Auth, Sync, Dashboard & Audit:** `AuthService` ignores passwords and uses fake Google/demo logins; `FinalSummaryTab` simulates Supabase sync with `Future.delayed`; `DashboardScreen` uses hardcoded `DashboardDataModel.defaultData`; `NetZeroPlannerScreen` uses hardcoded `82.5` baseline; `EsgAuditSimulatorSheet` simulates verification steps.
9. **Analyzer Issues:** `flutter analyze` currently reports 10 pre-existing items (2 `unused_import` warnings in `home_screen.dart` and `splash_screen.dart`; 8 `unnecessary_underscores` infos in calculator ledger widgets).

---

## Important Notes
- **Scope Rule:** Only `mobile_app/` is authoritative. External folders outside `mobile_app/` must **not** be referenced for Supabase configuration, schema, or backend code.
- **Unstaged Changes Preserved:** Local unstaged edits in `IMPLEMENTATION_PLAN.md`, `lib/core/constants/api_constants.dart`, and `lib/main.dart` were intentionally kept uncommitted per user instruction.
- **Test Baseline:** `flutter test` passes 15/15 existing tests (note: existing tests assert current hardcoded defaults and pre-fix calculation formulas).

