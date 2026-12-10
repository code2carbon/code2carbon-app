# CarbonTrack — UI Screen Modernization Tracker

**Statuses:** `PENDING`, `IN PROGRESS`, `VERIFIED`, `DEFERRED`

| Priority | Screen / Area | Files | Status | Notes |
| --- | --- | --- | --- | --- |
| 0 | **Design System Foundation** | `lib/app/theme/*`, `lib/shared/widgets/design_system.dart` | `VERIFIED` | Tokens, ThemeData & reusable components created |
| 1 | **Startup, Splash & Android Launch** | `main.dart`, `splash_screen.dart`, `android/app/src/main/res/*` | `VERIFIED` | Rounded density launch logos (`84–192 px`) + parallel `900 ms` startup settle |
| 2 | **Navigation Shell, AppBar, Drawer & Workspace Overlays** | `main_navigation_shell.dart`, `custom_app_bar.dart`, `workspace_context_bar.dart`, `workspace_switcher_sheet.dart` | `VERIFIED` | Restored `Code2Carbon` wordmark, crisp `34×34` `#2563EB` EcoBot & black-bordered Profile circles, `Checking reporting periods...` loading guard (`86/86` tests) |
| 3 | **Authentication** | `auth_modal_sheet.dart`, `login_screen.dart`, `register_screen.dart`, `auth_form_content.dart`, `set_new_password_sheet.dart` | `VERIFIED` | Unified `AppBottomSheet`, `AppCard`, `AppTextField`, `AppButton.text`, flat `AppTheme` submit buttons, rounded brand emblem & compact `360×640` test (`87/87` tests) |
| 4 | **Institution Onboarding** | `institution_onboarding_screen.dart` | `VERIFIED` | Restored Title Hero Card + open-canvas form, Required/Active-Cycle prioritized sections & app-wide readable floating labels (`88/88` tests) |
| 5 | **Home Hub** | `home_screen.dart` + `home/widgets/*` | `VERIFIED` | Shared `HomeSectionHeader`, above-fold CTAs, reduced-motion Lottie + methodology, intrinsic-height card grids (`89/89` tests) |
| 6 | **Dashboard + ESG Readiness Sheet** | `dashboard_screen.dart` + `dashboard/widgets/*` | `VERIFIED` | Hero KPI + compact KPI tiles preserved; outer section boxes removed for open hairline-divided analytics flow (`90/90` tests) |
| 7 | **Calculator Shell, Docked Bar & Profile** | `calculator_screen.dart`, `docked_summary_bar.dart`, `institution_profile_card.dart` | `VERIFIED` | Green active pill tabs + reduced-motion scroll, crisp `DockedSummaryBar`, open-canvas `InstitutionProfileCard` with global readable inputs & `360×640` test (`91/91` tests) |
| 8a | **Vehicle Emissions Ledger (+ Ledger Card Standard)** | `ledger_shared_widgets.dart`, `vehicle_ledger_widget.dart` | `VERIFIED` | Added shared `LedgerRecordCard` (`AppCard` + `12 px` gap), `LedgerRecordHeaderRow`, `LedgerHeader`, `LedgerNoticeBanner`, readable form sheet & `360×640` test (`92/92` tests) |
| 8b | **Energy Emissions Ledger** | `energy_ledger_widget.dart` | `VERIFIED` | Meter `LedgerRecordCard` + aligned `LedgerRecordHeaderRow`, Scope 2 emission spotlight, bill attachment bar, `AppBottomSheet` form & `360×640` test (`93/93` tests) |
| 8c | **Generator Emissions Ledger** | `generator_ledger_widget.dart` | `VERIFIED` | Generator `LedgerRecordCard` + aligned `LedgerRecordHeaderRow`, Scope 1 emission spotlight, diesel slip attachment bar, `AppBottomSheet` form & `360×640` test (`94/94` tests) |
| 8d | **LPG & Canteen Emissions Ledger** | `lpg_ledger_widget.dart` | `VERIFIED` | Dining `LedgerRecordCard` + aligned `LedgerRecordHeaderRow`, Scope 1 emission spotlight, `AppBottomSheet` form & `360×640` test (`95/95` tests) |
| 8e | **Paper & Headcount Emissions Ledger** | `paper_ledger_widget.dart` | `VERIFIED` | `AppCard` Student Headcount Sync baseline (overflow-guarded), department `LedgerRecordCard` + `LedgerRecordHeaderRow`, Scope 3 spotlight, `AppBottomSheet` form & `360×640` test (`96/96` tests) |
| 8f | **Solar PV Clean Offsets Ledger** | `solar_offset_widget.dart` | `VERIFIED` | Solar array `LedgerRecordCard` + aligned `LedgerRecordHeaderRow`, `AppColors.offset` `-tCO₂e/mo` spotlight, `AppBottomSheet` form & `360×640` test (`97/97` tests) |
| 8g | **Native Tree Carbon Sinks Ledger** | `tree_offset_widget.dart` | `VERIFIED` | Tree grove `LedgerRecordCard` + aligned `LedgerRecordHeaderRow`, `AppColors.offset` `-tCO₂e/yr` spotlight, `AppBottomSheet` form & `360×640` test (`98/98` tests) |
| 8h | **Waste Recycling Offsets & Evidence Sheet** | `waste_offset_widget.dart`, `record_attachments_sheet.dart` | `VERIFIED` | Waste stream `LedgerRecordCard` + aligned `LedgerRecordHeaderRow`, `AppBottomSheet` Evidence & Bills sheet (`>= 11.5 px` typography) & `360×640` test (`99/99` tests) |
| 9 | **Final Calculation Summary** | `final_summary_tab.dart` | `VERIFIED` | `AppColors.heroGreenGradient` hero card + open-canvas hairline-divided Scope, Category, Snapshot & Report sections, 2-col `AppCard` intensity tiles, `AppButton` actions & `360×640` test (`100/100` tests) |
| 10 | **Net-Zero Planner** | `net_zero_planner_screen.dart` + `planner/widgets/*` | `VERIFIED` | `AppBadge` baseline context, `AppCard` KPI tiles (`>= 11.5 px`), open-canvas `TrajectoryChartWidget` with dashed/solid legend, crisp border-tinted `InitiativeCard` (`AppDurations.feedback` / reduced-motion) & `360×640` test (`101/101` tests) |
| 11 | **Reports & History** | `pdf_preview_screen.dart`, `report_history_screen.dart` | `VERIFIED` | Flat hairline AppBars, `AppButton` Draft/Finalize bottom bar, semantic archive `AppCard`s + `AppBadge`s + `AppStateView` & `360×640` test (`102/102` tests) |
| 12 | **EcoBot Assistant** | `ecobot_chat_drawer.dart` | `PENDING` | — |
| 13 | **Team & Permissions** | `team_management_screen.dart`, `invite_staff_dialog.dart`, `member_permissions_sheet.dart` | `PENDING` | — |

