# PhaseCue — Quality Assurance & Test Report

## 1. Environment & Platform Verification Summary

| Platform | Source / Native Project | Build & Verification Status on This Host |
| --- | --- | --- |
| **Android** | `android/` + 4 native Kotlin `AppWidgetProvider`s (`PhaseCueWidgets.kt`, midnight day recomputation, Light/Dark palettes) + `MainActivity` `phasecue://` deep links + adaptive icons (`mipmap-anydpi-v26`) + `values-v31` splash + R8 `proguard-rules.pro` | **Built & Signed cleanly**: `build/app/outputs/flutter-apk/app-release.apk` (`73,115,541` bytes / `69.7 MB`, R8 minification + resource shrinking enabled, `minSdk 24`, `compileSdk 37`, signed with permanent `InvisusNova` release keystore `CN=PhaseCue, OU=Apps, O=InvisusNova, C=IN` SHA-256 `8F:4E:CC:BD...`) built cleanly via Flutter 3.50.1 / AGP 9.3.1 / Android SDK 37 (`353.2s`). Automated GitHub Actions release pipeline builds signed `.apk` & `.aab` on every `v*` tag push. |
| **iOS** | `ios/` (`project.pbxproj` preconfigured with `PhaseCueWidgetsExtension` target, `CODE_SIGN_ENTITLEMENTS`, `CFBundleURLTypes`, `#080D20` `LaunchScreen.storyboard`) + Swift `WidgetKit` (`PhaseCueWidgets.swift` with `?homeWidget=true`, iOS 17+ `.containerBackground`, Light/Dark palettes, midnight refresh) | **Source Verified & XML-Checked** (Xcode `.plist`/`.storyboard`/`.pbxproj` syntax validated cleanly; iOS `.ipa` compilation requires a macOS host with Xcode; see `docs/BUILD_AND_INSTALL.md`). |
| **Windows** | `windows/` C++ runner (`InvisusNova` / `PhaseCue` metadata, single-instance `WM_COPYDATA` URI forwarding, `360x540` min size, centered monitor work-area placement, DWM theme sync), `windows/installer/phasecue_setup.iss` (`phasecue://` registry & optional signing hooks) | **Built & Compiled cleanly**: Portable bundle `build/windows/x64/runner/Release/phasecue.exe` (`157,184` bytes; `data/app.so` `11,928,536` bytes, `103.2s`, `/W4 /WX` zero warnings) and single-file Setup Installer `build/windows/installer/PhaseCue-Setup-1.1.0.exe` (`16,013,793` bytes, `WizardStyle=modern`, Start Menu/Desktop `AppUserModelID`, VC++ 2026 `Microsoft.VC145.CRT` DLLs) compiled cleanly via Visual Studio Community 2026 (`18.12.1`) + Inno Setup `6.7.3` (`17.140s`, `exit code 0`). |
| **macOS** | `macos/` runner (`PhaseCue` product name, `MainMenu.xib` branding, `minSize` `360x540`, `NSAppearance` theme sync, `UNUserNotificationCenterDelegate`, `phasecue://` URL types & `AppDelegate` `open(_:urls:)`) + `AppIcon.appiconset` | **Source Delivered & XML-Checked** (`.plist`/`.xib` syntax validated cleanly; macOS `.app` compilation requires a macOS host with Xcode). |
| **Linux** | `linux/` GTK3 runner (`G_APPLICATION_HANDLES_COMMAND_LINE` single-instance URI forwarding, `360x540` min geometry, GTK theme sync, `com.phasecue.phasecue.desktop` + `phasecue_icon.png` CMake install) | **Source Delivered** (Linux ELF compilation requires a Linux GTK3 build environment; FL/GTK APIs cross-checked against Flutter 3.50.1 engine headers). |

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
12. **P0 Core Security, Isolation & CASCADE Invariants**: Verifies child-data preservation on repeated exam/stage updates, document cleanup detaching linked resources, isolated concurrent `:memory:` DBs, and `NotificationService` disjoint notification IDs (`>= 100000`).
13. **P1 Domain Precision**: Verifies DST/month-anchor `CountdownBreakdown`, `DateFormatter` UTC/locale/same-day formatting, strict `UrlValidator` scheme/IPv6/credential checks, and Demo Mode sandbox isolation.
14. **P3 Native Widget Payload & Notification Contract**: Verifies `HomeWidgetSyncService.buildPayload` (`examDateIso`, `themeMode`, `widgetConfigByType`, localized `pastLabel`/`dayUnitShort`) and `NotificationService.syncReminder` boolean scheduling contract.

### `test/backup_and_storage_test.dart`
15. **JSON Backup Export & Restore**: Exports JSON, validates import preview, restores onto clean DB, and verifies duplicate detection on subsequent inspect.
16. **AES-256-GCM Password-Encrypted Backup**: Verifies missing-password prompt, wrong-password rejection, and successful decryption & restore with the valid password.
17. **ZIP Backup with Local Attachments**: Bundles local PDF bytes inside `.phasecue.zip`, restores to a fresh storage root, and verifies file extraction and path remapping on both `LocalDocument` and `ExamResource`.
18. **CSV Spreadsheet Export**: Verifies structured header and row encoding via `csv`.
19. **P0 Storage & Backup Security Hardening**: Verifies path traversal containment, cross-device dead local path clearing, KDF tampering rejection, and CSV formula-injection neutralization.
20. **P3 `downloadUrlLocally` Offline HTTP Tests**: Exercises valid PDF downloads, HTTP 403/HTML sign-in auth gating (`requiresAuthOrWebpage`), empty responses, HTTP 404, and blocked `file://` schemes via `MockClient`.

