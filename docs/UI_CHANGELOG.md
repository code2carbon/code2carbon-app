# CarbonTrack — UI/UX Modernization Changelog

All UI/UX modernization updates are recorded screen-by-screen here.

---

## [Foundation & Screen 1] — Centralized Design System + Startup, Splash & Android Launch (2026-12-09)

### Added
- `lib/app/theme/app_spacing.dart`: Base `4 px` spacing tokens (`AppSpacing`), radius tokens (`AppRadius`), and animation duration tokens (`AppDurations`).
- `lib/shared/widgets/` (`app_buttons.dart`, `app_inputs.dart`, `app_cards.dart`, `app_feedback.dart`, `design_system.dart`): Full reusable Design System library (`AppButton`, `AppIconButton`, `AppTextField`, `AppSearchField`, `AppDropdownField`, `AppDatePickerField`, `AppSwitchTile`, `AppCheckboxTile`, `AppRadioTile`, `AppCard`, `AppSummaryCard`, `AppSectionHeader`, `AppScreenHeader`, `AppBadge`, `AppStateView`, `AppConfirmDialog`, `AppBottomSheet`, `AppSnackBar`).
- `android/app/src/main/res/values/colors.xml`: `#F7F9F7` launch background color resource matching `AppColors.lightBg`.
- `docs/UI_UX_AUDIT.md`, `docs/DESIGN_SYSTEM.md`, `docs/UI_SCREEN_TRACKER.md`, `docs/UI_CHANGELOG.md`.

### Changed
- `lib/app/theme/app_colors.dart`, `app_typography.dart`, `app_theme.dart`: Updated to the restrained forest-green sustainability palette (`#176B45` / `#F7F9F7` / `#17231D`), minimum `11.5 px` UI typography scale, and complete Material 3 theme coverage (`filledButtonTheme`, `textButtonTheme`, `snackBarTheme`, `dialogTheme`, `switchTheme`, `checkboxTheme`, `radioTheme`).
- `lib/main.dart`: Moved `SupabaseService.initialize()` out from before `runApp()` so the branded splash paints on the very first frame without blocking on Android's native splash.
- `lib/features/splash/screens/splash_screen.dart`: Replaced artificial `2400 ms` timer, repeating pulse loop, radial blobs, fake `%` bar, and generic icon box with real sequential startup (`SupabaseService.initialize()` → `AuthProvider().init()` → `WorkspaceProvider().syncWithAuth()`), real `assets/images/app_logo_512.png` brand mark, reduced-motion support, and graceful retry/preview-mode error card.
- `android/app/src/main/res/drawable/launch_background.xml`, `drawable-v21/launch_background.xml`, `values/styles.xml`, `values-night/styles.xml`: Enabled centered `@drawable/launch_logo` on `#F7F9F7` in both day and night styles to eliminate white/black cold-start flashes.

### Testing
- `flutter analyze`: **No issues found** (`52.8s`).
- `flutter test`: **85 / 85 passed** (`test/design_system_test.dart`, Splash tests in `test/widget_test.dart`, and all prior tests).
- Real-device cold-start & splash layout visual review on Vivo Android: **Verified launch logo & rounded Splash styling**.

---

## [Screen 2] — Navigation Shell, Top AppBar, Drawer & Workspace Overlays (2026-12-09)

### Changed
- `lib/shared/widgets/custom_app_bar.dart`: Restored crisp `Code2Carbon` wordmark styling (`#0F172A` + `#10B981`, `w800`) paired with rounded `app_logo_512.png`, converted top-bar EcoBot and Profile/Sign-In actions into clean padded icon-only `IconButton`s (no button text), and migrated the Assessor Account sheet to `AppBottomSheet` + `AppCard` + `AppButton`.
- `lib/app/main_navigation_shell.dart`: Added guarded `220 ms` `FadeTransition` route pushes (`_pushScreen`, reduced-motion aware), unified workspace loading via `AppStateView.loading`, replaced inline `SnackBar` calls with `AppSnackBar.error`, modernized the Drawer header with `app_logo_512.png`, and replaced `10 px` drawer badges with `AppBadge` (`EcoBot Assistant [Q&A]`, `ESG Audit Readiness [Check]`).
- `lib/features/institutions/widgets/workspace_context_bar.dart`: Refined into a clean `52 px` two-line workspace bar showing building icon badge, institution name, active period/type (or `'Loading reporting periods...'`), role `AppBadge`, and dropdown chevron.
- `lib/features/institutions/widgets/workspace_switcher_sheet.dart`: Migrated to `AppBottomSheet`, `AppCard`, `AppBadge`, `AppDropdownField`, `AppDatePickerField`, `AppButton`, and `AppSnackBar`; shows `'Checking reporting periods...'` while loading or refreshing so `'No reporting period found yet'` only appears after a completed fetch.
- `test/design_system_test.dart`: Added `Screen 2 - CustomAppBar & WorkspaceSwitcherSheet render cleanly` widget test.

