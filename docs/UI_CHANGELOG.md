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

