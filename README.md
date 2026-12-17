# UniMate AI

Your Smart University Companion — an AI-powered academic management and learning application for BS, MS, and PhD students.

This repository is the design-first Flutter foundation. Product screens will be implemented from approved Google Stitch designs as they are supplied.

## Requirements

- Flutter 3.44 or newer (this project was initialized with Flutter 3.47.7)
- Dart 3.12 or newer (detected: 3.13.5)
- Android SDK for Android builds
- Xcode for iOS builds (iOS builds require macOS)

## Run

```powershell
cd D:\Downloads\unimate_ai
flutter pub get
flutter run --dart-define=APP_ENV=development --dart-define=DEV_API_BASE_URL=http://10.0.2.2:8000/api/v1
```

For a physical Android device, use the development machine's reachable LAN address instead of `10.0.2.2`.

## Build

```powershell
flutter build apk --release --dart-define=APP_ENV=production --dart-define=PROD_API_BASE_URL=https://your-api-host/api/v1
flutter build appbundle --release --dart-define=APP_ENV=production --dart-define=PROD_API_BASE_URL=https://your-api-host/api/v1
```

Production signing credentials should be configured outside source control.

## Architecture

```text
lib/
  app/          app entry composition, router, theme, and environment config
  core/         shared networking and infrastructure services
  features/     feature-first modules; expand each into data/domain/presentation as needed
  shared/       cross-feature models, widgets, and services
```

`main.dart` only starts the app and installs Riverpod. GoRouter is centralized in `app/router`; HTTP defaults live in `core/network`; design tokens and light/dark Material 3 themes live in `app/theme`.

## Dependencies

Riverpod, GoRouter, Dio, SharedPreferences, Flutter Secure Storage, Flutter SVG, Intl, Firebase Core/Auth/Firestore/Messaging, Flutter Local Notifications, Connectivity Plus, Image Picker, File Picker, and Path Provider. Versions are resolved in `pubspec.lock` for the installed Flutter/Dart SDK.

## Firebase setup

Android is currently the configured target. The Android Firebase app file belongs at `android/app/google-services.json`; it is ignored by Git because it contains project configuration. The Gradle Google Services plugin is enabled and `main.dart` initializes Firebase from native Android configuration. This project file currently matches project `unimate-ai-afa8f` and application ID `com.unimateai.app`.

To regenerate or validate configuration through FlutterFire CLI, install the Firebase CLI and FlutterFire CLI, sign in with the account that owns the project, then run:

```powershell
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=unimate-ai-afa8f --platforms=android
```

Keep service-account keys and private credentials out of this repository. iOS is not currently configured.

## Notifications

`NotificationService` provides plugin initialization, permission request, and cancellation entry points. Android notification permission/channel behavior, timezone-aware scheduling, FCM delivery, foreground presentation, background handling, and tap-to-route behavior need target-device implementation and verification after Firebase project setup. Scheduled notifications and FCM are not claimed as operational yet.

## Environment configuration

`AppConfig` reads compile-time `--dart-define` values. `.env.example` documents the variable names; it is not loaded as a runtime dotenv file. Never put keys or secrets in these values.

## Checks

```powershell
dart format .
flutter analyze
flutter test
```
