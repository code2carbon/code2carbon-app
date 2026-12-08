# CarbonTrack Project Status

**Project Name:** CarbonTrack (`code2carbon` in `mobile_app/`)  
**Objective:** Convert the existing CarbonTrack Flutter mobile application into a production-ready, multi-user, multi-institution carbon accounting system backed independently by Supabase (Auth, PostgreSQL with RLS, private Storage, and Edge Functions).  
**Last Updated:** 2026-12-08

---

## Current Phase & Task
- **Current Phase:** Phase 7 — Emission Calculation Engine (`IMPLEMENTED` — Phase 6 all 7 categories `VERIFIED` live; `emission_factors` #15, `calculation_snapshots` #16, `recompute_calculation_snapshot` RPC, `EmissionCalculationService`, and live Summary UI implemented; 68/68 automated tests passing; live snapshot recomputation verification pending)
- **Current Task:** Apply `202612080011_phase7_emission_factors_and_snapshots.sql` in Supabase SQL Editor and verify live Summary calculation & `calculation_snapshots` persistence before starting Phase 8 (Real Dashboard)
- **Next Recommended Action:** Run migration `202612080011`, recompute & save a snapshot in **Calculator → Summary**, verify `public.calculation_snapshots`, then approve moving to **Phase 8: Real Dashboard**.

---

## Current Architecture Summary
- **Frontend:** Flutter (Dart SDK `^3.13.0`), feature-based structure (`lib/app/`, `lib/core/`, `lib/shared/`, `lib/features/`).
- **State Management:** Singleton `ChangeNotifier` (`AuthProvider`, `WorkspaceProvider`, `VehicleProvider`, `EnergyProvider`, `GeneratorProvider`, `LpgProvider`, `PaperProvider`, `SolarProvider`, `TreeProvider`, `WasteProvider`, `CalculationSnapshotProvider`, plus `CalculatorEngine` for guest preview) and local widget `StatefulWidget` state (`DashboardScreen`, `NetZeroPlannerScreen`, `EcoBotChatDrawer`, `EsgAuditSimulatorSheet`).
- **Backend / Supabase:** `supabase_flutter` (`^2.18.3`) initialized via `SupabaseService.initialize()` in `lib/main.dart`. Phases 1–6 tables (1–14), triggers, and RPCs are verified on Supabase. Phase 7 tables (`emission_factors` #15, `calculation_snapshots` #16) and `recompute_calculation_snapshot(...)` RPC are implemented alongside deterministic `EmissionCalculationService` & `CalculationSnapshotProvider`. Tables 17–18 (`institution_attachments`, `institution_reports`) remain pending in Phases 9–10.
- **Persistence:** User auth sessions, institutions, memberships, permissions, reporting periods, all 8 activity categories, and period `calculation_snapshots` are persisted in Supabase PostgreSQL. Dashboard/Planner queries, PDF report archive, and Storage attachments remain pending in Phases 8–10.

---

## Phase Completion Summary
- **Overall Completion:** Phase 7 implemented (Phases 0, 1, 3, 4, 5 & 6 verified; Phase 2 Password Reset re-test deferred; Phase 7 automated tests passed, live DB snapshot test pending)
- **Completed Phases:** Phase 0 (`VERIFIED`), Phase 1 (`VERIFIED`), Phase 3 (`VERIFIED`), Phase 4 (`VERIFIED`), Phase 5 (`VERIFIED`), Phase 6 (`VERIFIED`)
- **In-Progress Tasks:** Phase 2 (`TESTING` — Password Reset re-test deferred), Phase 7 (`IMPLEMENTED` — awaiting live SQL migration & snapshot verification)
- **Pending Phases:** Phases 8–12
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
- **Test Baseline:** `flutter test` passes 68/68 tests (`test/auth_test.dart`: 7/7, `test/institution_test.dart`: 5/5, `test/members_test.dart`: 4/4, `test/vehicle_activity_test.dart`: 5/5, `test/energy_activity_test.dart`: 4/4, `test/generator_activity_test.dart`: 4/4, `test/lpg_activity_test.dart`: 4/4, `test/paper_activity_test.dart`: 4/4, `test/solar_activity_test.dart`: 4/4, `test/tree_activity_test.dart`: 4/4, `test/waste_activity_test.dart`: 4/4, `test/emission_calculation_test.dart`: 4/4, `test/widget_test.dart`: 15/15).