### Testing
- `flutter analyze`: **No issues found** (`51.2s`).
- `flutter test`: **86 / 86 passed** (`test/design_system_test.dart` 3/3 + all 83 existing tests).
- Final top-bar icon polish applied in `lib/shared/widgets/custom_app_bar.dart`: compact `34×34` circular `#2563EB` EcoBot button (white `Icons.auto_awesome_rounded`) and `34×34` transparent Profile/Sign-In circle (`1.3 px` `AppColors.textPrimary` border, dark person icon).

---

## [Screen 3] — Authentication (2026-12-09)

### Changed
- `lib/features/auth/widgets/auth_modal_sheet.dart`: Migrated modal sheet chrome to `AppBottomSheet` with unified drag handle, safe-area inset handling, and keyboard-aware scroll behavior.
- `lib/features/auth/screens/login_screen.dart` & `lib/features/auth/screens/register_screen.dart`: Updated standalone auth screens to `AppColors.lightBg` surfaces, clean `AppTheme` top app bars, `AppSpacing` responsive constraints, and `AppCard` form containers.
- `lib/features/auth/widgets/auth_form_content.dart`: Migrated all email, name, password, and recovery OTP inputs to `AppTextField`; unified status/error callouts via `_AuthStatusBanner` (`AppCard`), brand header emblem using rounded `assets/images/app_logo_512.png`, `AppButton.text` secondary actions, `AppSnackBar.success`, and flat `AppTheme`-styled `ElevatedButton.icon` submit actions across Sign In, Create Assessor Account, and Reset Password / Recovery OTP modes.
- `lib/features/auth/widgets/set_new_password_sheet.dart`: Migrated password update bottom sheet to `AppBottomSheet`, `AppTextField`, `AppCard` inline error banner, `AppSnackBar.success`, and flat `AppTheme` `ElevatedButton` (`Update Password`).
- `lib/shared/widgets/app_feedback.dart` & `lib/app/main_navigation_shell.dart`: Fixed transparent bottom-sheet regression by making `AppBottomSheet.build` paint an opaque `Material(color: AppColors.cardBg)` surface with `24 px` rounded top corners, crisp drag handle, hairline section dividers, `90%` viewport max height, and opening `AuthModalSheet` / `SetNewPasswordSheet` via `AppBottomSheet.show`.
- `test/design_system_test.dart`: Added `Screen 3 - AuthModalSheet switches modes cleanly on compact viewports` (`360×640` Sign In → Reset Password → Recovery OTP → Sign In → Create Assessor Account flow) plus opaque `Material` surface assertion.

### Testing
- `flutter analyze`: **No issues found** (`7.4s`).
- `flutter test`: **87 / 87 passed** (`test/auth_test.dart` 6/6, `test/design_system_test.dart` 4/4, and all 77 remaining tests).

---

## [Screen 4] — Institution Onboarding (2026-12-09)

