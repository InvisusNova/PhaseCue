# PhaseCue — Architecture & Technical Documentation

## 1. Architectural Overview
PhaseCue is built as a modular, offline-first, multi-platform Flutter application with a layered architecture:

- **Core Layer (`lib/core/`)**
  - `theme/`: `AppColors`, `AppTypography` (Plus Jakarta Sans + Noto Sans Devanagari bundled offline), `AppTheme` (default Midnight Navy dark theme + complete Light theme).
  - `l10n/`: `AppLocalizations`, `stringsEn`, `stringsHi` — complete key-parity English and Hindi dictionaries enabling instant 1-click runtime language switching without app restarts.
  - `constants/`: `ExamConstants` — Indian competitive/academic categories, exam types, statuses, priorities, 14 default stage templates, resource types, document categories, reminder categories, and 10 widget types.
  - `utils/`:
    - `CountdownBreakdown`: local-timezone countdown engine computing calendar days remaining, days/hours/minutes/seconds, months+days, same-day, and past status.
    - `UrlValidator`: strict `http`/`https` validator rejecting unsafe schemes (`javascript:`, `data:`, `file:`, `content:`), identifying Google Drive/Docs/Sheets/Forms/Dropbox/OneDrive/`.gov.in`/`.nic.in`/Direct PDF providers, and deriving direct download candidates where supported.
    - `DateFormatter`: locale-aware date, month, weekday, and countdown formatting.
    - `ResponsiveLayout`: adaptive breakpoints for `ScreenTier` (`<380px` compactPhone, `380–599px` compact smartphone, `600–839px` medium foldable/tablet, `840–1199px` expanded tablet/small laptop, `1200–1599px` large desktop, `>=1600px` extraLarge) and navigation tiers (`isMobile <600px`, `isTablet 600–1023px`, `isDesktopOrWideTablet >=1024px`).

- **Data & Persistence Layer (`lib/data/`)**
  - `db/database_schema.dart`: Versioned SQLite schema (`currentVersion = 2`) with 15 tables (`exams`, `exam_stages`, `exam_resources`, `local_documents`, `reminders`, `notification_history`, `calendar_events`, `notes`, `study_tasks`, `results`, `widget_configs`, `exam_history`, `app_settings`, `backup_metadata`, `schema_migrations`), foreign-key cascade constraints, and performance indexes.
  - `db/database_helper.dart`: Uses native `sqflite` on Android/iOS/macOS and `sqflite_common_ffi` on Windows/Linux/tests; supports isolated in-memory databases for Demo Mode and automated tests.
  - `models/`: 13 immutable entity models with SQLite `toDbMap`/`fromDbMap` and JSON `toJson`/`fromJson` serialization.
  - `repositories/phasecue_repository.dart`: Transactional SQLite CRUD, atomic cascade delete, stage reordering, date-change history recording, and bulk restore.

- **Services Layer (`lib/services/`)**
  - `FileStorageService`: Imports local device files and explicitly user-triggered remote downloads into private app storage (`phasecue_files/<examId>/`). Inspects HTTP `Content-Type` to detect Google Drive/cloud sign-in HTML responses without bypassing authentication.
  - `ResourceLauncherService`: Opens links safely via OS In-App Browser (`Custom Tabs` / `SFSafariViewController`) or external browser, copies links, and shares links/files via OS Share Sheet.
  - `NotificationService`: Cross-platform local notification scheduling (`flutter_local_notifications` + `timezone` + `flutter_timezone`) with localized channel/payload content and honest OS capability status (`scheduled`, `delivered`, `inAppOnly`, `failed` — never falsely reporting `'scheduled'` on Linux).
  - `HomeWidgetSyncService`: Synchronizes JSON state (`phasecue_widget_state`, pure `buildPayload` builder) including localized strings, Top 5 Upcoming Exams (`examDateIso` for midnight-accurate day recomputation), Next Exam countdown, Stage Progress, `themeMode`, and `widgetConfigByType` overrides to Android `SharedPreferences` and iOS `AppGroup UserDefaults`.
  - `PlatformService`: Native `MethodChannel('com.phasecue.phasecue/platform')` bridge synchronizing `phasecue://` deep links across all OS launchers and syncing in-app theme preferences (`dark`/`light`/`system`) with desktop window frames.
  - `BackupService`: Versioned JSON, AES-256-GCM + PBKDF2-HMAC-SHA256 encrypted JSON/ZIP, ZIP with local file attachments and automatic path remapping on restore, CSV spreadsheet export, import preview, and duplicate exam detection (`id` and normalized `name + organization`).
  - `DemoModeService`: Isolated in-memory SQLite sample database completely separated from the user's real `phasecue.db`.

