# CarbonTrack Project Status

**Project Name:** CarbonTrack (`code2carbon` in `mobile_app/`)  
**Objective:** Convert the existing CarbonTrack Flutter mobile application into a production-ready, multi-user, multi-institution carbon accounting system backed independently by Supabase (Auth, PostgreSQL with RLS, private Storage, and Edge Functions).  
**Last Updated:** 2026-12-08

---

## Current Phase & Task
- **Current Phase:** Phase 6 — Remaining Activity Categories (`IN PROGRESS` — Categories 1–6 **Energy**, **Generators**, **LPG**, **Paper**, **Solar PV**, **Native Trees** `VERIFIED` live; Category 7/7 **Waste Recycling** `IMPLEMENTED`, 64/64 automated tests passing; live Waste CRUD & RLS verification pending)
- **Current Task:** Apply `202612080010_phase6_waste_activities.sql` in Supabase SQL Editor and verify Waste insert, fetch, update, delete, RLS, and multi-user visibility before starting Phase 7 (Emission Calculation Engine)
- **Next Recommended Action:** Run migration `202612080010`, verify Waste CRUD & RLS live, then approve moving to **Phase 7: Emission Calculation Engine (`calculation_snapshots`)**.

---

## Current Architecture Summary
- **Frontend:** Flutter (Dart SDK `^3.13.0`), feature-based structure (`lib/app/`, `lib/core/`, `lib/shared/`, `lib/features/`).
- **State Management:** Singleton `ChangeNotifier` (`AuthProvider`, `WorkspaceProvider`, `VehicleProvider`, `EnergyProvider`, `GeneratorProvider`, `LpgProvider`, `PaperProvider`, `SolarProvider`, `TreeProvider`, `WasteProvider`, plus `CalculatorEngine` for guest preview & Phase 7 consolidation) and local widget `StatefulWidget` state (`DashboardScreen`, `NetZeroPlannerScreen`, `EcoBotChatDrawer`, `EsgAuditSimulatorSheet`).
- **Backend / Supabase:** `supabase_flutter` (`^2.18.3`) initialized via `SupabaseService.initialize()` in `lib/main.dart`. Phases 1–5 tables (1–7), triggers, and RPCs plus Phase 6 Categories 1–6 (`energy_activities` #8 through `tree_activities` #13) are verified on Supabase. Phase 6 Category 7 (`waste_activities` #14 + RLS + `WasteRepository` + `WasteProvider` wired to `WasteOffsetWidget`) is implemented. Calculation/report tables 15–18 are not yet implemented.
- **Persistence:** User auth sessions, institutions, memberships, permissions, reporting periods, and all 8 activity categories (`vehicle_activities`, `energy_activities`, `generator_activities`, `lpg_activities`, `paper_activities`, `solar_activities`, `tree_activities`, `waste_activities`) are persisted in Supabase PostgreSQL. Calculation snapshots, Dashboard/Planner persistence, Reports, and Storage attachments remain pending in Phases 7–10.

---

## Phase Completion Summary
- **Overall Completion:** All 7 Phase 6 categories implemented (Phases 0, 1, 3, 4, 5 & Categories 1–6 verified; Phase 2 Password Reset re-test deferred; Phase 6 Category 7/7 Waste automated tests passed, live CRUD test pending)
- **Completed Phases:** Phase 0 (`VERIFIED`), Phase 1 (`VERIFIED`), Phase 3 (`VERIFIED`), Phase 4 (`VERIFIED`), Phase 5 (`VERIFIED`)
- **In-Progress Tasks:** Phase 2 (`TESTING` — Password Reset re-test deferred), Phase 6 (`IN PROGRESS` — Categories 1–6 `VERIFIED`; Category 7/7 Waste awaiting live verification)
- **Pending Phases:** Phases 7–12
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
- **Test Baseline:** `flutter test` passes 64/64 tests (`test/auth_test.dart`: 7/7, `test/institution_test.dart`: 5/5, `test/members_test.dart`: 4/4, `test/vehicle_activity_test.dart`: 5/5, `test/energy_activity_test.dart`: 4/4, `test/generator_activity_test.dart`: 4/4, `test/lpg_activity_test.dart`: 4/4, `test/paper_activity_test.dart`: 4/4, `test/solar_activity_test.dart`: 4/4, `test/tree_activity_test.dart`: 4/4, `test/waste_activity_test.dart`: 4/4, `test/widget_test.dart`: 15/15).