### Changed
- `lib/app/theme/app_typography.dart` & `lib/app/theme/app_theme.dart`: Increased app-wide input readability (`inputField` `15 px`, `inputLabel` `15 px`, `inputHint` `14.5 px`, and `inputFloatingLabel` `17.5 px` so Flutter's `0.75x` floating transform renders at `~13.1 px` instead of shrinking below `10 px`), plus `WidgetStateTextStyle` state-aware colors (focused `AppColors.primaryDark`, error `AppColors.error`, filled `AppColors.textPrimary`).
- `lib/features/institutions/screens/institution_onboarding_screen.dart`: Restored the distinctive dark-green **Institution Workspace Setup** Title Hero Card (`AppColors.primaryDark` -> `AppColors.primary` gradient), paired with the clean open-canvas form layout below (no outer form container boxes), sleek segmented mode toggle (`Create Institution` / `Join with Invite`), and clearer prioritization (**Institution Details** `[REQUIRED]` -> **Initial Reporting Period** `[ACTIVE CYCLE]` -> **Campus Scale & Population** `[OPTIONAL]`).
- Improved mobile layout & form ergonomics: paired short fields via responsive `_buildResponsivePair` (`< 310 px` stacks vertically), moved `Contact Email` and `Total Campus Population` to full-width rows (eliminating the cramped 3-column row on small Android viewports).
- `test/design_system_test.dart`: Added `Screen 4 - InstitutionOnboardingScreen renders cleanly on compact viewports` (`360×640` viewport check across Create/Join tabs) plus app-wide floating label size assertion (`>= 17.0 px` pre-scale).

### Testing
- `flutter analyze`: **No issues found** (`40.6s`).
- `flutter test`: **88 / 88 passed** (`test/institution_test.dart` 5/5, `test/design_system_test.dart` 5/5, and all 78 remaining tests).

---

## [Screen 5] — Home Hub (2026-12-09)

### Changed
- `lib/features/home/widgets/home_section_header.dart`: Extracted shared section eyebrow + title + accent bar + description header reused by `AboutPillarsWidget`, `MethodologyTimelineWidget`, `CapabilitiesGridWidget`, and `GovernanceSecurityWidget`.
- `lib/features/home/widgets/hero_banner_widget.dart` & `eco_scene_graphic.dart`: Migrated **Explore Platform** / **Methodology** CTAs to `AppButton.primary` / `AppButton.outlined`, placed CTAs above the Lottie illustration so primary actions sit closer to the first fold, removed heavy `24 px` blur shadow & `.withOpacity` calls, and respected `MediaQuery.disableAnimationsOf(context)` on the Lottie scene.
- `lib/features/home/widgets/standards_grid_widget.dart`, `capabilities_grid_widget.dart`, & `stats_overview_widget.dart`: Replaced fixed `childAspectRatio` `GridView`s (which risked text clipping under larger Android font scales) with `IntrinsicHeight` paired card rows on `AppCard`, removed drop-shadow clutter, and lifted tiny `11 px` text to `12–12.5 px` (`AppTypography.bodySmall`).
- `lib/features/home/widgets/methodology_timeline_widget.dart`, `about_pillars_widget.dart`, `governance_security_widget.dart`, `footer_widget.dart`, & `lib/features/home/screens/home_screen.dart`: Migrated timeline rows & deep-dive panel to interactive `AppCard`s + `AppDurations.stateChange` with reduced-motion support, unified `Code2Carbon` footer branding (`#FFFFFF` / `#10B981`), updated footer email to `code2carbon@gmail.com` and campus location to `Pimpri Chinchwad College Of Engineering, Nigdi`, normalized section spacing (`AppSpacing.screenPadding` + `AppSpacing.lg` dividers), and constrained desktop/tablet max width (`720 px`).
- `test/design_system_test.dart`: Added `Screen 5 - HomeScreen renders cleanly & switches methodology steps` (`360×640` compact viewport check).

### Testing
- `flutter analyze`: **No issues found** (`7.6s`).
- `flutter test`: **89 / 89 passed** (`test/design_system_test.dart` 6/6, `test/widget_test.dart` 15/15, and all 68 remaining tests).

---

## [Screen 6] — Dashboard & ESG Readiness Sheet (2026-12-09)

### Changed
- `lib/features/dashboard/screens/dashboard_screen.dart` & `lib/app/main_navigation_shell.dart`: Streamlined the Carbon Intelligence Hub header, unified loading/empty/error/preview banners (`AppStateView.loading`, `AppStateView.empty`, `AppCard`, `AppButton.text`, `AppIconButton`), capped wide layout width (`720 px`), and switched ESG Readiness sheet launches to `AppBottomSheet.show`.
- `lib/features/dashboard/widgets/dashboard_kpi_grid.dart`: Refined the Net Carbon Footprint hero into a clean two-stop gradient (`AppColors.primaryDark` -> `AppColors.primary`) with `FittedBox` readout and zero drop shadow; replaced fixed-aspect `GridView.count` with `IntrinsicHeight` `2×2` rows on `AppCard` so YoY badges and labels never clip under larger font scales.
- `lib/features/dashboard/widgets/scope_donut_chart.dart`, `monthly_trend_chart.dart`, `emission_sources_breakdown.dart`, & `intensity_benchmark_card.dart`: Removed outer card wrappers so **Emissions by Scope**, **Monthly Emissions Trend**, **Emission Hotspots**, and **Intensity Benchmarks** render cleanly on the open `#F7F9F7` canvas separated by hairline `_DashboardSectionDivider`s (keeping cards only for the Net Carbon Footprint hero, KPI tiles, tappable Scope 1/2/3 legend pills, and Per-Capita / Spatial Density metric tiles), lifted `10–11 px` labels to `>= 11.5–12 px`, respected `MediaQuery.disableAnimationsOf(context)`, and adopted `AppButton.outlined` / `AppButton.primary`.
- `lib/features/dashboard/widgets/esg_audit_simulator_sheet.dart`: Migrated modal sheet chrome onto `AppBottomSheet` (`scrollable: false` + `Flexible(ListView)`), `AppDropdownField`, semantic `AppCard` checklist items, `AppBadge`, and `AppButton.primary`, with `Expanded`/`Flexible` guards eliminating compact-viewport overflow.
- `test/design_system_test.dart`: Added `Screen 6 - DashboardScreen & ESG Readiness Sheet render on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`17.0s`).
- `flutter test`: **90 / 90 passed** (`test/dashboard_test.dart` 3/3, `test/phase11_real_truth_test.dart` 4/4, `test/design_system_test.dart` 7/7, and all 76 remaining tests).

---

## [Data-Sync Stability Fix] — Net Emissions Fluctuation & Snapshot Sync (2026-12-09)

### Fixed
- **Root-cause fix for Net CO₂e jumping up/down mid-load or when clicking tabs:**
  - `lib/app/main_navigation_shell.dart`: Fixed missed post-splash workspace sync — `SplashScreen` already initializes `WorkspaceProvider` before `MainNavigationShell` mounts, so `_workspaceProvider.syncWithAuth` returned early without firing `_onWorkspaceUpdated`, leaving all 8 category providers (`Vehicle`..`Waste`), `CalculationSnapshotProvider`, and `DashboardProvider` empty (showing only the `8.08 tCO₂e` student paper baseline until each Calculator tab was clicked manually). `MainNavigationShell.initState` and `_initSessionAndWorkspace` now trigger `_onWorkspaceUpdated()` immediately whenever `hasActiveWorkspace` is true.
  - `lib/features/dashboard/screens/dashboard_screen.dart`, `lib/features/calculator/widgets/docked_summary_bar.dart`, & `lib/features/calculator/widgets/final_summary_tab.dart`: Removed the `data.isEmpty` gate from Dashboard's initial spinner (which skipped loading whenever student paper baseline `> 0`) and added clean initial-sync loading states in `DockedSummaryBar` (`Syncing...`) and `FinalSummaryTab` so `8.08 tCO₂e` never flashes before DB data arrives.
  - `lib/features/institutions/providers/workspace_provider.dart` & all 8 category providers (`vehicle`, `energy`, `generator`, `lpg`, `paper`, `solar`, `tree`, `waste`): Added `_isLoading` early-return guards in `syncWithWorkspace` / `syncWithAuth` and `targetInst`/`targetPeriod` verification before committing async fetch results, eliminating overlapping resets that wiped `_items` while Supabase queries were still in flight.
  - `lib/features/calculator/providers/calculation_snapshot_provider.dart` & `lib/features/dashboard/providers/dashboard_provider.dart`: Added `areCategoriesReady`, `stableLiveOrSavedSnapshot`, and `DashboardProvider.updateCachedSnapshot` so Dashboard, Docked Summary Bar, Final Summary, and ESG Readiness hold the persisted snapshot steadily until all readable categories finish fetching instead of fluctuating between offsets-first (low/negative) and emissions (high).
  - Automatic debounced DB sync (`scheduleAutoSync`): Creating, updating, or deleting any activity row—or toggling the Student Paper Baseline—now automatically recomputes and persists `calculation_snapshots` in Supabase and refreshes Dashboard's snapshot cache.
- `test/emission_calculation_test.dart`: Verified `areCategoriesReady` and `scheduleAutoSync` guards (`hasLoaded == false` when uninitialized).

### Testing
- `flutter analyze`: **No issues found** (`67.2s`).
- `flutter test`: **90 / 90 passed** (`All tests passed!`).

---

## [Screen 7] — Calculator Shell, Docked Summary Bar & Institution Profile (2026-12-09)

### Changed
- `lib/features/calculator/screens/calculator_screen.dart`: Migrated the horizontal category selector strip onto ink-enabled `AppColors.primary` active / `AppColors.surfaceSubtle` inactive pills with reduced-motion scroll handling, standardized read-only access banner & `_RestrictedModuleCard` with `AppCard` + `AppTypography`, and constrained wide viewports to `720 px`.
- `lib/features/calculator/widgets/docked_summary_bar.dart`: Replaced `GoogleFonts` inline styles, `10 px` mini tags, drop shadow, and black button with a compact 2-line left summary (`Net: X.XX tCO₂e` above a single inline `Gross X.XXt · -X.XXt offset` `Text.rich` inside `FittedBox`), `AppIconButton` export, clean `AppColors.borderSubtle` divider, and compact `AppColors.primary` **View Summary** button.
- `lib/features/calculator/widgets/institution_profile_card.dart`: Removed nested outer containers around Cloud read/edit profile views and replaced custom `_inputDeco` (`11.5 px` floating label) with `AppTextField`, `AppDropdownField`, `AppBadge`, `AppCard` metric tiles, responsive 2-col input pairs, `AppButton` actions, `AppBottomSheet.show` switcher launch, `AppSnackBar` feedback, and upgraded `_FileUploadTile` upload cards showing real image thumbnail previews (`Image.memory` immediately on selection + cached signed-URL `Image.network` for saved cloud images), PDF badges, green checkmark corner indicator, explicit `'Uploaded'` label, and clean top-right circular remove (`✕`) button (`_SectionLabel` overflow-guarded with `Flexible`).
- `test/design_system_test.dart`: Added `Screen 7 - CalculatorScreen, DockedSummaryBar & InstitutionProfileCard render cleanly on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`7.5s`).
- `flutter test`: **91 / 91 passed** (`All tests passed!`).

