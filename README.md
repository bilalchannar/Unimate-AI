# UniMate AI

Your Smart University Companion — an AI-powered academic management and learning application for BS, MS, and PhD students.

The Flutter app talks to Supabase (accounts, records and files) and to a small FastAPI server in `backend/`, which holds the Gemini key. What was checked before a release, and what is still missing, is in [PRODUCTION_READINESS_REPORT.md](PRODUCTION_READINESS_REPORT.md).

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

For a phone on a USB cable, run `adb reverse tcp:8000 tcp:8000` and use `http://127.0.0.1:8000/api/v1` as DEV_API_BASE_URL. An address in the local network does not work: the app sends the student's sign-in along, so it only accepts https, or http to this computer itself.

## Build

```powershell
flutter build apk --release --dart-define=PROD_API_BASE_URL=https://your-api-host/api/v1 --dart-define=GOOGLE_SERVER_CLIENT_ID=your-web-client-id
flutter build appbundle --release --dart-define=PROD_API_BASE_URL=https://your-api-host/api/v1 --dart-define=GOOGLE_SERVER_CLIENT_ID=your-web-client-id
```

Release builds always use production settings. For local development use flutter run in debug mode. Without PROD_API_BASE_URL everything works except the AI features, which then say that they are not set up.

### Sign the release

Create the upload key once and keep it, with its password, outside this project and in a backup. Losing it means the app can no longer be updated under the same key.

```powershell
keytool -genkey -v -keystore D:\keys\unimate-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties`. Git ignores this file and every keystore.

```properties
storeFile=D:/keys/unimate-upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

Release packaging stops when this file is missing. Use a debug build for local testing. Google sign-in also needs the SHA-1 of the key that signs the app, from `cd android; .\gradlew signingReport`.

## MVC structure

```text
lib/
  app.dart
  controllers/  auth and screen logic
  models/       students, courses, tasks, quizzes and study plans
  routes/       GoRouter configuration
  services/     Supabase, API, notifications, and local preferences
  theme/        colors and light/dark themes
  utils/        shared app constants and helpers
  l10n/         Urdu and Roman Urdu texts
  views/        one file for each screen
  widgets/      buttons, dialogs and other shared parts
```

`main.dart` initializes Supabase before opening the app. Views use `AuthController` for authentication actions and `AccountService` for Supabase Auth calls. Routes are centralized in `routes/app_routes.dart`.

## Dependencies

GoRouter, Dio, SharedPreferences, Flutter SVG, Intl, Supabase Flutter, Google Sign-In, Flutter Local Notifications, Image Picker, File Picker, Flutter PDFView, Flutter Math Fork, App Links and pdf. Versions are resolved in `pubspec.lock` for the installed Flutter/Dart SDK.

## Supabase setup

The Android target is com.unimateai.app. The development project already has the schema. Apply supabase/records.sql once on a new project, then supabase/hardening.sql. The second file limits the size and type of saved files and records and takes away rights that the app never uses. It changes no saved data and can be run again safely. supabase/plans.sql comes last and adds the Free, Plus and Pro plans, see "Plans and test payments" in backend/README.md. Flutter and FastAPI must use the same SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY. Only publishable keys belong in the client.

Keep email confirmation enabled. Allow com.unimateai.app://auth-callback in Auth URL Configuration. Open confirmation and password recovery emails on the Android device that requested them. Configure custom SMTP before distributing the app to external students. For native Google sign-in, enable Google in Supabase Auth and register the matching web and Android clients. Keep OAuth secrets in the provider dashboard.

The new_student trigger creates one profile at signup. All academic records use student_records keyed by owner_id, kind and record_id. RLS and the invoker-only merge function scope writes to the signed-in user. Private unimate-files paths start with the user ID. Profile images use signed links and PDFs download through the authenticated client.

The rules are tested in a real PostgreSQL that runs inside Node.js, without an account or a connection to the project:

```powershell
Set-Location supabase\tests
npm install
npm test
```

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

`flutter test` skips the live test unless UNIMATE_QA is set. `test/loading_test.dart` counts requests and drawn widgets against a small server on this computer, so that a screen that becomes slow again fails the test. For the backend see [backend/README.md](backend/README.md), and for the database rules see Supabase setup.
