# CarbonTrack — Centralized Design System

**Version:** 1.0  
**Implementation:** `lib/app/theme/` (`app_colors.dart`, `app_typography.dart`, `app_spacing.dart`, `app_theme.dart`) + `lib/shared/widgets/design_system.dart`

---

## 1. Color Tokens (`AppColors`)
| Token | Hex | Purpose |
| --- | --- | --- |
| `primary` | `#176B45` | Primary brand actions, active indicators |
| `primaryDark` | `#115237` | High-contrast emphasis & pressed states |
| `primaryLight` | `#EAF5EE` | Tinted badge/banner/indicator backgrounds |
| `lightBg` | `#F7F9F7` | App scaffold & Android launch background |
| `cardBg` | `#FFFFFF` | Primary elevated/bordered surfaces |
| `surfaceSubtle` | `#EEF3EF` | Secondary chips, progress tracks, neutral containers |
| `textPrimary` | `#17231D` | Headings, primary data values, input ink |
| `textSecondary` | `#69766E` | Supporting text, captions, unselected nav labels |
| `textMuted` | `#7D8A82` | Metadata & placeholders |
| `borderSubtle` | `#E5EBE6` | Hairline `1 px` card/input/sheet borders |
| `success` / `warning` / `error` / `info` | `#21865B` / `#D99A35` / `#D9534F` / `#3979B9` | Semantic feedback & banners |
| `scope1` / `scope2` / `scope3` / `offset` | `#C85A17` / `#3979B9` / `#6B53A6` / `#21865B` | GHG Protocol charts & ledgers |

---

## 2. Typography (`AppTypography` — `Inter`)
- **Display:** `30 px` (`w700`, `1.2`)
- **Screen Title (`displayMedium`):** `24 px` (`w700`, `1.25`)
- **Section Heading (`displaySmall`):** `18 px` (`w600`, `1.3`)
- **Card Heading (`titleMedium`):** `16 px` (`w600`, `1.35`)
- **Body Primary / Secondary (`bodyLarge` / `bodyMedium`):** `15 px` / `14 px` (`w400`, `1.45`)
- **Supporting (`bodySmall`):** `12.5 px` (`w400`, `1.4`)
- **Metadata (`meta`):** `11.5 px` (`w500`, `1.3`) — strictly `>= 11.5 px`

---

## 3. Spacing, Radius & Motion (`AppSpacing`, `AppRadius`, `AppDurations`)
- **Spacing Scale:** `4, 8, 12, 16, 20, 24, 32` (`xxs` → `xxl`)
- **Radii:** `8 px` badges/chips · `12 px` buttons/inputs · `16 px` cards · `24 px` bottom sheets
- **Transitions:** Feedback `150 ms` · Screen transition `220 ms` · Bottom sheet `250 ms` · State change `260 ms`

---

## 4. Shared Component Library (`lib/shared/widgets/design_system.dart`)
- **Buttons (`app_buttons.dart`):** `AppButton` (`primary`, `secondary`, `outlined`, `text`, `destructive`, `isLoading`, `48 px` height), `AppIconButton` (`44 px` min target)
- **Inputs & Controls (`app_inputs.dart`):** `AppTextField`, `AppSearchField`, `AppDropdownField<T>`, `AppDatePickerField`, `AppSwitchTile`, `AppCheckboxTile`, `AppRadioTile<T>`
- **Cards & Headings (`app_cards.dart`):** `AppCard`, `AppSummaryCard`, `AppSectionHeader`, `AppScreenHeader`
- **Feedback & Overlays (`app_feedback.dart`):** `AppBadge`, `AppStateView` (`loading` / `empty` / `error`), `AppConfirmDialog`, `AppBottomSheet`, `AppSnackBar`
- **Ledger Shared Components (`features/calculator/widgets/ledger_shared_widgets.dart`):** `LedgerRecordCard` (distinct `AppCard` per individual record with `12 px` vertical separation), `LedgerRecordHeaderRow` (single-line centered badges + compact Edit/Delete pills + divider), `LedgerHeader`, `LedgerNoticeBanner`, `LedgerSummaryPill`, `LedgerCalcBadge`, `LedgerEmptyState`, `LedgerAddMoreButton`