---

## [Screen 8a] — Vehicle Emissions Ledger & Shared Ledger Record Cards (2026-12-09)

### Changed
- `lib/features/calculator/widgets/ledger_shared_widgets.dart`: Introduced `LedgerRecordCard` (backed by `AppCard` so each activity record is visually separated on `#FFFFFF` against `#F7F9F7`), `LedgerRecordHeaderRow` (single-line centered badges + compact `34×34` Edit/Delete icon pills separated cleanly by a hairline divider), `LedgerHeader`, and `LedgerNoticeBanner`; modernized `LedgerSummaryPill`, `LedgerCalcBadge`, `LedgerEmptyState`, `LedgerAddMoreButton`, `LedgerCardDivider` (`12 px` vertical spacing), and `buildLedgerInputDeco` (`17.5 px` readable floating label) onto `AppColors`, `AppSpacing`, and `AppTypography` (`>= 11.5 px`).
- `lib/features/calculator/widgets/vehicle_ledger_widget.dart`: Wrapped every persisted and guest-preview vehicle entry in `LedgerRecordCard` + `LedgerRecordHeaderRow` with a highlighted right-aligned `tCO₂e/mo` emission spotlight & clean single-line formula caption, migrated badges/actions/dialogs/snackbars to `AppBadge` (`#1 · Scope 1` amber / `Scope 3` blue + `MMM yyyy` green), `AppConfirmDialog`, `AppBottomSheet`, `AppSnackBar`, and `AppStateView`, and rebuilt `_VehicleActivityFormSheet` & `_LegacyVehicleCard` with responsive 2-column rows (`_ResponsivePair`), `AppDropdownField`, `AppTextField`, and `AppButton.primary`.
- `test/design_system_test.dart`: Added `Screen 8a - VehicleLedgerWidget separates records inside LedgerRecordCard on compact viewports` (`360×640`, including sub-pixel Y-alignment assertion across badges and Edit/Delete icons).

