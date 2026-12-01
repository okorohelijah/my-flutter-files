# Android System Context Menu Checklist

Manual test app and companion clipboard copier for checking
[flutter/flutter#197596](https://github.com/flutter/flutter/pull/197596)
("Part of [flutter/flutter#184902](https://github.com/flutter/flutter/issues/184902)").

## What is in this folder

- `checklist_app/`: Flutter app with a live capability header, an on-screen Dart
  event log (`onChanged`, `SelectionChangedCause`, custom item presses), and 18
  checklist cards covering the default fields, toolbar actions, theme/locale
  combinations, negative cases, and edge cases.
  - Flavor `optIn` (`dev.flutter.check.checklist_app.opt_in`): adds
    `<meta-data android:name="io.flutter.embedding.android.EnableSystemContextMenu" android:value="true" />`.
  - Flavor `optOut` (`dev.flutter.check.checklist_app.opt_out`): omits the
    `<meta-data>` entry (default behavior).
- `copier_app/`: minimal native Android app (`dev.flutter.check.copier`) with a
  different package ID / UID that copies text to the clipboard. Android hides
  clipboard access notifications when an app reads its own clip, so cross-app
  Paste verification requires copying from a separate app.
- `tool/build_embedding.sh`: compiles only the Android embedding Java sources
  from a Flutter checkout at the PR branch and publishes local Maven JARs under
  `./embedding_repo` (pairing with the stock native `libflutter.so` for that
  engine stamp) so `checklist_app` builds without a full C++ engine build.

## Prerequisites

1. A Flutter checkout checked out to PR `#197596` (`8cd57897cc77775d2f07c0aa6cd6220130d6f59d` or current PR branch):
   ```bash
   git clone https://github.com/flutter/flutter.git
   cd flutter
   git fetch origin pull/197596/head:pr-197596
   git checkout pr-197596
   ./bin/flutter --version
   ```
2. Android SDK (`ANDROID_HOME`) with platforms 36 and 37 and build-tools
   installed, plus a JDK (`JAVA_HOME`, JDK 17+) and an Android 17 (API 37)
   and/or Android 16 (API 36) emulator or device connected via `adb`.

## Build and install

From `android_system_context_menu/`:

1. Build the PR branch's Java embedding into `./embedding_repo` (keep stock
   native `libflutter.so`):
   ```bash
   FLUTTER_ROOT=/path/to/flutter ./tool/build_embedding.sh debug
   ```
   (Alternatively, skip this step if you already have a local engine build and
   pass `--local-engine=...` to `flutter build apk`.)

2. Build both checklist flavors (`optIn` and `optOut`):
   ```bash
   (cd checklist_app && /path/to/flutter/bin/flutter build apk --debug --flavor optIn)
   (cd checklist_app && /path/to/flutter/bin/flutter build apk --debug --flavor optOut)
   ```

3. Build the companion copier app (reusing the Gradle wrapper generated in
   `checklist_app/android/`):
   ```bash
   (cd copier_app && ../checklist_app/android/gradlew assembleDebug)
   ```

4. Install all three APKs onto a connected emulator/device:
   ```bash
   adb install -r checklist_app/build/app/outputs/flutter-apk/app-optin-debug.apk
   adb install -r checklist_app/build/app/outputs/flutter-apk/app-optout-debug.apk
   adb install -r copier_app/build/outputs/apk/debug/copier_app-debug.apk
   ```

## How to read the checklist

- Open **Toolbar Check (On)** (`optIn`) or **Toolbar Check (Off)** (`optOut`)
  and inspect the four-row header at the top:
  - **OS / API**: Android version and SDK level (`Android 17 (API 37)` or `Android 16 (API 36)`).
  - **Manifest opt-in**: whether `io.flutter.embedding.android.EnableSystemContextMenu`
    is present (`true` on `optIn`, absent / defaults `false` on `optOut`).
  - **`supportsShowingSystemContextMenu`**: the value reported by `FlutterView`
    over `SettingsChannel` (`true` only on API 37+ with the manifest opt-in).
  - **`SystemContextMenu.isSupported`**: whether Flutter widgets will use
    Android's floating toolbar instead of Flutter's Material/Cupertino menu.
- For cross-app Paste: open **Clipboard Copier** first (`"hello"` is copied on
  launch), switch to **Toolbar Check (On)**, and long-press Card 1 (`TextField`).
  Tapping **Paste** on Android 17 inserts `"hello"` without Android's `"pasted
  from your clipboard"` notification (`ClipboardService` toast), whereas **Toolbar
  Check (Off)** or Android 16 shows Flutter's bar and triggers the toast.
- Check the **Dart Log (newest first)** box directly under the header to see live
  `onChanged` values, `SelectionChangedCause` (`toolbar`, `longPress`, `tap`),
  custom `IOSSystemContextMenuItemCustom` presses, and custom builder events.
