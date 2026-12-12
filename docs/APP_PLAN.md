# Dev Flow Academy mobile app: master plan

Status as of 2026-12-09. Facts about the backend come from
`docs/reference/MOBILE_API_CONTRACT.md` (read from the code, not run) and product
background from `docs/reference/MOBILE_APP_CONTEXT.md`. Where this plan states an
opinion rather than a fact, it says so.

Sizes are rough effort for one developer: **S** under 2 days, **M** 2 to 5 days,
**L** 1 to 2 weeks. They are guesses, not commitments.

---

## 1. Decisions taken

| # | Decision | Choice | Note |
|---|---|---|---|
| D1 | How paid courses are sold | **Razorpay inside the app** | Carries a store-review risk, see section 3. |
| D2 | Framework | **Flutter** | Riverpod, go_router, Dio, secure storage. |
| D3 | Social sign-in | **Yes: Google, plus Apple on iOS** | Needs backend B5 first. |
| D6 | App id | `com.devflowacademy.app`, name "Dev Flow Academy" | Default, not yet confirmed by you. |
| Env | Backend | **Production only** | No staging exists. See section 7. |
| D4 | Offline lessons in v1 | No (milestone M9) | Recommendation. |
| D5 | Push provider | FCM direct (Android) plus APNs via FCM | Recommendation, decide at M7. |
| D7 | In-app analytics | Firebase Analytics + Crashlytics | Recommendation. |

---

## 2. Where we are

### Built and tested (50 unit and widget tests, `flutter analyze` clean)
- API client: Bearer mode, envelope unwrapping, one shared token refresh, friendly
  messages for wrong password and locked accounts.
- Auth: login, register, forgot password, logout, social sign-in client code.
- Catalogue: home (continue learning), explore (search plus category), course detail.
- Enrolment: free enrol, coupon quote, Razorpay checkout and server verification,
  full-price coupon redemption.
- Learning: course outline with progress, lesson reader (Markdown, images, code, YouTube,
  files), mark complete (sends `courseId`), next and previous, summaries (published and AI
  draft), quizzes (all four question types, attempts only used on tap).
- Notifications list and badge, certificates (PDF download and share), account deletion UI.
- Android and iOS configuration, brand fonts, icon and splash tooling (needs the logo).

### Not built yet
Profile editing and avatar, change password, reset-password deep link, public sample lessons,
course reviews, topics, feedback and contact forms, dark/light switch, gamification,
coding challenges, AI tutor, community, mentorship, subscriptions, push, offline.

### Known gaps in what exists (fix in M1)
- Not verified on a device or emulator at all. Nothing has been run on a phone.
- Reviews, topics, public lessons, badges and others were never covered by the contract.
- The outline screen makes one request per module (see risk R3).
- No pagination on enrolments, notifications or "load more" in explore.
- Lesson content for `EMBEDDED` blocks is skipped, not rendered.

---

## 3. Risks, ranked