### Testing
- `flutter analyze`: **No issues found** (`34.4s`).
- `flutter test`: **92 / 92 passed** (`All tests passed!`).

---

## [Screen 8b] — Electricity & Energy Emissions Ledger (2026-12-09)

### Changed
- `lib/features/calculator/widgets/energy_ledger_widget.dart`: Migrated header, summary, and notice/error banners onto `LedgerHeader` (`AppColors.scope2`), `LedgerSummaryPill`, `LedgerNoticeBanner`, and `AppStateView.loading`; wrapped all persisted and guest-preview meters in distinct `LedgerRecordCard` + `LedgerRecordHeaderRow` containers (`12 px` gap) with right-aligned `tCO₂e/mo` emission figures, single-line `Calc:` breakdowns, and preserved `RecordAttachmentsButton` bill uploads; migrated `_EnergyActivityFormSheet`, delete confirmation, and feedback onto `AppBottomSheet`, `AppDropdownField`, `AppTextField`, `AppButton.primary`, `AppConfirmDialog`, and `AppSnackBar`.
- `test/design_system_test.dart`: Added `Screen 8b - EnergyLedgerWidget separates meters inside LedgerRecordCard on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`20.3s`).
- `flutter test`: **93 / 93 passed** (`All tests passed!`).

---

## [Screen 8c] — Diesel Generators Emissions Ledger (2026-12-09)

### Changed
- `lib/features/calculator/widgets/generator_ledger_widget.dart`: Migrated header, summary, and notice/error banners onto `LedgerHeader` (`AppColors.scope1`), `LedgerSummaryPill`, `LedgerNoticeBanner`, and `AppStateView.loading`; wrapped all persisted and guest-preview generator entries in distinct `LedgerRecordCard` + `LedgerRecordHeaderRow` containers (`12 px` gap) with right-aligned `tCO₂e/mo` Scope 1 spotlight, single-line `Calc:` breakdown, and preserved `RecordAttachmentsButton` fuel slip attachments; migrated `_GeneratorActivityFormSheet`, delete confirmation, and feedback onto `AppBottomSheet`, `AppTextField`, `AppDropdownField`, `AppButton.primary`, `AppConfirmDialog`, and `AppSnackBar`.
- `test/design_system_test.dart`: Added `Screen 8c - GeneratorLedgerWidget separates generators inside LedgerRecordCard on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`33.4s`).
- `flutter test`: **94 / 94 passed** (`All tests passed!`).

---

## [Screen 8d] — LPG Dining & Mess Emissions Ledger (2026-12-09)