### `test/widget_test.dart`
21. **First-Launch Empty State UI**: Verifies empty dashboard shows `No Exams Added Yet`, `+ Add Your First Exam`, and `Import Backup` with `0` exams.
22. **Instant English <-> Hindi UI Switching**: Verifies 1-click toggle immediately switches live rendered UI text to Hindi (`अभी कोई परीक्षा नहीं जोड़ी गई`) and back to English without restarting.
23. **Top 5 Card & Desktop Sidebar**: Verifies serial badges `01`–`05`, exclusion of 6th exam, and desktop collapsible sidebar (`1440x900`).
24. **Demo Mode UI Lifecycle**: Verifies entering Demo Mode renders sample Top 5 and Demo banner (`Exit Demo`), and exiting restores empty real DB state.
25. **Responsive Mobile Viewport (`360x740`)**: Verifies mobile bottom navigation (`Home`, `My Exams`, `+`, `Calendar`, `More`) and `PhaseCueLogo` render cleanly with zero layout overflow exceptions.
26. **Small Smartphone + Font Scaling (`320x568`, `1.3x` `TextScaler`)**: Verifies AppShell bottom tabs, Demo Mode Dashboard, `My Exams`, `Calendar`, and `More` Hub render with zero overflow on narrow screens.
27. **Multi-Tier Navigation Adaptation (`640x360`, `768x1024`, `1440x900`)**: Verifies scrollable tablet/landscape navigation rail (`tablet_nav_rail`) on `640x360` and `768x1024`, and collapsible desktop sidebar (`sidebar_toggle_btn`) on `1440x900`.
28. **Full Screen Responsive & Dual-Theme Audit (`320x568` Hindi `1.3x` Dark vs `1440x900` English Light + Mobile Light Shell)**: Pumps `CalendarScreen`, `RemindersScreen`, `DocumentsScreen`, `NotesPlannerScreen`, `ResultsAnalyticsScreen`, `BackupRestoreScreen`, `WidgetBuilderScreen`, `SettingsScreen`, `ExamFormScreen`, and `ExamDetailScreen` with populated data across both extreme viewports plus `ThemeMode.light` with zero layout or theme exceptions.
29. **Animated 5-Second Splash Lifecycle**: Verifies `SplashScreen` displays `AnimatedPhaseCueLogo`, omits any manual `Next` button, progresses cleanly through localized loading stages for at least `5` seconds, and cross-fades automatically into `AppShell` Dashboard at completion.
30. **Animated Splash Responsive & Dual-Theme Verification**: Verifies `SplashScreen` + `AnimatedPhaseCueLogo` + bottom progress loader render with zero exceptions across `320x568` (`1.3x` Hindi Dark Mode), `320x568` (`1.3x` English Light Mode), `640x360` landscape Light Mode, and `1440x900` desktop Dark Mode.
31. **Notification Tap & HomeWidget Deep-Link Navigation**: Verifies `handleDeepLinkUri` (`phasecue://section/calendar`) and `handleNotificationPayload` open `CalendarScreen` and `ExamDetailScreen` directly inside `AppShell`.
32. **P0, P1 & P2 UI Regressions**: Verifies `ExamFormScreen` multi-step preservation/validation, `ResultsAnalyticsScreen` zero-max safety, `ResourceLinkDialog` exam-switch reset, `LiveCountdownRing` elapsed/month modes, Light Mode contrast tokens, `320dp` `dialogWidth`, and `1.3x` Hindi category/type rendering.
33. **P3 `PdfViewerScreen` Fallback Coverage**: Verifies missing-file `Unavailable` state and non-inline `.txt` `Open in External App` fallback render with zero exceptions.
34. **P3 Secondary Screen Interactive UI CRUD**: Verifies real UI form creation, test notification delivery badge, duplication, and deletion persistence across `NotesPlannerScreen`, `RemindersScreen`, `CalendarScreen`, `ResultsAnalyticsScreen`, and `WidgetBuilderScreen`.

*(Total automated test run: **40/40 test cases passing** across `core_domain_test.dart`, `backup_and_storage_test.dart`, and `widget_test.dart`, with 0 errors and 0 warnings in `flutter analyze --no-pub --no-fatal-infos`.)*

---

## 3. Known Limitations & Notes
- Post-P3 `v1.1.0+2` Windows desktop release binary (`build/windows/x64/runner/Release/phasecue.exe`), Windows Inno Setup installer (`build/windows/installer/PhaseCue-Setup-1.1.0.exe`), and permanent-keystore signed Android R8 release APK (`build/app/outputs/flutter-apk/app-release.apk`) were all rebuilt cleanly on this host (`exit code 0`) alongside automated GitHub Actions CI/CD pipelines (`.github/workflows/ci.yml` and `release.yml`). Native Xcode and Linux ELF binaries require macOS/Linux toolchains (Linux ELF also builds automatically in GitHub Actions on release tags).
- Local notifications use `NotificationService(testMode: true)` in automated host unit tests; Android `POST_NOTIFICATIONS` / `SCHEDULE_EXACT_ALARM` permissions, iOS `UNUserNotificationCenter`, and OS widget refresh intervals follow each platform's OS rules as documented in `docs/BUILD_AND_INSTALL.md`.
