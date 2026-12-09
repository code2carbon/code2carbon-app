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
| 7 | **Calculator Shell, Docked Bar & Profile** | `calculator_screen.dart`, `docked_summary_bar.dart`, `institution_profile_card.dart` | `PENDING` | Next screen after approval |
| 8a–8h | **Activity Ledgers (One at a Time)** | `vehicle` → `energy` → `generator` → `lpg` → `paper` → `solar` → `tree` → `waste` + `record_attachments_sheet.dart` | `PENDING` | — |
| 9 | **Final Calculation Summary** | `final_summary_tab.dart` | `PENDING` | — |
| 10 | **Net-Zero Planner** | `net_zero_planner_screen.dart` + `planner/widgets/*` | `PENDING` | — |
| 11 | **Reports & History** | `pdf_preview_screen.dart`, `report_history_screen.dart` | `PENDING` | — |
| 12 | **EcoBot Assistant** | `ecobot_chat_drawer.dart` | `PENDING` | — |
| 13 | **Team & Permissions** | `team_management_screen.dart`, `invite_staff_dialog.dart`, `member_permissions_sheet.dart` | `PENDING` | — |

