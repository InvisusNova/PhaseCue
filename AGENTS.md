---
description: PhaseCue workspace standards for English-first localized copy, dual Dark/Light adaptive UI parity, and responsive design.
---

# PhaseCue Project Rules (Always Active)

## 1. English-First UI & Localization Toggle Integrity
- Author **every** application string, label, button, tooltip, dialog, snackbar, placeholder, controller default, status/resource text, and code/UI artifact **A-to-Z in English** (`en`) by default.
- **Never** write Hindi text directly into UI widgets, state defaults, error handlers, or dialogs—even if the user conversation is in Hindi—unless the user explicitly instructs you to translate specific copy into Hindi.
- Never alter any user-visible string outside `AppLocalizations` (`l10n.tr(...)`); add every new key to **both** `stringsEn` (primary) and `stringsHi` (translation) so the 1-click Language Toggle works 100% end-to-end.
- Fresh installations must always default to English (`localeCode: 'en'`), Dark theme (`themePreference: 'dark'`), and an empty real SQLite database.

## 2. Premium Adaptive Dark & Light Mode Standard
- Every UI addition or update must look **premium, high-contrast, and industry-standard in both Dark Mode and Light Mode** (including `ThemeMode.system`).
- Always use adaptive semantic theme tokens (`context.pcSurface`, `context.pcCard`, `context.pcElevated`, `context.pcBorder`, `context.pcTextPrimary`, `context.pcTextSecondary`, `Theme.of(context)`) instead of raw dark-only colors (`#080D20`, `#101936`), `Colors.white`, or `Colors.black`.
- Ensure text on solid gradient buttons/badges uses crisp foreground contrast (`AppColors.white`), while surface/card text, borders, shadows, chart legends, banners, and PDF/preview containers adapt cleanly to light (`#F6F7FB` / `#FFFFFF`) and dark (`#080D20` / `#101936`) surfaces.

## 3. Responsive Multi-Device Standard
- All screens, dialogs, grids, and forms must remain overflow-free and balanced from `320dp` phones (`1.3x` text scaling) and landscape viewports through tablets (`NavigationRail`) and desktops (`Sidebar`) using `ResponsiveLayout`, `ResponsiveCenterBox`, `ResponsiveFieldPair`, and `AdaptiveIntrinsicGrid`.

## 4. Full Impact & Architecture Analysis Before Any Update
- Before implementing any new feature, modification, or bug fix, **never edit blindly**. Always inspect the workspace structure (`lib/`, `test/`, native `android/`/`ios/`/`windows/`/`macos/`/`linux/` runners where relevant) and trace every connected layer end-to-end:
  - Data models & SQLite schema / `onUpgrade` migrations
  - `PhaseCueRepository` & `PhaseCueStore` state flows
  - Existing services, UI screens, shared widgets, and platform integrations
  - Both `stringsEn` + `stringsHi`, Dark + Light themes, and responsive layouts
  - Existing automated tests (`test/`) and verification suites
- Map all affected call sites and existing reusable helpers first (without wasting context loading completely unrelated binary/generated files), plan the clean integration so zero existing features break, then implement and verify with `flutter analyze --no-fatal-infos` and `flutter test`.

## 5. Cross-Platform Parity (Android, iOS, Windows, macOS, Linux)
- Implement all core features and UI in shared cross-platform `lib/` code so **all 5 target platforms** receive every feature together, with safe `Platform.*` guards and documented graceful fallbacks where an OS differs (e.g., Desktop Widget Board vs Android/iOS home widgets, Linux D-Bus/external PDF handling).
- Whenever a change requires native capabilities (widgets, notifications, permissions, deep links, file handling, icons, signing/build config), update **every** relevant native project (`android/`, `ios/`, `windows/`, `macos/`, `linux/`) together—never update only a single OS silently.
- After UI/code updates, keep compiled deliverables built on this host (**Windows** `.exe` + installer and **Android** `.apk`) in sync or state clearly which compiled binaries need rebuilding.


