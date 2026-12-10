# PhaseCue — Build, Signing & Installation Guide

## 1. Prerequisites
- **Flutter SDK**: 3.50.1 or newer (Dart 3.14.0+)
- **Android**: Android SDK Platform 37, Build Tools 37.0.0, JDK 17–25
- **iOS / macOS**: macOS host with Xcode 16+ and CocoaPods
- **Windows Desktop**: Windows 10/11 with Visual Studio 2022 ("Desktop development with C++" workload + CMake)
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
3. Release APK / Play Store AAB (configure your upload keystore in `android/key.properties` and `android/app/build.gradle.kts` signingConfigs):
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
2. Enable **App Groups** capability on the `Runner` target with identifier `group.com.phasecue.widgets` (`ios/Runner/Runner.entitlements` is preconfigured).
3. Add a **Widget Extension** target named `PhaseCueWidgets` in Xcode, link `ios/PhaseCueWidgets/PhaseCueWidgets.swift`, `Info.plist`, and `PhaseCueWidgets.entitlements`, and enable the same App Group `group.com.phasecue.widgets`.
4. Select your Apple Developer Team & Provisioning Profiles for both `Runner` and `PhaseCueWidgets`.
5. Build:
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
4. **Build Single-File Setup Installer (`PhaseCue-Setup-1.0.0.exe`)** via Inno Setup 6 (`JRSoftware.InnoSetup`):
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File windows\installer\build_installer.ps1
   ```
   Output installer: `build/windows/installer/PhaseCue-Setup-1.0.0.exe` (bundles app-local Microsoft VC++ CRT DLLs, Light-mode `WizardStyle=modern` PhaseCue branding from `windows/installer/branding/`, automatic foreground raise on launch, custom destination folder picker, Start Menu entry, optional Desktop shortcut task, and Windows Settings uninstaller).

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

---

## 3. Documented Platform Differences & Limitations
1. **Home-Screen Widgets**:
   - **Android & iOS**: Real native home-screen widgets (`AppWidgetProvider` on Android, `WidgetKit` on iOS). Both operating systems enforce OS battery/timeline refresh quotas (Android `updatePeriodMillis` minimum ~30 minutes; iOS WidgetKit timeline budget), so real-time second-by-second countdowns run inside the PhaseCue app while home-screen widgets show day/date updates and refresh automatically whenever data changes in PhaseCue.
   - **Windows / macOS / Linux Desktop**: Desktop OS shells do not share Android/iOS launcher widget APIs (Windows Widgets Board requires an MSIX + Adaptive Cards COM server; Linux desktops vary by DE). PhaseCue provides the interactive **Widget Management / Desktop Widget Board** inside the app to create, customize, preview, and pin live widget cards across desktop screens.
2. **Scheduled Notifications on Linux**:
   - `flutter_local_notifications` supports instant desktop notifications on Linux via D-Bus, but does not provide a persistent background alarm scheduler daemon when the app is closed. Scheduled reminders work natively on Android, iOS, macOS, and Windows (within OS toast constraints).
3. **Built-in PDF Reader on Linux**:
   - `pdfx` natively supports Android, iOS, macOS, Windows, and Web. On Linux, PhaseCue gracefully displays file metadata and opens the PDF in the user's external PDF viewer (`xdg-open`).
