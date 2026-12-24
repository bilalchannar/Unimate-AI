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

For Chrome, the AI features need the backend on port 8001 and its CORS_ORIGINS set. Follow "Run in Chrome" in backend/README.md.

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
  services/     Supabase, API, notifications, and local preferences
  theme/        colors, text styles, and light/dark themes
  utils/        shared app constants and helpers
  views/        splash, login, signup, and dashboard placeholder
  widgets/      reusable input, button, and layout widgets
```

`main.dart` initializes Supabase before opening the app. Views use `AuthController` for authentication actions and `AccountService` for Supabase Auth calls. Routes are centralized in `routes/app_routes.dart`.

## Dependencies

GoRouter, Dio, SharedPreferences, Flutter Secure Storage, Flutter SVG, Intl, Supabase Flutter, Google Sign-In, Flutter Local Notifications, Connectivity Plus, Image Picker, File Picker, Flutter Math Fork, and Path Provider. Versions are resolved in `pubspec.lock` for the installed Flutter/Dart SDK.

## Supabase setup

The Android target is com.unimateai.app. The development project already has the schema. Apply supabase/records.sql once on a new project. Flutter and FastAPI must use the same SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY. Only publishable keys belong in the client.

Keep email confirmation enabled. Allow com.unimateai.app://auth-callback in Auth URL Configuration. Open confirmation and password recovery emails on the Android device that requested them. Configure custom SMTP before distributing the app to external students. For native Google sign-in, enable Google in Supabase Auth and register the matching web and Android clients. Keep OAuth secrets in the provider dashboard.

The new_student trigger creates one profile at signup. All academic records use student_records keyed by owner_id, kind and record_id. RLS and the invoker-only merge function scope writes to the signed-in user. Private unimate-files paths start with the user ID. Profile images use signed links and PDFs download through the authenticated client. The old Firebase rules are historical and unused.

The optional live Flutter test expects UNIMATE_QA to point outside Git to a JSON array containing two disposable confirmed accounts with email and password fields. The first must be named UniMate QA. It modifies that profile and its avatar. Never point this test at personal accounts.

## Notifications

`lib/services/reminders.dart` decides which reminders there are, and `NotificationService` keeps the device in step with them after every change to the planner, study plan, settings or account.

- Assignments, quizzes and exams: 24, 12, 6, 2 and 1 hour before the deadline (on by default).
- Study plan blocks: 10 minutes before. Classes: 15 minutes before (both off by default).

Android delivers them while the app is closed. The iOS code is there but has not been tried on a device. Android asks for notification permission once a deadline exists; exact timing needs "Alarms & reminders", otherwise reminders can be a few minutes late. A browser cannot schedule notifications, so on the web they arrive while UniMate is open in a tab, and a reminder missed in between is shown on the next visit.

## Languages

The app is available in English, Urdu (right to left) and Roman Urdu. Wrap every text on screen in `tr('English text')` from `lib/l10n/tr.dart` and add it to `lib/l10n/urdu.dart` and `lib/l10n/roman_urdu.dart`; `test/translations_test.dart` fails if one is missing. Saved values such as task types stay in English and are translated when shown.

## Environment configuration

API URLs and the Google web client ID are passed as compile-time `--dart-define` values. `.env.example` documents variable names; it is not loaded as a runtime dotenv file. Do not put private keys or service account credentials in the project.

## Checks

```powershell
dart format .
flutter analyze
flutter test
```