### Changed
- `lib/features/calculator/widgets/lpg_ledger_widget.dart`: Migrated header, summary, and notice/error banners onto `LedgerHeader` (`AppColors.scope1`), `LedgerSummaryPill`, `LedgerNoticeBanner`, and `AppStateView.loading`; wrapped all persisted and guest-preview kitchen facilities in distinct `LedgerRecordCard` + `LedgerRecordHeaderRow` containers (`12 px` gap) with right-aligned `tCO₂e/mo` Scope 1 emission figures and single-line `Calc:` breakdowns; migrated `_LpgActivityFormSheet`, delete confirmation, and feedback onto `AppBottomSheet`, `AppDropdownField`, `AppTextField`, responsive 2-column numeric pairs, `AppButton.primary`, `AppConfirmDialog`, and `AppSnackBar`.
- `test/design_system_test.dart`: Added `Screen 8d - LpgLedgerWidget separates facilities inside LedgerRecordCard on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`29.7s`).
- `flutter test`: **95 / 95 passed** (`All tests passed!`).

---

## [Screen 8e] — Paper & Headcount Emissions Ledger (2026-12-10)

### Changed
- `lib/features/calculator/widgets/paper_ledger_widget.dart`: Migrated header, summary, and notice/error banners onto `LedgerHeader` (`AppColors.scope3`), `LedgerSummaryPill`, `LedgerNoticeBanner`, and `AppStateView.loading`; standardized Student Headcount Sync onto `AppCard` + `AppBadge` (`_BaselineMetricRow` with `Expanded` labels to prevent `360 px` compact viewport overflow); wrapped all persisted and guest-preview department paper entries in distinct `LedgerRecordCard` + `LedgerRecordHeaderRow` containers (`12 px` gap) with right-aligned `tCO₂e/mo` Scope 3 emission figures and single-line `Calc:` captions; migrated `_PaperActivityFormSheet`, delete confirmation, and feedback onto `AppBottomSheet`, `AppTextField`, `AppDropdownField`, responsive 2-column ream inputs, `AppButton.primary`, `AppConfirmDialog`, and `AppSnackBar`.
- `test/design_system_test.dart`: Added `Screen 8e - PaperLedgerWidget separates departments inside LedgerRecordCard on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`40.2s`).
- `flutter test`: **96 / 96 passed** (`All tests passed!`).

---

## [Screen 8f] — Solar PV Clean Offsets Ledger (2026-12-10)

### Changed
- `lib/features/calculator/widgets/solar_offset_widget.dart`: Migrated header, summary, and notice/error banners onto `LedgerHeader` (`AppColors.offset`), `LedgerSummaryPill`, `LedgerNoticeBanner`, and `AppStateView.loading`; wrapped all persisted and guest-preview solar arrays in distinct `LedgerRecordCard` + `LedgerRecordHeaderRow` containers (`12 px` gap) with right-aligned `-tCO₂e/mo` offset figures and single-line `Calc:` captions; migrated `_SolarActivityFormSheet`, delete confirmation, and feedback onto `AppBottomSheet`, `AppTextField`, `AppDropdownField`, responsive 2-column numeric pairs, `AppButton.primary`, `AppConfirmDialog`, and `AppSnackBar`.
- `test/design_system_test.dart`: Added `Screen 8f - SolarOffsetWidget separates arrays inside LedgerRecordCard on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`35.7s`).
- `flutter test`: **97 / 97 passed** (`All tests passed!`).

---

## [Screen 8g] — Native Tree Carbon Sinks Ledger (2026-12-10)

### Changed
- `lib/features/calculator/widgets/tree_offset_widget.dart`: Migrated header, summary, and notice/error banners onto `LedgerHeader` (`AppColors.offset`), `LedgerSummaryPill`, `LedgerNoticeBanner`, and `AppStateView.loading`; wrapped all persisted and guest-preview tree groves in distinct `LedgerRecordCard` + `LedgerRecordHeaderRow` containers (`12 px` gap) with right-aligned `-tCO₂e/yr` sequestration figures and single-line `Calc:` captions; migrated `_TreeActivityFormSheet`, delete confirmation, and feedback onto `AppBottomSheet`, `AppDropdownField`, `AppTextField`, responsive 2-column custom species pairs, `AppButton.primary`, `AppConfirmDialog`, and `AppSnackBar`.
- `test/design_system_test.dart`: Added `Screen 8g - TreeOffsetWidget separates groves inside LedgerRecordCard on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`27.6s`).
- `flutter test`: **98 / 98 passed** (`All tests passed!`).

---

## [Screen 8h] — Waste Recycling Offsets & Evidence Attachments Sheet (2026-12-10)

