# PhaseCue — Your Offline Exam Companion

**Track • Plan • Prepare • Get Alerted**

> **Notice — Source-Available (All Rights Reserved):** This repository is publicly available for **viewing, reading, and personal analysis only**. Modification, rebranding, redistribution, commercial use, or publishing to any app store or platform without prior written permission is strictly prohibited. See [LICENSE](LICENSE).

PhaseCue is a privacy-first, 100% offline cross-platform examination management application designed for aspirants preparing for Indian competitive, government, entrance, and university examinations (UPSC, SSC, Banking, Railway, State PSC, Defence, Police, Teaching, Entrance, University, and custom exams).

**Target Platforms:** Android • iOS • Windows • macOS • Linux

---

## Key Features
- **Zero Preloaded Clutter**: Starts with a clean, empty SQLite database on first launch (with an isolated in-memory **Demo Mode** for safe exploration).
- **100% Offline-First**: No login, no cloud database, no ads, no telemetry.
- **Signature Top 5 Upcoming Exams Card**: Automatically sorts eligible upcoming exams `01`–`05` by nearest date and excludes completed/cancelled/dateless/excluded records.
- **Unlimited Multi-Stage Tracking**: 14 built-in stage templates + custom stages with individual stage countdowns, timeline view, reordering, and date-change history logs.
- **Official Links & Offline PDF Manager**: Save Google Drive, Docs, Sheets, Forms, Dropbox, OneDrive, and government links, save files locally for offline viewing, and read PDFs in the built-in PDF viewer with bookmarks.
- **Local Reminders & Calendar**: Monthly/weekly/agenda/upcoming calendar + offline OS notification scheduling.
- **Notes, Study Planner & User-Entered Analytics**: Daily study tasks, linked notes, section-wise score & cut-off tracking.
- **Customizable & Native Home-Screen Widgets**: 10 widget types with live preview, Light/Dark adaptive Android `AppWidgetProvider`s & iOS `WidgetKit` extension (midnight day computation + `phasecue://` deep linking), and Desktop Widget Board.
- **Desktop & Mobile Native Polish**: Windows single-instance URI forwarding (`WM_COPYDATA`) + DWM theme chrome + Inno Setup `phasecue://` installer; macOS `NSAppearance` sync & `UNUserNotificationCenterDelegate`; Linux GTK single-instance URI forwarding + `.desktop` registration; Android R8/ProGuard rules, adaptive icons, and permanent `phasecue-release.jks` signing for seamless updates.
- **Auto-Release CI/CD & Signed Distribution**: Automated GitHub Actions pipelines (`.github/workflows/ci.yml` & `release.yml`) analyze, test, sign Android APK/AAB builds, package Windows Setup Installer + Portable ZIP and Linux bundles, generate `SHA256SUMS.txt`, and publish GitHub Releases on every `v*` tag.
- **Instant English / हिन्दी (Hindi) Switching**: Complete localization with 1-click switching and persistent preference, plus adaptive Dark & Light themes.
- **Portable Encrypted Backups**: JSON, ZIP (with attachments), CSV export, AES-256-GCM password encryption, import preview, and duplicate detection.

---

## Tech Stack
- **Framework**: Flutter & Dart (`provider`, `sqflite` / `sqflite_common_ffi`, `pdfx`, `flutter_local_notifications`, `home_widget`, `cryptography`, `archive`, `csv`)
- **Native Integrations**: Kotlin (`AppWidgetProvider`s) on Android, SwiftUI (`WidgetKit`) on iOS, Win32 C++ runner + Inno Setup installer on Windows, macOS & Linux GTK3 desktop runners

---

## Documentation
- [Architecture & Technical Overview](docs/ARCHITECTURE.md)
- [Build, Signing & Installation Guide](docs/BUILD_AND_INSTALL.md)
- [Quality Assurance & Test Report](docs/TEST_REPORT.md)
- [User Manual](docs/USER_MANUAL.md)
- [Security & Copyright Policy](SECURITY.md)

---

## Author, Brand & License
- **Creator & Lead Developer**: **Rajendra Joshi** ([@rajendrajoshiac](https://github.com/rajendrajoshiac))
- **Brand / Publisher**: **InvisusNova** ([@InvisusNova](https://github.com/InvisusNova))
- **Contact**: `InvisusNova@proton.me`
- **License**: Copyright © 2026 Rajendra Joshi / InvisusNova. **All Rights Reserved** — see [LICENSE](LICENSE).
