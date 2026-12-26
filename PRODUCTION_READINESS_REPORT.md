# UniMate production readiness

## 1. Decision on 25 December 2026

**Hold production distribution.** Base revision `f52e5dd`, local working tree at `D:/Downloads/unimate_ai`. No deployment, live SQL changes, pushes or production signing. The earlier report below is retained for comparison. This section supersedes its build, test and configuration claims.

### Scope and changes

Flutter screens use MVC controllers, account and record services, Supabase Auth, PostgREST and private Storage. Gemini requests go through Dio to FastAPI, which verifies the Supabase token with the project and forwards validated material. Firebase Admin, Firestore and Firebase Storage are outside the active stack. Google OAuth still uses Google Cloud. Review references were [OWASP MASVS](https://mas.owasp.org/MASVS/) and [API Security Top 10](https://owasp.org/API-Security/editions/2023/en/0x11-t10/). This is a targeted engineering review, without formal certification.

All paths below are relative to the project root.

| Finding | Change |
| --- | --- |
| Missing signing setup silently used a debug key | `android/app/build.gradle.kts` removes the fallback and checks the release task. `android/app/src/release/AndroidManifest.xml` explicitly forbids cleartext. |
| Release environment override could enable development endpoints | `lib/utils/app_constants.dart` forces production in release. `lib/utils/helpers.dart` checks common loopback and emulator addresses, embedded credentials, queries and fragments. |
| Expired tokens had a 30-second local grace period. Invalid media could reach body parsing. | `backend/main.py` rejects expired and nonfinite expiry before remote verification, unsupported content types and repeated form fields. Production rejects local origins and invalid environment names stop startup. `backend/test_api.py` covers these cases. |
| Each request scanned every active user and the current day's history. Simultaneous readiness probes duplicated requests. | `backend/main.py` sweeps idle users once per minute, checks the Nth latest timestamp, shares readiness checks and closes provider connections on exceptional shutdown. Twelve concurrent probes made one lookup in the test. |
| Course checks retrieved full payloads and file duplicate checks fetched every matching course resource | `lib/services/student_store.dart`, `course_service.dart` and `resource_service.dart` select one ID with server-side filters. Removed the superseded collection limit helper. The database unique index remains the course safeguard. Simultaneous identical uploads can still race. |
| A missing JSON UID could satisfy a nullable SQL check | `supabase/hardening.sql` requires a matching profile UID on future writes. Existing rows are preserved. `supabase/tests/rules_test.js` tests missing, null and foreign UIDs. This change is local only. |
| Stale recovery state and protected routes after session loss | `lib/main.dart` refreshes route guards and clears recovery/photo state on sign-out. `lib/services/account_service.dart` also resets state offline. `lib/controllers/study_chat_controller.dart` checks ownership after asynchronous storage access and resets sending state on persistence failure. |
| New API errors required localization | `lib/l10n/urdu.dart` and `lib/l10n/roman_urdu.dart` include both messages. No screen redesign or runtime dependency change. |

### Verification this run

- Flutter dependency resolution succeeded. Fourteen packages had newer versions outside constraints. Dart outdated JSON showed no affected current advisory flags. Python pip check passed and pip-audit reported no known issues across 44 installed pins. Local rule-test npm install reported zero vulnerabilities. No Android transitive vulnerability scan was performed.
- Backend pytest passed 64 tests including all routes, missing and malformed tokens, mocked signed-in responses, quotas, concurrency, invalid inputs, provider failures and PDF limits. Temporary production-mode Uvicorn returned 200 on both health routes and 401 without credentials on all three POSTs. Supabase health was reachable. Readiness checks configuration only for Gemini. The process was shut down.
- Eleven local PostgreSQL rule checks passed. Storage service behavior is simulated. No live policy inspection or deployment. Git ignored backend/.env, signing files and google-services.json. A scoped signature scan across nine reachable commits identified a historical Firebase client key in lib/config/firebase_config.dart. No private key or OAuth secret matched those patterns. This scan cannot establish absence of every secret.
- Initial analyzer run flagged two missing braces. Initial Flutter tests failed on missing Urdu and Roman Urdu translations. Both were corrected and rerun. The QA file specified by UNIMATE_QA was unavailable and adb listed no devices.
- Final flutter analyze passed. Flutter tests passed 72 with one live test skipped. With synthetic 100 ms latency, the dashboard issued five requests concurrently in 204 ms. The list built eight of 1,000 resource cards and search took 335 ms in the widget harness. Three course rebuilds generated zero requests and a timer tick rebuilt two widgets. These timings include concurrent build load and do not establish on-device frame rates.
- flutter build apk --debug --no-pub succeeded at build/app/outputs/flutter-apk/app-debug.apk (230,220,519 bytes). Scanning decompressed entries found no configured Gemini key and no .env, JKS, keystore, key.properties or google-services.json filenames. Gradle warned about Android SDK XML version skew. Align command-line tools before release.
- The offline :app:preReleaseBuild task failed as intended with missing android/key.properties. No release build was attempted without signing credentials. The existing app-release.apk is stale and must not be distributed. Release size and signed manifest still require verification.

### Feature coverage and release gates

| Area | Evidence and outstanding verification |
| --- | --- |
| Startup, sign-in, signup, recovery, Google, setup, logout | Startup retry, login/signup rendering and offline logout tests. Still need live redirects, account switching, email delivery, recovery links and profile setup. |
| Dashboard, courses, class timetable, planner, attendance, grades, profile, settings | Local HTTP fixtures, widget and calculation tests cover loading, course tab reuse, weekly classes, reminders, attendance, GPA and photo caching. Verify real saves, edits, empty/error states, dark mode and cross-device sync. |
| Resources, exams, quiz, tutor and study plan | Automated pagination, lazy rendering, quiz timer/scoring, chat ownership, saved material and scheduling checks. Backend generated answers use fixtures. Verify real uploads, exam navigation, summary, notes, MCQs, tutor and study plan with an authenticated QA account. |

No end-to-end device or browser walkthrough was performed in this run. Do not infer live success from the older walkthrough. Retest session expiry across tabs and release links on Android. Profile startup, frame times, memory, PDF limits on Linux and sustained traffic on target hardware remain unmeasured. A previously issued token can remain usable until expiry. Configure short appropriate session lifetimes. In-process rate limits require one worker plus external proxy limits. Use sections 13 through 16 below for deployment settings and the remaining checklist. Review stored chat, privacy, export, deletion and file cleanup before public use.

### Plans and payments, 26 December 2026

Added in the working tree: the Free, Plus and Pro plans, monthly AI limits, test payments with Safepay, notes and summaries as a PDF, and a weekly AI report.

- **Who decides:** `supabase/plans.sql` holds plans, use, payments and subscriptions. Students can read their own plan and count their own use, nothing else. Only the backend, with the Supabase secret key, records a payment, and only Safepay's own answer for the full amount starts a plan.
- **Tested locally:** 21 database checks and 86 backend tests, and the way from Free to Plus in Chrome with the real SQL, a stand-in for Safepay and prepared AI answers.
- **Not tested:** the real Safepay sandbox, because it needs an account and keys. The way back from the payment page on a real phone. `plans.sql` has not been run on the live project.
- **Before selling plans:** Google Play requires Google Play Billing for this app. A sale outside Google Play needs a live Safepay account, a webhook as a second way to notice a payment, and a rule for refunds. A refund does not end a plan by itself.

## Earlier audit notes from 24 December 2026

## 2. Original issues

The most important ones that were found, and where they are fixed:

| Issue | Fixed in |
| --- | --- |
| The dashboard sent six requests one after the other | `lib/controllers/dashboard_controller.dart` |
| The quiz clock drew the whole quiz again every second | `lib/views/quiz_screen.dart` |
| A course tab loaded its data again on every redraw | `lib/views/course_detail_screen.dart` |
| Requests to Supabase could wait for ever on a bad connection | `lib/config/supabase_config.dart`, `lib/services/account_service.dart`, `lib/services/resource_service.dart` |
| If the start failed, the app stayed on an empty screen | `lib/main.dart`, `lib/app.dart` |
| Logging out offline showed an error and left the AI chat on the phone | `lib/services/account_service.dart` |
| A private network address of the developer's computer was the default server | `lib/utils/app_constants.dart`, `lib/utils/helpers.dart` |
| A release was built with development settings unless told otherwise | `lib/utils/app_constants.dart` |
| One account could send 14,400 AI requests a day | `backend/main.py` |
| The process that reads PDFs could see the Gemini key | `backend/main.py` |
| Android copied the sign-in and the AI chat into the phone's cloud backup | `android/app/src/main/AndroidManifest.xml` |
| The file store accepted any type and size from a changed app | `supabase/hardening.sql` (**not applied yet**) |
| Messages from the backend were in English in the Urdu app | `lib/l10n/urdu.dart`, `lib/l10n/roman_urdu.dart` |

## 3. Performance problems fixed

Measured with the same tests (`test/loading_test.dart`) on the old and the new code. Each request to the local test server took 100 ms.

| Measurement | Before | After |
| --- | --- | --- |
| Dashboard, time to load | 664 ms, one request at a time | 154 ms, five at once |
| Library with 1,000 files, cards drawn | 100 | 8 |
| Library with 1,000 files, one search | 433 ms | 154 ms |
| Course tab, requests for three redraws | 3 | 0 |
| Quiz, widgets built again each second | 610 | 2 |
| Requests for the profile photo link, outside the profile screen | 1 each time | 0 |
| Backend, new connections for each AI request | about 255 ms | opened once at the start |
| Logo files in the app | 635 KB | 212 KB |

The times come from a computer, not from a phone. The counts are the reliable part.

## 4. Vulnerabilities fixed

None of these was seen being used by anyone. The database rules already kept students apart before this work.

| Problem | Risk | Now |
| --- | --- | --- |
| No daily limit for AI requests | One account uses up the Gemini budget | 200 a day, 10 a minute, two at the same time. A new sign-in does not reset it |
| The PDF process inherited all secrets | A PDF that breaks the reader could reach the Gemini key | It gets no secrets, 15 seconds, and 1 GB on Linux |
| Every route accepted uploads of 10 MB | Memory use by large bodies | Only the study material route. 256 KB elsewhere |
| A stalled upload kept its place | A few slow connections block everyone | The whole request ends after 135 seconds |
| CORS accepted any value, also `*` | Any website may call the API | Only full addresses, and only https in production. The server refuses to start otherwise |
| Tokens were only checked by Supabase | Wrong tokens cost a request to Supabase | Issuer, audience and expiry are checked first, then the signature by Supabase. Anonymous users are refused |
| No size or type limit in the file store | A changed app fills the store | `hardening.sql`: 10 MB, PDF, PNG and JPEG (**not applied yet**) |
| `TRUNCATE` and other unused rights on the records table | `TRUNCATE` ignores row rules | `hardening.sql` takes them away (**not applied yet**) |
| Sign-in and chat in Android backups | A copy of the session leaves the phone | Backup and device transfer are off |
| Downloaded PDFs stayed on the phone | Others who use the phone can find them | Previews are deleted when closed, the rest at the next start |

## 5. Dead code removed

Each file was checked for imports, routes, tests and text references first. Git still has them.

- `lib/services/storage_service.dart`
- `lib/theme/app_text_styles.dart`
- `lib/widgets/custom_appbar.dart`, `custom_card.dart`, `custom_textfield.dart`, `loading_widget.dart`
- `firestore.rules`, `storage.rules`: there is no Firebase project configuration left
- Unused names in `api_service.dart`, `account_service.dart`, `auth_controller.dart`, `app_routes.dart` and `app_colors.dart`

## 6. Dependencies

| | Packages |
| --- | --- |
| Removed from the app | `connectivity_plus`, `flutter_secure_storage`, `path_provider` (nothing used them) |
| Removed from `backend/requirements.txt` | direct pins of `google-auth` and `cryptography` (the packages that need them still install them); `pytest` moved to `requirements-dev.txt` |
| Updated | None. There was no security reason, and every update can break something |
| Added | None in the app or the backend. `@electric-sql/pglite` only for the database rule tests |

`flutter_pdfview` has a new major version (2.8.0). Try it on a phone before updating.

## 7. Backend optimizations

All in `backend/main.py`:

- One HTTP client and one Gemini client for the life of the server, closed at the end.
- Sign-in checks no longer occupy a thread each. At most 20 run at once, and they no longer take the places of AI requests.
- At most 8 AI requests and 2 PDF readers at the same time. More are told to try again.
- Gemini is asked again only when it is overloaded (503), at most twice, after 1 and 3 seconds. All of it must fit in the time limit.
- One line of JSON for each request, with an ID that the answer also carries. No tokens, student IDs or texts.
- `/health` (running) is separate from `/ready` (Gemini key set and Supabase reachable).
- Wrong settings stop the server at the start with a clear message.

## 8. Flutter optimizations

- Start: settings, dates and Supabase load at the same time, and the profile loads while the logo shows. Google sign-in is prepared only when it is used.
- Requests that do not depend on each other run at the same time (dashboard, profile, study plan, AI context, academic record).
- The newest study plan is asked for alone, not picked from all plans.
- The library builds only the cards on screen.
- Profile photos are made smaller before the upload (1024 px) and in memory (256 px).
- One connection pool for all AI requests.
- Reading has a limit of 12 seconds and is tried twice. Saving is never repeated on its own.

Already fine, left as it was: lists load in pages of 200, controllers and timers are disposed, and state stays in `setState`.

## 9. Supabase security review

**Checked and good** (`supabase/records.sql`): every table row belongs to one student, and row rules apply to reading, adding, changing and deleting. Files are private and live in a folder with the student's ID. Nobody gets in without signing in; this was also confirmed on the live project with one read-only request, which was refused. The app and the backend hold only the publishable key. There is no service role key anywhere.

**Changed, only local:** `supabase/hardening.sql`. It changes no saved data and can be run again safely. Nothing on the live project was changed.

**Tests:** `supabase/tests/rules_test.js` runs both files in a real PostgreSQL inside Node.js. Supabase's own services are imitated there, so the final proof is the live test in section 16.

**Personal data the app collects**

| Data | Where it is |
| --- | --- |
| Name, email, university, department, degree, semester, student ID, photo | Supabase |
| Courses, classes, tasks, attendance, grades, GPA | Supabase |
| Uploaded PDFs, saved notes and summaries, quizzes and results | Supabase |
| AI chat | Only on the device, deleted when logging out |
| Question, chosen course information, text of a PDF | Sent to Google Gemini for the answer. The backend keeps none of it |

**Missing privacy functions**

- A student cannot delete the account in the app. Google Play requires this for apps with accounts. The database already deletes the records when an account is deleted, but not the files.
- A student cannot download their own data.
- The privacy policy is a short text inside the app. Google Play needs a full one on a public web page, with a contact address.

## 10. Android security review

| Point | Result |
| --- | --- |
| Permissions | Internet, exact alarms, start after a reboot, vibration, notifications. All are used by the app. The Google sign-in library adds the two fingerprint permissions. Network state is gone, together with `connectivity_plus` |
| Cleartext traffic | Not allowed in the release |
| Exported parts | The main screen, for the launcher and the sign-in link. Two parts of Google libraries are also open, but only to the system |
| Sign-in link | `com.unimateai.app://auth-callback`. Another app could claim the same address, but the code in the link is useless without the secret that stays in this app (PKCE) |
| Backup | Turned off, `android/app/src/main/res/xml/data_extraction_rules.xml` |
| Stored sign-in | In the app's private storage, not encrypted by the app itself. Good on a normal phone, readable on a rooted one |
| Release signing | `android/app/build.gradle.kts` reads `android/key.properties` if it exists. Git ignores this file and every keystore. **No key was created** |
| Secrets in the APK | None. The release was searched for the real Gemini key, other keys and development addresses. The old release still had the address of the developer's computer in it |

## 11. Historical tests on 24 December only

| Check | Result |
| --- | --- |
| `flutter analyze` | No issues |
| `flutter test` | 71 passed, 1 skipped (`supabase_live_test.dart`, it needs live accounts) |
| Backend, `pytest` | 55 passed |
| Database rules | 10 passed |
| Known problems in 133 Dart packages (osv.dev) | None |
| Known problems in 44 Python packages (pip-audit) | None |
| Secrets in the files of the repository | None |
| Secrets in the Git history | One old Firebase web key, see section 13 |

**In Chrome**, with the real app and the real backend, but with a local stand-in for Supabase and prepared answers in place of Gemini. No errors in the console:

- Sign in, sign up, confirmation link, profile setup, password reset, log out, and protected screens after logging out.
- Dashboard, courses (add), course details, class timetable, planner (mark as done), attendance, GPA (3.50 for A and B with equal hours), profile, photo, settings, dark mode, Urdu.
- Quiz: clock, formulas, submitting with an unanswered question, and the score.
- AI chat, study plan, and notes, summary and MCQs from an uploaded PDF. A false PDF was refused.
- Supabase down, AI server down and limit reached: a clear message each time, and "Try again" works.

**Against the running backend:** no token, a broken token, an expired one, another issuer, another audience, a changed student ID and a signed-out token all got 401. A body that is too large got 413, the request after the tenth in a minute 429, and a foreign website no CORS permission.

**Only in automated tests:** Gemini timeout and quota, damaged PDFs, many requests at once.

## 12. Historical builds on 24 December only

| Build | Result |
| --- | --- |
| `flutter build apk --debug` | Built, 219.6 MB |
| `flutter build apk --release` | Built, 76.8 MB, signed with the debug key |

The release was 77.5 MB before. It holds the code for three kinds of processors. A student who gets it through Google Play (`flutter build appbundle`) downloads only one of them, about 27.5 MB. The app bundle itself was not built.

## 13. Remaining risks

- **The limits are counted in the memory of one server.** A restart resets them, and a second server counts for itself.
- **The memory limit for PDFs works only on Linux** and could not be tried on this computer.
- **The old Firebase web key** is in the history of the public repository (`6231808`, removed in `7ca172f`). It is not the Gemini key. If the old project still exists, review API restrictions and usage before retiring any key. Keep the Google OAuth project intact.
- **A student can change the app and write strange values into their own records.** They cannot reach those of others.
- **No crash reports.** Problems on the phones of students will not be seen.
- **Supabase's own email service** sends only a few emails an hour. Sign-up will fail for a whole class without another SMTP service.
- **iOS** is not set up.

## 14. Production environment variables

Backend, in the settings of the host:

| Variable | Value |
| --- | --- |
| `GEMINI_API_KEY` | Secret |
| `GEMINI_MODEL` | For example `gemini-3.5-flash-lite` |
| `APP_ENV` | `production` |
| `CORS_ORIGINS` | https address of the web app. Empty if there is only the Android app |
| `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` | Only for another Supabase project than the present one |
| `REQUESTS_PER_MINUTE`, `REQUESTS_PER_DAY`, `GEMINI_TIMEOUT_SECONDS` | Optional: 10, 200 and 75 |

App, as `--dart-define` when building:

| Name | Value |
| --- | --- |
| `PROD_API_BASE_URL` | `https://your-host/api/v1` |
| `GOOGLE_SERVER_CLIENT_ID` | Web client ID for Google sign-in |
| `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` | Only for another project |

`FIREBASE_PROJECT_ID` in the local `backend/.env` is no longer read and can be deleted.

## 15. Manual deployment steps

- [ ] Run `supabase/hardening.sql` in the Supabase SQL editor, after a backup
- [ ] Set up an SMTP service in Supabase
- [ ] Restrict the Gemini key to the Gemini API and set a budget
- [ ] Review restrictions on the legacy Firebase web key without disrupting OAuth
- [ ] Choose a host with https and start the backend as described in `backend/README.md`
- [ ] Limit requests per address and body size at the proxy
- [ ] Create the upload key and `android/key.properties` as described in `README.md`, and keep a backup
- [ ] Register the SHA-1 of that key, and later the one of Google Play, for Google sign-in
- [ ] Add account deletion in the app
- [ ] Publish a privacy policy on a web page
- [ ] Build with `PROD_API_BASE_URL` and test on a phone (section 16)
- [ ] Upload the app bundle to an internal test in Google Play first

## 16. What needs a real device or live access

None of this was tested, and none of it should be taken as working:

- Anything on a real Android phone: start time, scrolling, memory, back button, file picker, PDF preview, reminders while the app is closed and after a restart.
- Google sign-in.
- Real emails for confirmation and password reset, opened on a phone.
- Real answers from Gemini, their quality and their cost.
- `test/supabase_live_test.dart`, which needs two test accounts on the live project.
- The backend on Linux, and under the load of many students.
- `hardening.sql` on the live project.
