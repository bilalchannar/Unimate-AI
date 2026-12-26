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

Get a key from [Google AI Studio](https://aistudio.google.com/apikey). Open D:\Downloads\unimate_ai\backend\.env and paste it on line 1 after GEMINI_API_KEY=. Keep GEMINI_MODEL=gemini-3.5-flash-lite. Keep CORS_ORIGINS empty for native Android. Browser clients require explicit comma-separated origins, see Run in Chrome below. Each student may send REQUESTS_PER_MINUTE (10) and REQUESTS_PER_DAY (200) AI requests, two at the same time. GEMINI_TIMEOUT_SECONDS is 75. A wrong value stops the server at the start with a clear message. System environment values take precedence. Keep secrets out of Flutter and Git.

```powershell
Set-Location D:\Downloads\unimate_ai\backend
.\.venv\Scripts\python.exe -m uvicorn main:app --host 127.0.0.1 --port 8000 --no-access-log
```

Restart after edits with Ctrl+C and the same command. Leave this terminal running.

- http://127.0.0.1:8000/health says that the server is running.
- http://127.0.0.1:8000/ready says whether it can answer students: a Gemini key is set and Supabase can be reached. It does not test the key, because that would use up quota.

## Supabase and Android

Flutter sends its current Supabase access token. FastAPI checks the issuer, audience and expiry of the token, then has Supabase verify the access token and return its user. A previously issued token may remain valid until expiry after logout. Only the user ID that comes out of this is used, never one from the request. SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY default to the development project. Keep them aligned with Flutter. The backend needs no service role key, except to take payments.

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

Repeat adb reverse after reconnecting. Requests send selected messages, academic context or extracted text to Google. The backend keeps no permanent PDF copy. Use only material you have permission to share.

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

For a demo, use `flutter run -d web-server --profile --web-hostname localhost --web-port 7357` and open http://localhost:7357 in Chrome once the window says that the app is being served. It is faster than a debug run. A `--release` run always uses the production settings, so its AI features need a server with https.

Add http://localhost:7357 to the redirect URLs in Supabase Auth URL Configuration for Google sign-in and email links.

## Plans and test payments

UniMate has three plans: Free, Plus and Pro. Prices and limits are rows of `public.plans` in Supabase. The backend checks them before each AI answer and counts the answer afterwards. A failed answer is not counted. Until the SQL below has been run, nothing changes: every student may use everything, and the Plans screen says that plans are not available yet.

1. Make a backup of the Supabase project. Then run `supabase/hardening.sql` and after it `supabase/plans.sql` in its SQL editor. Existing records stay as they are.
2. Open an account at https://sandbox.api.getsafepay.com. It is free, separate from a live account and needs no business papers.
3. In the sandbox open Developers > API. Put the public key into `SAFEPAY_API_KEY` and the secret key into `SAFEPAY_SECRET_KEY` in `backend/.env`.
4. In Supabase open Project Settings > API Keys and put a secret key into `SUPABASE_SECRET_KEY` in `backend/.env`. It can change everything in the database. Never put it into the app, the chat or Git.
5. Restart the backend, open Settings > Plans in the app and pay with card number 4456 5300 0000 1005, any later expiry date and any three digits. More cards: https://safepay-docs.netlify.app/developers/safepay/test-cards

What happens: the backend opens a payment at Safepay and saves it as pending. The student pays on the page of Safepay and comes back to the app. The app then asks the backend, and the backend asks Safepay. Only when Safepay says that the full amount was paid does the plan start. A payment covers one month or a semester of five months. Nothing renews by itself, and refunds do not end a plan.

An app on Google Play has to sell plans through Google Play Billing instead. The plans and limits stay the same, only the payment part changes. Payments that arrive while the student never opens the app again are found on the next visit to Plans, up to seven days later.

## Put it on a server

Nothing is deployed yet. The host has to run Python 3.13 and give the server an https address.

1. Install only requirements.txt. requirements-dev.txt adds the test tools.
2. Set the variables below in the host's own settings, not in a file that is copied along.
3. Start one worker, without --reload:

```powershell
python -m uvicorn main:app --host 0.0.0.0 --port 8000 --no-access-log --no-server-header --timeout-graceful-shutdown 30
```

4. Put it behind a proxy or load balancer that ends https, refuses bodies over 11 MB, limits requests per address and waits at least 150 seconds for an answer.
5. Point the liveness check at /health and the readiness check at /ready. Do not use /ready for restarts: it also turns red when Supabase is down.
6. Give it at least 2 GB of memory. Two PDFs are read at the same time, and on Linux each reader is stopped at 1 GB.
7. Build the app with PROD_API_BASE_URL=https://your-host/api/v1.

| Variable | Needed | Meaning |
| --- | --- | --- |
| GEMINI_API_KEY | yes | Secret. Restrict it to the Gemini API and set a budget in Google Cloud. |
| GEMINI_MODEL | yes | For example gemini-3.5-flash-lite |
| APP_ENV | yes | production |
| CORS_ORIGINS | for the web app | Full https addresses, separated by commas |
| SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY | for another project | Must be the same as in the app |
| REQUESTS_PER_MINUTE, REQUESTS_PER_DAY, GEMINI_TIMEOUT_SECONDS | no | Limits, see above |
| SAFEPAY_API_KEY, SAFEPAY_SECRET_KEY, SUPABASE_SECRET_KEY | to sell plans | Secret. All three or none. See "Plans and test payments" |
| SAFEPAY_ENVIRONMENT | to sell plans | sandbox or production. A production server refuses sandbox, or anyone could start a plan with a test card |
| PUBLIC_URL | to sell plans | The https address of this server, for the way back from the payment page |

The limits are counted inside the process. A restart sets them to zero, and a second worker or server counts for itself. Move them to a shared store such as Redis before using more than one.

The log has one line of JSON for each request: time, path, status, duration and an ID that the answer also carries as X-Request-ID. It never has a token, a student's ID or anything a student wrote.

Production rejects loopback origins and local Supabase endpoints. Use APP_ENV=production explicitly. Only development and production are recognized. Run one worker behind HTTPS with access logging disabled or redacted. Concurrent readiness probes share one account check per 15-second cache interval. Readiness does not exercise Gemini.

## Verify

Install the test tools with .\.venv\Scripts\python.exe -m pip install -r requirements-dev.txt. Run .\.venv\Scripts\python.exe -m pytest -q from backend for offline tests. Live tests require a working key and Supabase session. Sign in, add a course and deadline, and use a small text PDF. All POSTs below use /api/v1/ai/ and Authorization Bearer with a Supabase access token. Send JSON for chat and study-plan. Use multipart for materials/process with courseId, courseName, resourceName, mode and file or topic.

| POST route | Live check |
| --- | --- |
| chat | Ask a question and follow-up in English, Urdu and Roman Urdu. Clear history. |
| study-plan | Regenerate with six available hours. Check course IDs, priorities and class conflicts. |
| materials/process with summary | Upload a PDF. Compare short and detailed summaries, key points and definitions. |
| materials/process with notes | Try a PDF and a typed topic. Save notes and reopen them. |
| materials/process with mcq | Choose count and difficulty. Check four choices, timer, submission, explanations and scores. |

Use unlocked PDFs up to 10 MiB, 100 pages and 120,000 extracted characters. Run OCR externally for image scans. A 401 means sign in again, 402 that the plan of the student does not allow more, 408 that the whole request took too long, 413 that it was too large, 415 that the content type is unsupported, 422 indicates invalid input, 429 means retry later, 502 indicates provider or output errors, 503 indicates a busy provider, missing configuration or verification service failure and 504 indicates a generation timeout.