**R1. Store payment policy (high, decide now).**
Apple's App Store rules generally require Apple in-app purchase for digital content consumed
in the app, such as recorded courses, and Google Play generally requires Play Billing, with
regional "user choice billing" programmes that include India. Razorpay inside the app for
courses may be **rejected at review or removed later**. Mentorship sessions (a live service
between people) are usually treated differently. I have not checked the current rules and
they change, so verify them before building more checkout work. Options, cheapest first:
1. **Android first with Razorpay**; on iOS show courses you already own and send buyers to
   the website (check Apple's current wording on linking out).
2. Ship Razorpay on both and accept review risk (not recommended for iOS).
3. Add store billing for courses (needs backend B10, store fees, product mapping).
Until you pick, keep the payment code isolated (it is: `features/payments`), and build the
iOS purchase button behind a flag.

**R2. Missing backend pieces block store release.** Account deletion (B1) is mandatory for
both stores. Sign in with Apple is mandatory on iOS if Google sign-in is offered (B5).

**R3. Rate limit is per IP: 100 requests per minute, 20 per minute on auth.** Phones behind
one carrier or Wi-Fi share it. The outline needs 2 + modules requests. Mitigate with caching
(M1) and with the single-call outline (B8).

**R4. Production-only testing.** Every login and payment hits real data and real money.
Mitigate with a local backend (section 7).

**R5. Session lifetime.** Access token 15 min, refresh token fixed 7 days and not rotated, so
every user must log in again every 7 days. A locked account keeps working until then
(backend issue). Plan the login-again experience (M2).

**R6. Timestamps have no time zone** and the server zone is not defined in code. Show dates
(not times) until the backend states the zone.

**R7. Unverified backend behaviours.** Contract items marked "static reading" (upload errors
may be 500, `GET /coding/challenges/{id}` is 405, etc.) were not executed. Verify when we
reach them.

**R8. A user can already own a course and still pay for it again** (create-order does not
check). The app prevents this by checking enrolment first; keep that check.

---

## 4. Backend work (separate repository), by milestone

| ID | Item | Needed for | Priority | Size |
|---|---|---|---|---|
| B1 | `DELETE /users/me` (revoke refresh tokens, anonymise, keep payment records) | Store release (mandatory) | P0 | M |
| B5 | `POST /auth/oauth/google` and `/apple` (ID token verify, reuse `findOrCreateOAuthUser`) | Social sign-in | P0 for D3 | M |
| B3 | `GET /app/config` (min version per platform, maintenance, flags) | Forced updates | P0 | S |
| B4 | `/.well-known/assetlinks.json` and `apple-app-site-association` on nginx | Deep links | P1 | S |
| B8 | `GET /courses/{id}/outline` (modules, lessons, completed flags, progress) | Speed, rate limit | P1 | M |
| B6 | Device tokens plus push sending from `NotificationServiceImpl.send` | Push | P1 | L |
| B-N | Notification events for enrolment, certificate, badge, quiz | Useful notifications (today a learner only gets mentorship ones) | P1 | M |
| B7 | Refresh-token rotation, revoke on password change, status check on refresh | Security | P1 | M |
| B10 | Store billing verification | Only if R1 option 3 | P2 | L |
| B11 | Email verification | Optional | P2 | M |
| B13 | Offline bundle and batch progress | M9 | P2 | M |
| B-fix | Quiz: hide `isCorrect` for IN_PROGRESS attempts and `explanation` before answering; `passed` field; ownership check on mark-read; map `ResponseStatusException` to 400 | Integrity | P1 | S |
| B-sec | Rotate the live keys that ship as defaults in `application.yml` | Security | P0 | S |

The app does not depend on any of these for **M1 to M4**, except B1 and B5 for their features.

---

## 5. Architecture and engineering rules

```
lib/
  core/        config, theme, api client, token store, providers
  shared/      small widgets used by several features
  features/<name>/  models, repository, controller(s), screens   (one folder per area)
```

- **Data flow:** screen -> Riverpod provider -> repository -> `ApiClient`. Screens never touch
  Dio. All JSON parsing lives in the feature's `*_models.dart` and is unit tested.
- **Errors:** repositories throw `ApiException`; screens show `errorText(e)` (the server's
  message). Never branch on `errorCode` (the backend replaces most codes with `BAD_REQUEST`);
  branch on HTTP status, and on exact message only when unavoidable.
- **Auth:** Bearer mode only, never send `X-Requested-With`. One shared refresh on 401.
  Tokens live in the Keychain/Keystore, never in shared preferences.
- **Money:** `price`, `offerPrice` are rupees; Razorpay `amount` is paise. Charge-affecting
  numbers always come from the server. Never compute a price to charge on the client.
- **Untrusted content:** Markdown is rendered natively (no raw HTML), `EMBEDDED` is never
  executed, only http(s) links open.
- **Tests:** every parser has a test written from a contract example; every repository call has
  a request-shape test; screens get widget tests for the main states.
- **Flavors:** `API_BASE_URL` via `--dart-define`; add `dev` and `prod` flavors at M1.
- **Quality gate:** `flutter analyze` and `flutter test` must pass before every commit.

---

## 6. Milestones

Each milestone ends in something you can install and try. Exit criteria are the definition of
done.

### M0. Foundation: DONE
Project, theme, API client, auth, catalogue, checkout, player, quizzes, notifications,
certificates, native config. **Remaining:** real logo (icon/splash), first device run.

### M1. Make it real: run it, harden it (code DONE, device run PENDING)
- [ ] **Run on an Android phone against production with a test account** and fix whatever the
      first real responses break. *Cannot be done from the cloud session; it needs you or a
      machine with a device. Everything below was verified in tests and renders only.*
- [x] Environments: `env/dev.json` (local backend, test payment keys) and `env/prod.json`, run with
      `--dart-define-from-file=env/dev.json`; a "DEV" corner ribbon on non-production builds;
      cleartext http to `10.0.2.2` allowed in Android **debug** builds only. (Full Android
      productFlavors and iOS schemes are not needed yet; revisit at M5 if you want two installable apps.)
- [x] Pagination: explore, my learning and notifications load 20 at a time, with a footer that
      retries a failed next page without losing the pages already shown.
- [x] Skeleton loaders instead of spinners (pulse stops with the OS reduce-motion setting).
- [x] Error states that say what happened (offline gets its own wording) with Try again everywhere.
- [x] Empty states, each with one action (Clear search, Browse courses).
- [x] Pull to refresh on every list.
- [x] Session expiry: a one-time notice with a Sign in action; signing in returns you to the
      screen you were on (`/login?from=...`, only in-app paths are accepted).
- [x] Light, dark or system theme in Settings, remembered across launches; privacy policy,
      licences and version there too.
- [x] Accessibility, partly: course cards read as one labelled button, decorative images hidden
      from screen readers, 44 pt targets, layout tested at 200% text size, and two real
      defects found by rendering and fixed (AppBar title had no size; the purple "Free" label
      was 3:1 on the dark card, now 8.7:1).
- [ ] Accessibility still to do: a real TalkBack and VoiceOver pass on a device.
- [ ] Request caching with an expiry (providers already de-duplicate while alive; lists do not
      go stale-aware yet).
- [ ] `integration_test` flows against a fake server (widget and unit tests cover the pieces).
**Exit:** a tester completes sign up -> enrol free -> read -> quiz -> certificate on a real phone.

### M2. Account and profile (about 1 week)
- [x] Edit profile (`PUT /users/me`: names 2 to 50 chars; avatar via multipart `file`, 5 MB,
      jpeg/png/webp/gif; handle the possible 500 on bad uploads).
- [x] Change password (`PATCH /users/me/password`, 8 to 100 chars).
- [x] Reset-password screen from the email link (token is a UUID, valid 30 min, single use).
- [x] Settings: theme, about, licences, privacy, app version. Notification preference
      toggles deliberately deferred until push (B6) gives them an effect.
- [ ] (UI done; needs backend B1) Account deletion works end to end once B1 ships.
**Exit:** every account action in the contract is available in the app.

### M3. Discovery completeness (about 1 week; needs contract request 2)
_Status: share and welcome done. Samples, topics, reviews, related, feedback/contact are
blocked: `MOBILE_API_CONTRACT.md` stops at section 14 (request 2 not yet answered)._
- [ ] Public sample lessons without signing in (`/public/lessons`, TEXT and IMAGE only).
- [ ] Topics pages, course reviews (list, add, delete own), related courses.
- [x] Share course link (`https://devflowacademy.com/courses/{slug}`). Certificate share still open.
- [ ] Feedback and contact forms.
- [x] Welcome screen on first launch (browse, create account, sign in).
**Exit:** a signed-out visitor can explore and read a free sample, then sign up.

### M4. Learning depth (about 1 to 2 weeks)
- [x] `EMBEDDED` is never rendered; an "open on the web" card is shown (decision: no WebView).
      The web link `/courses/{courseId}/lessons/{lessonId}` is an assumption to verify.
- [x] Resume (Continue learning) and lesson list with type, length (assumes `duration` is seconds)
      and completed state. Locked states: the contract has no per-lesson lock flag.
- [x] Course completion screen with certificate and share.
- [ ] Course quiz score (`GET /quiz-scores/courses/{courseId}`).
- [ ] Gamification: XP, streak, badges (`/gamification/me/xp`, `/badges/me`), leaderboard.
- [ ] Rate and review a course after completion.
_Blocked on contract request 2 (sections 15, 17): quiz score, gamification, reviews._
**Exit:** the learner loop feels complete: learn, be rewarded, get certified, review.

### M5. Social sign-in and release hardening (about 1 to 2 weeks; needs B5, B1, B3)
- [ ] Google and Apple sign-in end to end (client ids, SHA-1/SHA-256, entitlements).
- [x] Forced-update and maintenance screens from `GET /app/config` (client done; any failure
      means no gate, so it is safe before B3 ships). Spec: `BACKEND_API_REQUIREMENTS.md`.
- [ ] Crash reporting (Crashlytics), analytics events for funnel steps.
- [ ] Deep links verified (B4): course, lesson and reset-password links open the app.
- [ ] Privacy policy URL, data-safety form and Apple privacy labels.
- [ ] Reviewer demo account, store screenshots (phone and tablet), content rating.
**Exit:** internal testing track (Play) and TestFlight builds pass the stores' pre-checks.

_Also done: public certificate verification screen (`/verify/{number}`, contract 9.3)._

### M6. Payments done properly (about 1 to 2 weeks; after R1 is decided)
- [ ] Apply the R1 decision per platform.
- [ ] Razorpay test-mode run against a local backend with test keys: success, failure, cancel,
      app killed mid-payment (re-verify on next open), duplicate verify (idempotent), coupon
      partial and full, already-enrolled guard.
- [x] Recovery: a taken payment is saved on the device BEFORE verify and re-verified on app
      start/resume (verify is idempotent); only a 400 drops it. Needs a test-mode device run.
- [ ] Receipts and "my payments" if the backend exposes them.
**Exit:** every payment path is tested in test mode; no path can charge twice.

### M7. Push notifications and live updates (about 2 weeks; needs B6 and B-N)
- [ ] FCM/APNs registration, token refresh, logout unregisters the device.
- [ ] Notification permission prompt at a sensible moment (not on first launch).
- [ ] Tapping a push opens the right screen (reuse `routeForActionUrl`).
- [ ] Settings toggles per category.
- [ ] Keep polling for the badge as a fallback (the socket accepts only the web cookie).
**Exit:** enrolment, certificate and mentorship events arrive as pushes.

### M8. Engagement features (about 3 to 4 weeks; needs contract request 2)
Order by value: AI tutor (3 requests per day, show remaining via `/ai/usage`, handle 429),
coding challenges (run and submit), community (threads, replies, votes), mentorship
(browse, slots, book, pay, sessions, meet link, review, waitlist), subscriptions and plans.
Each is its own mini-milestone with the same checklist: contract, models, repository,
screens, tests.

### M9. Offline and polish (about 2 to 3 weeks; needs B13)
Offline lessons for enrolled courses with sync of completions, image resizing/CDN, tablet
layouts, localisation (English first, then Hindi if wanted), performance budget (cold start
under 2.5 s mid-range Android), accessibility audit, app size.

_Languages: English + Hindi for every screen, language picker in Settings (`docs/LOCALISATION.md`).
Server-written messages and course content stay as received. Hindi text needs a native review._

_Size: fonts 1.47 MB -> 0.34 MB, unused package removed, release script and budget tests added
(`docs/APP_SIZE_AND_STARTUP.md`). Real APK size and cold start still need a device._

_Tablet: side rail from 840 px wide, content capped at 1100 px, course lists in 1 / 2 / 3 columns
(under 600 / 600+ / 960+ px of content). Run on a real tablet before release._

_Accessibility pass done (automated): tap targets, labels and WCAG contrast are tested on the new
screens in light and dark (`test/a11y_test.dart`). Still manual: TalkBack and VoiceOver on a device._

### M10. Launch and operate
Staged rollout (5% -> 20% -> 100%), crash-free sessions target at least 99%, support runbook,
release train every 2 to 3 weeks, backend compatibility policy (`/api/v1` stays backward
compatible; old app versions are supported for 3 months, enforced by B3).

---

## 7. Test strategy

| Layer | What | Where |
|---|---|---|
| Unit | parsers, price rules, route mapping, quiz scoring display | `test/` (exists) |
| Repository | exact request path, method, query, body (fake HTTP adapter) | `test/` (exists) |
| Widget | each screen: loading, empty, error, data | add in M1 |
| Integration | full flows on an emulator against a **fake server** | `integration_test/`, M1 |
| End to end | login -> enrol -> lesson -> quiz -> certificate on a real device | manual checklist, then Maestro in M5 |
| Payments | Razorpay **test keys** against a **local backend** | M6 |

**Never run write tests against production.** Local backend: run the Spring Boot project and
MySQL/Redis with Docker Compose, with `SERVER_PORT=8080 SERVER_SSL_ENABLED=false
AUTH_COOKIE_SECURE=false` and the test Razorpay keys, then build the app with
`--dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1` (Android emulator) so payments are fake.
Android blocks plain http unless a debug-only network security config allows it: add it for
debug builds only.

---

## 8. CI/CD

- **GitHub Actions** on every push: `flutter analyze`, `flutter test`, build a debug APK.
- **Release builds** on tags: signed AAB (Play) and IPA (App Store). iOS needs a macOS runner
  or Codemagic. Keep signing keys in CI secrets, never in the repo.
- **Versioning:** `pubspec.yaml` `version: x.y.z+build`; the build number must grow each upload.
- **Distribution:** Play internal testing track and TestFlight for every release candidate.
- **Environments:** `dev` (local or test backend), `prod`.

---

## 9. Store release checklist (M5 exit)

- [ ] In-app account deletion (B1) and a web deletion URL for the data-safety form.
- [ ] Sign in with Apple present if Google sign-in is offered on iOS.
- [ ] Payments policy decision applied (R1) and the review notes explain the flow.
- [ ] Privacy policy URL (`/privacy` exists), Google Play data-safety form, Apple privacy labels
      (account data, purchase history, usage data, crash logs).
- [ ] Demo account for reviewers with a free course and a paid-course coupon.
- [ ] Icon, splash, screenshots (phone and tablet), feature graphic, short and long descriptions.
- [ ] Content rating questionnaire, target age, support URL and email.
- [ ] Release keystore stored safely and Play App Signing enabled.
- [ ] Deep-link files live (B4), forced-update config live (B3).

---

## 10. What I still need from you

1. **The logo** (`frontend/public/logo-1024x1024.png`, transparent background) to generate
   the icon and splash: run `tools/apply_branding.sh`, or attach it here.
2. **Payments policy choice (R1):** Android-first with Razorpay and no in-app purchase on iOS,
   or something else. This changes M6.
3. **Contract request 2** (below), so M3, M4 and M8 are built on facts.
4. **Confirm the app id** `com.devflowacademy.app` (it is registered nowhere yet) and that you
   own or will create the Google Play and Apple Developer accounts.
5. **A test account on production** with a free course enrolment, and a local backend or test
   Razorpay keys for M6.
6. **Backend owner:** B1, B5, B3, B-sec first.

### Contract request 2 (paste into the backend session)
See `docs/BACKEND_CONTRACT_REQUEST_2.md`.

---

## Wrap-up (2026-12-09)

**Done and verified here** (analyze clean, 180 tests pass): M0, the code for M1, M2, the
unblocked parts of M3/M4/M5/M6, English + Hindi, tablet layouts, size and cold-start work,
and a learner-loop flow test (`test/learner_flow_test.dart`). A test APK (arm64, debug-signed,
production API) was built and handed over; no release keystore exists yet.

**Not done, and why** (nothing here is ticked off):

| Item | Waiting on |
|---|---|
| M3/M4 samples, topics, reviews, quiz score, gamification; all of M8 | Contract sections 15-24 (`BACKEND_CONTRACT_REQUEST_2.md`) |
| Google/Apple sign-in, account deletion | Backend B5, B1 and store credentials |
| Push notifications (M7) | Backend B6, B-N and Firebase files |
| Crash reporting, analytics | Firebase project files |
| Payments decision (M6) | Razorpay store-policy decision (R1), then a test-mode device run |
| Launcher icon and splash from the brand logo | `logo-1024x1024.png`, then `tools/apply_branding.sh` |
| Offline lessons (M9) | Backend B13 |
| Device checks | TalkBack/VoiceOver, real size and cold start, Hindi native review |
| Release signing | A release keystore |

Backend work is documented only, in `BACKEND_API_REQUIREMENTS.md`; none was built here.

## Added without new APIs (2026-12-12)

Built only on documented endpoints (contract sections 1 to 11); everything else the web app
offers still waits for contract request 2.

- Explore: filter (free/paid, level) and sort (newest, top rated, most popular, price) applied
  on the device to the loaded pages (the server only supports search and category).
- My learning: All / In progress / Completed tabs.
- Course page: "More in {category}" (same-category courses; there is no related-courses endpoint).
- Saved courses: bookmark on the course page, list under Explore and Profile. Stored on this
  device only (no server API), so it does not follow the learner to another phone.