### Changed
- `lib/features/calculator/widgets/waste_offset_widget.dart`: Migrated header, summary, and notice/error banners onto `LedgerHeader` (`AppColors.offset`), `LedgerSummaryPill`, `LedgerNoticeBanner`, and `AppStateView.loading`; wrapped all persisted and guest-preview waste streams in distinct `LedgerRecordCard` + `LedgerRecordHeaderRow` containers (`12 px` gap) with right-aligned `-tCO₂e/mo` emission savings and single-line `Calc:` captions; migrated `_WasteActivityFormSheet`, delete confirmation, and feedback onto `AppBottomSheet`, `AppDropdownField`, `AppTextField`, `AppButton.primary`, `AppConfirmDialog`, and `AppSnackBar`.
- `lib/features/attachments/widgets/record_attachments_sheet.dart`: Migrated `RecordAttachmentsButton` onto `AppColors` (`primaryLight` / `surfaceSubtle`) and `AppTypography.meta` (`11.5 px`) opening via `AppBottomSheet.show`; rebuilt `RecordAttachmentsSheet` on `AppBottomSheet`, `AppCard` error/empty banners, clean file type icon containers, `AppIconButton` preview/delete actions, `AppButton.primary`, and `AppSnackBar`.
- `test/design_system_test.dart`: Added `Screen 8h - WasteOffsetWidget & RecordAttachmentsSheet render cleanly on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`21.7s`).
- `flutter test`: **99 / 99 passed** (`All tests passed!`).

---

## [Screen 9] — Final Calculation Summary (2026-12-10)

### Changed
- `lib/features/calculator/widgets/final_summary_tab.dart`: Kept the `AppColors.heroGreenGradient` Net Carbon Footprint hero card (`FittedBox` net figure + `Expanded`/`Flexible` header & footer stats, `>= 11.5 px` text) and two crisp `AppCard` Benchmarking Indicator tiles (`_IntensityTile`), while removing redundant stacked outer card boxes from Inventory Scope Breakdown, Category Totals, Verified Calculation Snapshot, and Accredited Multi-Page PDF sections onto open `#F7F9F7` sections with hairline `AppColors.borderDivider` dividers; standardized scope colors (`AppColors.scope1`/`scope2`/`scope3`/`offset`), `AppStateView.loading`, semantic snapshot notice `AppCard`, `AppSwitchTile` (fixing the green-on-green `activeThumbColor` override so the white thumb contrasts cleanly against the green track), `AppButton.secondary` / `AppButton.primary` / `AppButton.outlined`, and `AppSnackBar`.
- `lib/app/theme/app_theme.dart`: Resolved `switchTheme.trackOutlineColor` to `Colors.transparent` when selected (`AppColors.borderSubtle` only when OFF).
- `test/design_system_test.dart`: Added `Screen 9 - FinalSummaryTab renders cleanly on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`6.0s`).
- `flutter test`: **100 / 100 passed** (`All tests passed!`).

---

## [Screen 10] — Net-Zero Planner (2026-12-10)

### Changed
- `lib/features/planner/screens/net_zero_planner_screen.dart`: Standardized spacing with `AppSpacing.screenPadding`, constrained wide layouts to `720 px`, replaced inline baseline container with semantic `AppBadge`, added hairline section dividers, and guarded `Select Mitigation Initiatives` + `AppButton.text` (`All` / `Clear`) row against narrow viewport overflow.
- `lib/features/planner/widgets/forecast_kpi_row.dart`: Migrated `_KpiCard` onto `AppCard` with `>= 11.5 px` `AppTypography.meta` labels/units and `AppColors` emphasis (`childAspectRatio: 1.42`).
- `lib/features/planner/widgets/trajectory_chart_widget.dart`: Removed the redundant `24 px`-radius outer white box so the 10-year trajectory sits cleanly on `#F7F9F7`, standardized empty/net-negative placeholder onto `AppCard`, increased axis/tooltip/legend text to `>= 11.5 px` (`AppTypography.meta`), and fixed dashed vs. solid `_LegendItem` indicators matching the plotted BAU & decarbonization lines.
- `lib/features/planner/widgets/initiative_card.dart`: Standardized selectable card corners to `AppRadius.lg` (`16 px`), removed drop shadow in favor of crisp selected border + subtle primary tint, honored `MediaQuery.disableAnimationsOf(context)` (`AppDurations.feedback`), upgraded scope badge & `_MetaItem` metrics to `>= 11.5 px`, and wrapped bottom metrics in `Expanded`.
- `test/design_system_test.dart`: Added `Screen 10 - NetZeroPlannerScreen, TrajectoryChart & InitiativeCard render cleanly on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`5.3s`).
- `flutter test`: **101 / 101 passed** (`All tests passed!`).

---

## [Screen 11] — Reports & History (2026-12-10)

### Changed
- `lib/features/reports/screens/pdf_preview_screen.dart`: Migrated AppBar onto flat `AppTheme` styling (`elevation: 0`, `1 px` `AppColors.borderSubtle` bottom divider, `AppTypography.titleMedium`, `AppIconButton`), replaced error/success banners with semantic `AppCard`s (`AppButton.text` **View History**), replaced finalization confirmation dialog with `AppConfirmDialog`, and migrated the bottom bar onto `AppButton.outlined` (**Save Draft**) + `AppButton.primary` (**Finalize Report**).
- `lib/features/reports/screens/report_history_screen.dart`: Migrated AppBar (`Audit Report Archive`), FAB (`Generate Report` at `AppRadius.md`), signed-out/loading/error/empty states onto `AppStateView`, archived report items onto `AppCard` + `AppBadge` (`vN`, `FINALIZED`/`DRAFT`) with `>= 11.5 px` typography and responsive compact-width action wrapping (`Open PDF`, `Finalize`, `Delete Draft`), `AppConfirmDialog`, and `AppSnackBar`.
- `test/design_system_test.dart`: Added `Screen 11 - PdfPreviewScreen & ReportHistoryScreen render cleanly on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`8.0s`).
- `flutter test`: **102 / 102 passed** (`All tests passed!`).

