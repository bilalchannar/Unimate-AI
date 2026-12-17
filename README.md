# UniMate AI

Your Smart University Companion — an AI-powered academic management and learning application for BS, MS, and PhD students.

This repository is the design-first Flutter foundation. Product screens will be implemented from approved Google Stitch designs as they are supplied.

## Requirements

- Flutter 3.44 or newer (this project was initialized with Flutter 3.47.7)
- Dart 3.12 or newer (detected: 3.13.5)
- Android SDK for Android builds
- iOS is not currently configured; iOS builds require macOS and Xcode.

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

## MVC structure

```text
lib/
  app.dart
  controllers/  auth and screen logic
  models/       student profile data
  routes/       GoRouter configuration
  services/     Firebase, API, notifications, and local preferences
  theme/        colors, text styles, and light/dark themes
  utils/        shared app constants and helpers
  views/        splash, login, signup, and dashboard placeholder
  widgets/      reusable input, button, and layout widgets
```

`main.dart` initializes Firebase before opening the app. Views use `AuthController` for authentication actions and `FirebaseService` for Firebase calls. Routes are centralized in `routes/app_routes.dart`.

## Dependencies

GoRouter, Dio, SharedPreferences, Flutter Secure Storage, Flutter SVG, Intl, Firebase Core/Auth/Firestore/Messaging, Google Sign-In, Flutter Local Notifications, Connectivity Plus, Image Picker, File Picker, and Path Provider. Versions are resolved in `pubspec.lock` for the installed Flutter/Dart SDK.

## Firebase setup

Android is currently the configured target. The Android Firebase app file belongs at `android/app/google-services.json`; it is ignored by Git because it contains project configuration. The Gradle Google Services plugin is enabled and `main.dart` initializes Firebase from native Android configuration. This project file currently matches project `unimate-ai-afa8f` and application ID `com.unimateai.app`.

Before using authentication, enable **Email/Password** and **Google** providers in Firebase Authentication. From the project root run `cd android; .\gradlew signingReport` and add the debug SHA-1 and SHA-256 fingerprints in Firebase project settings. Then download the refreshed `google-services.json` into `android/app/`. Google Sign-In also needs the Web OAuth client ID provided by Firebase; pass it at run/build time as `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`. The current config has no Google OAuth clients yet, so Google sign-in needs this Console setup before it can be tested.

Firestore profile writes use `students/{uid}` and only create a profile when one does not exist. Review `firestore.rules` and publish those rules in the Firebase Console before enabling profile writes in a live app. The rules file is prepared locally and has not been deployed.

To regenerate or validate configuration through FlutterFire CLI, install the Firebase CLI and FlutterFire CLI, sign in with the account that owns the project, then run:

```powershell
firebase login
dart pub global activate flutterfire_cli
flutterfire configure --project=unimate-ai-afa8f --platforms=android
```

Keep service-account keys and private credentials out of this repository. iOS is not currently configured.

## Notifications

`NotificationService` provides plugin initialization, permission request, and cancellation entry points. Android notification permission/channel behavior, timezone-aware scheduling, FCM delivery, foreground presentation, background handling, and tap-to-route behavior need target-device implementation and verification after Firebase project setup.

## Environment configuration

API URLs and the Google web client ID are passed as compile-time `--dart-define` values. `.env.example` documents variable names; it is not loaded as a runtime dotenv file. Do not put private keys or service account credentials in the project.

## Checks

```powershell
dart format .
flutter analyze
flutter test
```
