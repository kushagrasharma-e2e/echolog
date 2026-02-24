# EchoLog

EchoLog is a Flutter application for capturing and organizing notification history on-device.
It is primarily designed for Android where notification listener APIs are available.

## Core Features

- Captures notifications via Android `NotificationListenerService`
- Groups notifications by app with detailed drill-down views
- Marks notifications as read/unread at app or item level
- App-level capture controls (allow/deny specific packages)
- On-device storage with duplicate filtering

## Tech Stack

- Flutter 3.x / Dart 3.x
- Kotlin Android host integrations (MethodChannel/EventChannel)
- Material 3 UI

## Prerequisites

- Flutter SDK installed and available on `PATH`
- Android SDK + Android Studio
- Java 17

Verify your setup:

```bash
flutter doctor
```

## Local Development

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Quality Gates

Every change should pass:

```bash
flutter analyze
flutter test
```

CI is configured in `.github/workflows/flutter_ci.yml` to enforce these checks on pushes and pull requests.

## Production Readiness Checklist

Before releasing:

1. Replace placeholder identifiers:
   - Android application ID (`android/app/build.gradle.kts`)
   - iOS/macOS bundle IDs (`ios/Runner.xcodeproj/project.pbxproj`, `macos/Runner/Configs/AppInfo.xcconfig`)
2. Configure Android release signing (see below).
3. Review privacy policy and store disclosures for notification data collection.
4. Validate permission and OEM battery optimization behavior on target devices.
5. Build and test release artifacts on physical devices.

Detailed checklist: `docs/PRODUCTION_CHECKLIST.md`.

## Android Release Signing

Release signing is wired for `android/key.properties`.

1. Copy the template:

```bash
cp android/key.properties.example android/key.properties
```

2. Fill values in `android/key.properties`:

```properties
storePassword=...
keyPassword=...
keyAlias=...
storeFile=../upload-keystore.jks
```

3. Build release:

```bash
flutter build appbundle --release
```

`android/key.properties` and common keystore artifacts are ignored by git.

## Project Structure

```text
lib/
  app/                 # App shell, theme, palette
  features/notifications/
    models/            # Notification domain models
    screens/           # Notification UI flows
  shared/widgets/      # Reusable UI widgets
android/app/src/main/kotlin/com/example/echolog/
  MainActivity.kt      # Method/Event channel bridge
  NotificationListener.kt
  NotificationStore.kt
```

## Security and Privacy Notes

- Notification payloads are sensitive user data.
- Avoid logging notification content in production.
- Keep local storage scoped to app sandbox.
- Do not commit keys, keystores, or private credentials.

## Offline Policy

- EchoLog is designed to run offline.
- Android manifests explicitly remove `INTERNET` and `ACCESS_NETWORK_STATE` permissions.
- No backend or cloud sync is required for core functionality.