---

## [Screen 12] — EcoBot Assistant (2026-12-10)

### Changed
- `lib/app/main_navigation_shell.dart`: Added `useSafeArea: true` to `_showEcoBotModal()` so the EcoBot bottom sheet clears the Android status bar smoothly when the keyboard opens.
- `lib/features/chatbot/widgets/ecobot_chat_drawer.dart`: Eliminated Android keyboard rise stutter by isolating `MediaQuery.viewInsetsOf(context).bottom` into a single leaf `_KeyboardInsetSpacer` widget (avoiding per-frame chip/bubble/font rebuilds during IME animation) + adding `FocusNode` scroll-to-bottom on focus; upgraded the chat thread onto `#F7F9F7` with white card-style assistant bubbles, structured bold bullet formatting (`_FormattedBotResponse`), subtle timestamps, modern pill-shaped `_ChatComposer`, `AppRadius.xl` corners, `#2563EB` AI header with online status dot, vector quick-prompt chips, and `dispose()` cleanup.
- `test/design_system_test.dart`: Added `Screen 12 - EcoBotChatDrawer renders cleanly, answers prompts & clears on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`5.3s`).
- `flutter test`: **103 / 103 passed** (`All tests passed!`).

---

## [Screen 13] — Team & Permissions (2026-12-10)

### Changed
- `lib/features/members/screens/team_management_screen.dart`: Migrated AppBar & TabBar onto clean hairline `AppColors.cardBg` styling (`AppTypography.titleMedium`, `AppIconButton` refresh, zero-divider indicator polish); added `Workspace Required`, loading, error-with-retry, empty, and admin-access `AppStateView` views; upgraded member and invitation rows onto `AppCard` with `Wrap`-safe `AppBadge` role (`OWNER`, `ADMIN`, `EDITOR`, `VIEWER`), status (`INACTIVE`, `PENDING`, `ACCEPTED`, `REVOKED`), `PopupMenuButton` with icons, `AppConfirmDialog` for member status toggling and invitation revocation, `AppBottomSheet` `_RoleChoiceCard` selector replacing legacy `SimpleDialog`, and `AppSnackBar` feedback.
- `lib/features/members/widgets/invite_staff_dialog.dart`: Migrated onto `AppBottomSheet`, `AppTextField`, `AppDropdownField`, `AppButton.primary` / `AppButton.outlined`, semantic `AppColors.error` alert banner, `_CreatedTokenCard` (`AppCard` + monospace selectable box), and `AppSnackBar.success` copy confirmation while keeping full direct-mount widget test compatibility.
- `lib/features/members/widgets/member_permissions_sheet.dart`: Aligned sheet chrome to `AppRadius.xl` + `AppColors.cardBg` + `SafeArea`, uncrowded the header (`Module Permissions` + `AppIconButton` close cleanly above `Reset Defaults` `AppButton.text` so narrow `360 px` viewports never squeeze), added owner/read-only notice banner & `Owner Only` badge, wrapped `AppStateView.loading` cleanly, upgraded `_PermChip` borders/typography (`AppTypography.meta`), and used `AppButton.primary` + `AppSnackBar`.
- `test/design_system_test.dart`: Added `Screen 13 - TeamManagementScreen, InviteStaffDialog & MemberPermissionsSheet render cleanly on compact viewports` (`360×640`).

### Testing
- `flutter analyze`: **No issues found** (`12.5s`).
- `flutter test`: **104 / 104 passed** (`All tests passed!`).