- **State & Presentation Layer (`lib/state/`, `lib/ui/`)**
  - `PhaseCueStore`: `ChangeNotifier` managing reactive state, Top 5 Upcoming Exams automatic sorting/filtering, global offline search across 5 entity types, instant theme/locale switching, and Demo Mode isolation.
  - `ui/widgets/` & `ui/screens/`: Responsive adaptive shell (`AppShell`), mobile 5-slot bottom navigation with elevated `+` action, collapsible desktop sidebar with 11 views, multi-step exam form, vertical stage timeline, built-in PDF reader (`pdfx`), calendar, reminders, study planner, results & charts, backup/restore manager, and live widget customization studio.

- **Native Platform Home-Screen Widgets & Desktop Runners**
  - **Android (`android/app/src/main/kotlin/com/phasecue/phasecue/PhaseCueWidgets.kt`, `MainActivity.kt`)**:
    - `PhaseCueTop5WidgetProvider` (`layout/widget_top5.xml`)
    - `PhaseCueCountdownWidgetProvider` (`layout/widget_countdown.xml`)
    - `PhaseCueCalendarWidgetProvider` (`layout/widget_calendar.xml`)
    - `PhaseCueProgressWidgetProvider` (`layout/widget_progress.xml`)
    - Supports dynamic midnight calendar-day recomputation (`examDateIso`), adaptive Light/Dark/System widget theming, `values-v31` launch splash + adaptive icons (`mipmap-anydpi-v26`), R8/ProGuard rules, `key.properties` release signing support, EN/HI widget manifest labels (`res/values-hi/strings.xml`), and `phasecue://` deep-link intent handling.
  - **iOS (`ios/PhaseCueWidgets/PhaseCueWidgets.swift`, `ios/Runner.xcodeproj/project.pbxproj`)**:
    - Preconfigured `PhaseCueWidgetsExtension` target, App Group entitlements (`group.com.phasecue.widgets`), `CFBundleURLTypes` (`phasecue://`), dark `#080D20` launch storyboard, and SwiftUI `WidgetKit` timeline supporting `.systemSmall`, `.systemMedium`, `.systemLarge`, `?homeWidget=true` deep-link URLs, Light/Dark palettes, and iOS 17+ `.containerBackground(for: .widget)`.
  - **Windows / macOS / Linux Desktop Runners**:
    - **Windows (`windows/runner/*`, `windows/installer/phasecue_setup.iss`)**: Single-instance mutex with `WM_COPYDATA` CLI/URI forwarding, `360x540` minimum size (`WM_GETMINMAXINFO`), monitor work-area centered launch, DWM titlebar dark/light sync, `InvisusNova` metadata, and Inno Setup `phasecue://` registry + optional signing hooks.
    - **macOS (`macos/Runner/*`)**: `PhaseCue` product branding, `minSize` (`360x540`), `NSAppearance` theme sync, `UNUserNotificationCenterDelegate`, and `phasecue://` URL handler (`application(_:open:)`).
    - **Linux (`linux/CMakeLists.txt`, `linux/runner/my_application.cc`, `linux/com.phasecue.phasecue.desktop`)**: GTK3 single-instance command-line/URI forwarding (`G_APPLICATION_HANDLES_COMMAND_LINE`), `360x540` min geometry, desktop icon & `.desktop` MIME installation, and GTK dark-theme sync.

## 2. Privacy & Security Guarantees
- Zero telemetry, zero analytics SDKs, zero advertisements, zero user accounts, and zero automatic background network requests.
- Network access is strictly user-initiated (opening an external resource link or tapping **Save File Locally**).
- Optional backup password protection uses PBKDF2-HMAC-SHA256 (100,000 iterations, random 16-byte salt) and AES-256-GCM authenticated encryption.
- First launch always starts with an empty SQLite database (`0` exams).
