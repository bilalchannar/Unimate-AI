# UniMate AI Android backend

The local folder is D:\Downloads\unimate_ai\backend. FastAPI handles JSON and multipart uploads. main.py contains the routes, Supabase session verification and Google GenAI calls. schemas.py validates requests and responses with Pydantic. pdf_text.py extracts text with pypdf in a separate process. test_api.py uses isolated fixtures.

## Start in PowerShell

Python 3.13 was used locally. The environment is already installed on this machine. For a fresh checkout run

```powershell
Set-Location D:\Downloads\unimate_ai\backend
py -3.13 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r requirements.txt
if (!(Test-Path .env)) { Copy-Item .env.example .env }
```

Get a key from [Google AI Studio](https://aistudio.google.com/apikey). Open D:\Downloads\unimate_ai\backend\.env and paste it on line 1 after GEMINI_API_KEY=. Keep GEMINI_MODEL=gemini-3.5-flash-lite. Keep CORS_ORIGINS empty for native Android. Browser clients require explicit comma-separated origins, see Run in Chrome below. REQUESTS_PER_MINUTE defaults to 10 per authenticated user per process and GEMINI_TIMEOUT_SECONDS to 75. System environment values take precedence. Keep secrets out of Flutter and Git.

```powershell
Set-Location D:\Downloads\unimate_ai\backend
.\.venv\Scripts\python.exe -m uvicorn main:app --host 127.0.0.1 --port 8000 --no-access-log
```

Restart after edits with Ctrl+C and the same command. Visit http://127.0.0.1:8000/health and check keyConfigured. This checks presence only. Leave this terminal running.

## Supabase and Android

Flutter sends its current Supabase access token. FastAPI verifies it with the configured project's Auth user endpoint and uses the returned user ID for rate limiting. SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY default to the development project. Keep them aligned with Flutter. The backend needs no service role key.

In a second PowerShell window start one Android emulator or attach a USB debugging phone and authorize the computer.

```powershell
Set-Location D:\Downloads\unimate_ai
flutter pub get
flutter devices
```

For an emulator use the default http://10.0.2.2:8000/api/v1 with this command

```powershell
flutter run --dart-define=GOOGLE_SERVER_CLIENT_ID=561376071543-7i0f82u8lsghc1u4l1dfeplee5b9s5o4.apps.googleusercontent.com
```

For a physical phone use Android SDK platform-tools and run

```powershell
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=DEV_API_BASE_URL=http://127.0.0.1:8000/api/v1 --dart-define=GOOGLE_SERVER_CLIENT_ID=561376071543-7i0f82u8lsghc1u4l1dfeplee5b9s5o4.apps.googleusercontent.com
```

Repeat adb reverse after reconnecting. For deployment use HTTPS, set APP_ENV=production and PROD_API_BASE_URL=https://your-host/api/v1 with --dart-define at build time. Configure ingress size and timeout limits, shared rate limiting across workers and memory limits for PDF processing. Avoid logging tokens or request bodies. Requests send selected messages, academic context or extracted text to Google. The backend keeps no permanent PDF copy. Use only material you have permission to share.

## Run in Chrome

The web app on localhost calls http://127.0.0.1:8001/api/v1, and the backend must allow its address. Start the backend on port 8001 with the origin set for this window only. The .env file can stay as it is.

```powershell
Set-Location D:\Downloads\unimate_ai\backend
$env:CORS_ORIGINS = 'http://localhost:7357'
.\.venv\Scripts\python.exe -m uvicorn main:app --host 127.0.0.1 --port 8001 --no-access-log
```

In a second PowerShell window start the app on the same port as the allowed origin.

```powershell
Set-Location D:\Downloads\unimate_ai
flutter run -d chrome --web-hostname localhost --web-port 7357
```

Add http://localhost:7357 to the redirect URLs in Supabase Auth URL Configuration for Google sign-in and email links.

## Verify

Run .\.venv\Scripts\python.exe -m pytest -q from backend for offline tests. Live tests require a working key and Supabase session. Sign in, add a course and deadline, and use a small text PDF. All POSTs below use /api/v1/ai/ and Authorization Bearer with a Supabase access token. Send JSON for chat and study-plan. Use multipart for materials/process with courseId, courseName, resourceName, mode and file or topic.

| POST route | Live check |
| --- | --- |
| chat | Ask a question and follow-up in English, Urdu and Roman Urdu. Clear history. |
| study-plan | Regenerate with six available hours. Check course IDs, priorities and class conflicts. |
| materials/process with summary | Upload a PDF. Compare short and detailed summaries, key points and definitions. |
| materials/process with notes | Try a PDF and a typed topic. Save notes and reopen them. |
| materials/process with mcq | Choose count and difficulty. Check four choices, timer, submission, explanations and scores. |

Use unlocked PDFs up to 10 MiB, 100 pages and 120,000 extracted characters. Run OCR externally for image scans. A 401 means sign in again, 422 indicates invalid input, 429 means retry later, 502 indicates provider or output errors, 503 indicates a busy provider, missing configuration or verification service failure and 504 indicates a generation timeout.
