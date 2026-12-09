# CarbonTrack — UI/UX Modernization Audit

**Audit Date:** 2026-12-09  
**Scope:** Complete Flutter UI/UX audit across `lib/`, `assets/`, `pubspec.yaml`, and `android/app/src/main/res/`.

## Baseline Findings (Pre-Modernization)
1. **Color & Contrast:** Primary green (`#10B981`) yielded ~2.5:1 contrast on white surfaces, causing screens to alternate inconsistently between `#10B981`, `#065F46`, `#047857`, and `#0F172A`.
2. **Typography & Sizing:** `120` inline `GoogleFonts.inter(...)` calls across feature widgets instead of `Theme.of(context).textTheme`; `44` UI occurrences of tiny fonts `< 11 px` (`9.5 px`–`10.5 px`).
3. **Duplicated UI Primitives:** Only `custom_app_bar.dart` and `ledger_shared_widgets.dart` existed as shared widgets. `20` ad-hoc `showModalBottomSheet` calls and `82` inline `SnackBar` calls repeated padding, border radii (`8`–`28 px`), and shadow definitions (`33` `BoxShadow` layers).
4. **Icons & Assets:** `font_awesome_flutter` and `flutter_boxicons` sit unused in `pubspec.yaml` while `EcoBotChatDrawer` uses emojis (`👋`, `🌿`, etc.). Brand assets (`app_logo.png`, `app_logo_512.png`) existed in `assets/images/` but were bypassed on Splash & AppBar. `~857 KB` of Lottie JSON assets existed (`bicycles_wind_turbines.json` continuous on Home; two unused).
5. **Startup & Splash:** `main.dart` blocked on `SupabaseService.initialize()` before `runApp()` while Android showed a blank white `LaunchTheme` (`launch_logo.png` existed in `drawable/` but was commented out; `values-night/styles.xml` used `Theme.Black.NoTitleBar`). `SplashScreen` used an artificial `2400 ms` `Timer`, repeating pulse animation, and fake milestone text.
6. **Navigation & Performance:** `IndexedStack` eagerly mounts all 4 root tabs on open, while wide `Listenable.merge` wrappers rebuild large scroll trees.

