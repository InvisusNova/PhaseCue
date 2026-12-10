# PhaseCue — Quality Assurance & Test Report

## 1. Environment & Platform Verification Summary

| Platform | Source / Native Project | Build & Verification Status on This Host |
| --- | --- | --- |
| **Android** | `android/` + 4 native Kotlin `AppWidgetProvider`s (`PhaseCueWidgets.kt`) + XML layouts + notification receivers | **Built & Hardware-Verified**: `build/app/outputs/flutter-apk/app-release.apk` (`72,410,181` bytes / `69.1 MB`, including localized home-screen Calendar widget strings, widget row/exam deep-linking, exact alarm scheduling with fallback, notification tap deep-linking, and post-restore reminder rescheduling) built cleanly via Flutter 3.50.1 / AGP 9.3.1 / Android SDK 37 (`555.7s`), installed, and cold-launched on a physical Android 11 device (`vivo 1906`, `com.phasecue.phasecue/.MainActivity`) with zero runtime errors. |
| **iOS** | `ios/` + Swift `WidgetKit` extension (`ios/PhaseCueWidgets/PhaseCueWidgets.swift`) + App Group entitlements (`group.com.phasecue.widgets`) | **Source Delivered** (iOS `.ipa` compilation requires a macOS host with Xcode; `PhaseCueWidgets.swift` renders Next Exam, Top 5, and Stage Progress with `phasecue://` widget URL; see `docs/BUILD_AND_INSTALL.md`). |
| **Windows** | `windows/` C++ runner (`PhaseCue` window, single-instance mutex, multi-size `app_icon.ico`), `windows/installer/phasecue_setup.iss` & custom `windows/installer/branding/wizard_*_light.png` | **Built & Verified cleanly**: Portable bundle `build/windows/x64/runner/Release/phasecue.exe` (`115,712` bytes; `data/app.so` `11,748,312` bytes, `144.0s`, single-instance Win32 mutex + `PdfView` Windows PDF viewer fix) and branded Light-mode single-file Windows Setup Installer `build/windows/installer/PhaseCue-Setup-1.0.0.exe` (`15,953,508` bytes / `15.2 MB`, `WizardStyle=modern`, Start Menu/Desktop `AppUserModelID`, `RaiseWindowToFront` Z-order activation, VC++ 2026 `Microsoft.VC145.CRT` DLLs) compiled cleanly via Visual Studio Community 2026 (`18.12.1`) + Inno Setup `6.7.3` (`24.500s`, `exit code 0`). |
| **macOS** | `macos/` runner (`Release.entitlements` + `DebugProfile.entitlements` with sandbox file access & client network permissions) + `AppIcon.appiconset` | **Source Delivered** (macOS `.app` compilation requires a macOS host with Xcode). |
| **Linux** | `linux/` GTK runner + `linux/assets/phasecue_icon.png` | **Source Delivered** (Linux ELF compilation requires a Linux GTK3 build environment). |

---

## 2. Automated Test Coverage (`flutter test`)

All automated tests execute against real SQLite databases (`sqflite_common_ffi` + `DatabaseHelper`) and real Flutter widget trees:

### `test/core_domain_test.dart`
1. **Localization Parity & Completeness**: Verifies 100% key parity and non-empty translations across `stringsEn` and `stringsHi`.
2. **Countdown Engine Accuracy**: Validates calendar day counts, `days:hours:minutes:seconds`, calendar `months + days`, same-day (`Today`), and past-date handling.
3. **URL Validator & Provider Detection**: Validates `https`/`http`, rejects `javascript:` / `file:` / empty URLs, detects Google Drive/Docs/Sheets/Forms/`.gov.in`/Direct PDF, and verifies Drive file ID extraction and direct download URL resolution.
4. **Empty First-Launch State**: Verifies fresh SQLite DB starts with `0` exams, `0` stages, `0` resources, `0` documents, `0` reminders, `0` notes, `0` results, English (`en`) default, and Dark (`dark`) theme default.
5. **Exam CRUD, Multi-Stage Reordering, Date History & Cascade Delete**: Verifies saving exams + stages, reordering stages, toggling completion, automatic `ExamHistoryEntry` logging on exam date change, and transactional cascade deletion of child stages, resources, reminders, and history.
6. **Top 5 Upcoming Exams Auto-Sorting & Exclusions**: Verifies ascending date sorting, exclusion of `completed`, `cancelled`, `excludeFromTop5`, and dateless (`examDate == null`) exams without fabricating countdowns, plus automatic reordering when an exam date changes.
7. **Restart Persistence**: Verifies settings (`localeCode`, `themePreference`) and `WidgetConfig` records persist across closing and reopening the SQLite database.
8. **Demo Mode Isolation**: Verifies entering Demo Mode loads sample records strictly in memory and exiting returns cleanly to the untouched `0`-exam real database.
9. **Global Offline Search**: Verifies matching across examination names, advertisement numbers, stage titles, and resource URLs.
10. **Database Migration (v1 -> v2)**: Opens a genuine v1 SQLite database containing legacy user rows with `DatabaseHelper` (v2) and verifies zero data loss alongside applied v2 migration metadata.
11. **Duplicate Localization, Resource Link Copy & Local File Cleanup**: Verifies `duplicateExam` localizes `copySuffix`, clones non-empty URLs, and `deleteResource` removes unreferenced offline files from disk.

