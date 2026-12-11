# PhaseCue — Build, Signing & Installation Guide

## 1. Prerequisites
- **Flutter SDK**: 3.50.1 or newer (Dart 3.14.0+)
- **Android**: Android SDK Platform 37, Build Tools 37.0.0, JDK 17–25
- **iOS / macOS**: macOS host with Xcode 16+ and CocoaPods
- **Windows Desktop**: Windows 10/11 with Visual Studio 2022 or Visual Studio Community 2026 (`18.x`, "Desktop development with C++" workload + CMake)
- **Linux Desktop**: GTK 3 development headers (`libgtk-3-dev`, `clang`, `cmake`, `ninja-build`, `pkg-config`, `libsqlite3-dev`)

Install Dart dependencies first:
```bash
flutter pub get
```

---

## 2. Building Per Platform

### Android (APK / App Bundle)
1. Ensure `android/gradle.properties` includes `kotlin.incremental=false` and `kotlin.compiler.execution.strategy=in-process` if building on Windows with JDK 25.
2. Debug APK:
   ```bash
   flutter build apk --debug
   ```
3. Release APK / Play Store AAB (`android/app/build.gradle.kts` loads `android/key.properties` automatically when present; see `android/key.properties.example`, with R8 minification & `android/app/proguard-rules.pro` preconfigured):
   > **Important for seamless APK upgrades:** Android requires every update to share the same release signing keystore (`phasecue-release.jks`) and increment `versionCode` in `pubspec.yaml` (`version: X.Y.Z+BUILD`). Back up your `.jks` keystore and passwords securely outside Git; never commit `android/key.properties` or `*.jks`.
   ```bash
   flutter build apk --release
   flutter build appbundle --release
   ```
   Output APK path: `build/app/outputs/flutter-apk/app-release.apk` (or `app-debug.apk`).

**Required Android Permissions (`AndroidManifest.xml`)**:
- `POST_NOTIFICATIONS` (Android 13+ runtime prompt handled in-app)
- `SCHEDULE_EXACT_ALARM` / `RECEIVE_BOOT_COMPLETED` / `VIBRATE` (offline scheduled reminders & reboot recovery)
- `INTERNET` (used *only* when user explicitly opens an external link or saves a file locally)

### iOS & WidgetKit Extension (macOS Host Required)
1. Open `ios/Runner.xcworkspace` in Xcode.
2. Both targets (`Runner` and `PhaseCueWidgetsExtension`), App Group entitlements (`group.com.phasecue.widgets` in `ios/Runner/Runner.entitlements` and `ios/PhaseCueWidgets/PhaseCueWidgets.entitlements`), dark `#080D20` `LaunchScreen.storyboard`, and `phasecue://` `CFBundleURLTypes` are preconfigured in `ios/Runner.xcodeproj/project.pbxproj`.
3. Select your Apple Developer Team & Provisioning Profiles for both `Runner` and `PhaseCueWidgetsExtension`.
4. Build:
   ```bash
   flutter build ipa --release
   ```

### Windows Desktop
1. Enable Developer Mode in Windows Settings (`start ms-settings:developers`) so Flutter plugin symlinks succeed.
2. Ensure Visual Studio C++ ("Desktop development with C++") workload is installed.
3. Build standalone portable release bundle:
   ```bash
   flutter build windows --release
   ```
   Output folder: `build/windows/x64/runner/Release/` (`phasecue.exe` + `.dll`s + `data/`).
4. **Build Single-File Setup Installer (`PhaseCue-Setup-1.1.0.exe`)** via Inno Setup 6 (`JRSoftware.InnoSetup`):
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File windows\installer\build_installer.ps1
   ```
   Output installer: `build/windows/installer/PhaseCue-Setup-1.1.0.exe` (bundles app-local Microsoft VC++ CRT DLLs detected dynamically via `vswhere`, Light-mode `WizardStyle=modern` PhaseCue branding from `windows/installer/branding/`, automatic foreground raise on launch, custom destination folder picker, `phasecue://` custom URI protocol handler, Start Menu entry, optional Desktop shortcut task, fixed `AppId` for seamless in-place upgrades without uninstalling, and Windows Settings uninstaller; supports optional `/DSignToolName=...` Authenticode signing).

### macOS Desktop
1. Configure signing & hardened runtime in `macos/Runner.xcworkspace` (Xcode).
2. Build:
   ```bash
   flutter build macos --release
   ```

### Linux Desktop
1. Install dependencies:
   ```bash
   sudo apt-get install clang cmake ninja-build pkg-config libgtk-3-dev libsqlite3-dev
   ```
2. Build:
   ```bash
   flutter build linux --release
   ```
   `linux/CMakeLists.txt` installs `com.phasecue.phasecue.png` and `com.phasecue.phasecue.desktop` (`x-scheme-handler/phasecue`), and `my_application.cc` uses single-instance `G_APPLICATION_HANDLES_COMMAND_LINE` to forward `phasecue://` URIs cleanly to an already-open window.

---

## 3. Automated GitHub Actions CI/CD & Auto-Release
- **CI (`.github/workflows/ci.yml`)**: Runs `flutter analyze --no-pub --no-fatal-infos` and `flutter test --no-pub -r expanded` on every push or pull request to `main`.
- **Auto-Release (`.github/workflows/release.yml`)**: Triggered when pushing any `v*` tag (e.g., `git tag v1.1.0 && git push origin v1.1.0`). Runs verification tests first, then builds:
  - Signed Android Release APK & Play Store AAB (using encrypted GitHub Secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS`)
  - Windows Setup Installer (`.exe`) & Portable ZIP
  - Linux Desktop bundle (`.tar.gz`)
  - Publishes everything together with `SHA256SUMS.txt` and generated release notes to GitHub Releases.

---

## 4. Documented Platform Differences & Limitations
1. **Home-Screen Widgets**:
   - **Android & iOS**: Real native home-screen widgets (`AppWidgetProvider` on Android with Light/Dark palette support and dynamic midnight day calculation, `WidgetKit` on iOS with iOS 17+ `.containerBackground` and Light/Dark themes). Both operating systems enforce OS battery/timeline refresh quotas (Android `updatePeriodMillis` minimum ~30 minutes; iOS WidgetKit timeline budget refreshed at midnight or 30-minute intervals), so real-time second-by-second countdowns run inside the PhaseCue app while home-screen widgets show live day/date updates.
   - **Windows / macOS / Linux Desktop**: Desktop OS shells do not share Android/iOS launcher widget APIs (Windows Widgets Board requires an MSIX + Adaptive Cards COM server; Linux desktops vary by DE). PhaseCue provides the interactive **Widget Management / Desktop Widget Board** inside the app to create, customize, preview, and pin live widget cards across desktop screens.
2. **Scheduled Notifications on Linux**:
   - `flutter_local_notifications` supports instant desktop notifications on Linux via D-Bus, but does not provide a persistent background alarm scheduler daemon when the app is closed. On Linux, **Reminders** displays an informational banner and honestly marks Notification History items as `In-App Tracked` instead of `Scheduled`. Scheduled alarms work natively on Android, iOS, macOS, and Windows (within OS toast constraints).
3. **Built-in PDF Reader on Linux**:
   - `pdfx` natively supports Android, iOS, macOS, Windows, and Web (`hasPdfSupport()`). Where inline PDF viewing is unavailable (such as Linux), `PdfViewerScreen` displays file details and an **Open in External App** button launching the user's configured desktop PDF viewer (`xdg-open`).