### `test/backup_and_storage_test.dart`
11. **JSON Backup Export & Restore**: Exports JSON, validates import preview, restores onto clean DB, and verifies duplicate detection on subsequent inspect.
12. **AES-256-GCM Password-Encrypted Backup**: Verifies missing-password prompt, wrong-password rejection, and successful decryption & restore with the valid password.
13. **ZIP Backup with Local Attachments**: Bundles local PDF bytes inside `.phasecue.zip`, restores to a fresh storage root, and verifies file extraction and path remapping on both `LocalDocument` and `ExamResource`.
14. **CSV Spreadsheet Export**: Verifies structured header and row encoding via `csv`.

### `test/widget_test.dart`
15. **First-Launch Empty State UI**: Verifies empty dashboard shows `No Exams Added Yet`, `+ Add Your First Exam`, and `Import Backup` with `0` exams.
16. **Instant English <-> Hindi UI Switching**: Verifies 1-click toggle immediately switches live rendered UI text to Hindi (`अभी कोई परीक्षा नहीं जोड़ी गई`) and back to English without restarting.
17. **Top 5 Card & Desktop Sidebar**: Verifies serial badges `01`–`05`, exclusion of 6th exam, and desktop collapsible sidebar (`1440x900`).
18. **Demo Mode UI Lifecycle**: Verifies entering Demo Mode renders sample Top 5 and Demo banner (`Exit Demo`), and exiting restores empty real DB state.
19. **Responsive Mobile Viewport (`360x740`)**: Verifies mobile bottom navigation (`Home`, `My Exams`, `+`, `Calendar`, `More`) and `PhaseCueLogo` render cleanly with zero layout overflow exceptions.
20. **Small Smartphone + Font Scaling (`320x568`, `1.3x` `TextScaler`)**: Verifies AppShell bottom tabs, Demo Mode Dashboard, `My Exams`, `Calendar`, and `More` Hub render with zero overflow on narrow screens.
21. **Multi-Tier Navigation Adaptation (`640x360`, `768x1024`, `1440x900`)**: Verifies scrollable tablet/landscape navigation rail (`tablet_nav_rail`) on `640x360` and `768x1024`, and collapsible desktop sidebar (`sidebar_toggle_btn`) on `1440x900`.
22. **Full Screen Responsive & Dual-Theme Audit (`320x568` Hindi `1.3x` Dark vs `1440x900` English Light + Mobile Light Shell)**: Pumps `CalendarScreen`, `RemindersScreen`, `DocumentsScreen`, `NotesPlannerScreen`, `ResultsAnalyticsScreen`, `BackupRestoreScreen`, `WidgetBuilderScreen`, `SettingsScreen`, `ExamFormScreen`, and `ExamDetailScreen` with populated data across both extreme viewports plus `ThemeMode.light` with zero layout or theme exceptions.
23. **Animated 5-Second Splash Lifecycle**: Verifies `SplashScreen` displays `AnimatedPhaseCueLogo`, omits any manual `Next` button, progresses cleanly through localized loading stages for at least `5` seconds, and cross-fades automatically into `AppShell` Dashboard at completion.
24. **Animated Splash Responsive & Dual-Theme Verification**: Verifies `SplashScreen` + `AnimatedPhaseCueLogo` + bottom progress loader render with zero exceptions across `320x568` (`1.3x` Hindi Dark Mode), `320x568` (`1.3x` English Light Mode), `640x360` landscape Light Mode, and `1440x900` desktop Dark Mode.
25. **Notification Tap & HomeWidget Deep-Link Navigation**: Verifies `handleDeepLinkUri` (`phasecue://section/calendar`) and `handleNotificationPayload` open `CalendarScreen` and `ExamDetailScreen` directly inside `AppShell`.

*(Total automated test run: **27/27 passing** across `core_domain_test.dart`, `backup_and_storage_test.dart`, and `widget_test.dart`, with 0 errors and 0 warnings in `flutter analyze --no-fatal-infos`.)*

---

## 3. Known Limitations & Notes
- Physical Android deployment was verified on `vivo 1906` (Android 11) via `adb install -r` and cold launch (`com.phasecue.phasecue/.MainActivity`), and Windows 11 desktop release binary (`build/windows/x64/runner/Release/phasecue.exe`) plus single-file installer (`build/windows/installer/PhaseCue-Setup-1.0.0.exe`) were compiled cleanly on this host (`exit code 0`). Apple and Linux binaries (`.app`, `.ipa`, Linux ELF) have full native source runners committed in-repo and require macOS/Xcode or Linux GTK toolchains to compile.
- Local notifications use `NotificationService(testMode: true)` in automated host unit tests; Android `POST_NOTIFICATIONS` / `SCHEDULE_EXACT_ALARM` permissions, iOS `UNUserNotificationCenter`, and OS widget refresh intervals follow each platform's OS rules as documented in `docs/BUILD_AND_INSTALL.md`.
