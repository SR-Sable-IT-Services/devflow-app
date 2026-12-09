# Backend API requirements for the Flutter app

One file for everything the app needs from the backend. Three parts:

- **A. Endpoints that do not exist yet** (the backend team must build them). The JSON below is
  what the app is coded against; tell us if you change it.
- **B. Endpoints that exist but are not documented yet** (answer contract request 2,
  `BACKEND_CONTRACT_REQUEST_2.md`, sections 15 to 24). Lists the exact fields the app needs.
- **C. Assumptions to confirm** (things the app does today that rest on a guess).

Rules that apply to all of A: same envelope `{success,message,data,errorCode}`, Bearer auth
(no cookie, never `X-Requested-With`), UUID ids, dates as in the existing API, errors with the
correct HTTP status (the app branches on status and message, not on `errorCode`).

---

## A. Endpoints to build

| Id | Endpoint | Blocks | Priority |
|---|---|---|---|
| B1 | `DELETE /users/me` | Store release (Apple and Google both require in-app deletion) | P0 |
| B5 | `POST /auth/oauth/google`, `POST /auth/oauth/apple` | Social sign-in (Apple is mandatory on iOS if Google is offered) | P0 |
| B3 | `GET /app/config` | Forced update and maintenance screen | P0 |
| B-sec | Rotate the live keys shipped as defaults in `application.yml` | Security | P0 |
| B4 | `/.well-known/assetlinks.json`, `/.well-known/apple-app-site-association` | Deep links open the app | P1 |
| B8 | `GET /courses/{id}/outline` | Faster course player, fewer requests (rate limit is 100/min per IP) | P1 |
| B6 | Device tokens plus push sending | Push notifications | P1 |
| B-N | Notifications for enrolment, payment, certificate, badge, quiz, course update | Useful pushes (today only mentorship rows exist) | P1 |

### B1. `DELETE /users/me`

- Auth: signed in. Body: none (the app asks the user to confirm before calling).
- Must: revoke every refresh token of the user, anonymise personal data (name, email, avatar),
  keep payment and invoice records as the law requires, cancel any active subscription,
  free mentorship slots. Do not just set `isDeleted` (what `softDeleteUser` does today).
- 200: `{"success":true,"message":"Account deleted","data":null}`.
- Errors: 401 not signed in. 409 with a clear message if something blocks deletion
  (for example a live mentor booking), so the app can show it.
- Also needed for the Play data-safety form: a public web page that explains how to request
  deletion without the app.
- App status: UI and call are built (`AuthRepository.deleteAccount`); it shows the server
  message on failure.

### B5. Native social sign-in

`POST /auth/oauth/google`
```json
{ "idToken": "<Google ID token from the device>" }
```
`POST /auth/oauth/apple`
```json
{
  "identityToken": "<Apple identity token (JWT)>",
  "authorizationCode": "<optional>",
  "firstName": "Asha",
  "lastName": "Rao"
}
```
(Apple sends the name only on the very first sign-in, so the app forwards it; both may be null.)

- Verify the token signature, `aud` (our client ids), `iss`, expiry. For Apple also accept the
  `sub` as the stable id; the email can be a private relay address.
- Find or create the user (reuse `findOrCreateOAuthUser`), link by verified email.
- 200 `data`: exactly the same object as `POST /auth/login`
  (`accessToken`, `refreshToken`, `user{...}`), so the app reuses its login parsing.
- Errors: 400/401 with message for an invalid or expired token; 409 if the account is disabled.
- Config the backend needs: Google web client id (the app sends `serverClientId`), Apple
  Services/bundle id `com.devflowacademy.app`.

### B3. `GET /app/config` (public, no auth, cacheable for 60 s)

```json
{
  "android": { "minVersion": "1.0.0", "latestVersion": "1.2.0",
               "storeUrl": "https://play.google.com/store/apps/details?id=com.devflowacademy.app" },
  "ios":     { "minVersion": "1.0.0", "latestVersion": "1.2.0",
               "storeUrl": "https://apps.apple.com/app/id0000000000" },
  "maintenance": { "enabled": false, "message": null },
  "flags": { "razorpayInApp": true, "socialSignIn": true }
}
```
- Versions are `major.minor.patch` strings. `minVersion` forces an update, `latestVersion` only
  suggests one. `maintenance.message` may be null.
- The app treats ANY failure of this call (404, network, bad JSON) as "no restriction", so it
  is safe to ship the app before the endpoint exists.
- `flags.razorpayInApp` lets you switch off in-app payment without a release (store-policy
  risk R1); when false the app shows "Buy on the website" instead. Flags may also be put
  inside `android` or `ios` (e.g. `"ios": {"flags": {"razorpayInApp": false}}`), which
  override the top-level ones. Add the keys you want; unknown keys are ignored.

### B4. Verification files (nginx, served as `application/json`, no redirect)

- `/.well-known/assetlinks.json`: package `com.devflowacademy.app` plus the SHA-256 of the
  Play App Signing certificate (and the upload key for internal testing).
- `/.well-known/apple-app-site-association`: `<TEAM_ID>.com.devflowacademy.app`, paths
  `/courses/*`, `/reset-password` and `/verify/*`.

### B8. `GET /courses/{id}/outline` (auth)

```json
{
  "courseId": "uuid",
  "progressPercentage": 40.0,
  "modules": [
    { "id": "uuid", "title": "Intro", "sortOrder": 1,
      "lessons": [
        { "id": "uuid", "title": "Welcome", "type": "VIDEO", "duration": 480,
          "isFreePreview": true, "completed": false }
      ] }
  ]
}
```
- `duration` in seconds (state it). Replaces `/courses/{id}/modules` plus one
  `/modules/{id}/lessons` per module plus `/learning/progress/me` (about 10 calls per course).
- Accepts a UUID or a slug (today `/courses/{id}/modules` accepts only a UUID).
- 403 if not enrolled (free preview lessons may still be listed).

### B6 and B-N. Push

- `POST /devices` body `{"token":"...","platform":"ANDROID|IOS","appVersion":"1.2.0"}`
  (upsert by token, tied to the signed-in user) and `DELETE /devices/{token}` (called on
  sign-out). 204/200 with envelope.
- Send from the single place all notifications pass through (`NotificationServiceImpl.send`).
  Payload `data`: `{"actionUrl":"/courses/<slug>/lessons/<id>","notificationId":"uuid"}`; the
  app opens `actionUrl` through its existing link mapping.
- Per-category preferences: `GET/PUT /users/me/notification-preferences`
  `{"categories":{"COURSE":true,"CERTIFICATE":true,"MENTORSHIP":true,"MARKETING":false}}`.
- B-N: create notifications for enrolment, payment success, certificate issued, badge earned,
  quiz graded, new lesson in an enrolled course.

---

## B. Existing endpoints that still need documenting

For each, answer in the format of `MOBILE_API_CONTRACT.md` sections 1 to 14: auth, request
fields with validation, exact response JSON with all fields, which are nullable, error status
and exact messages. Below: what the app needs to know, and what it unblocks.

| Contract section | Endpoints | App needs to know | Unblocks |
|---|---|---|---|
| 15 Public and discovery | `GET /public/lessons`, `/public/lessons/{id}`, `/public/courses/{key}/sample-lessons`, `GET /topics`, `/topics/{slug}`, `GET /features` | Item JSON, which blocks are hidden for guests, allowed block types, paging | M3 free samples, topic pages |
| 15 Reviews | `GET /courses/{id}/reviews`, `POST /courses/{id}/reviews`, `DELETE .../reviews/{id}` | Paged or not, item JSON (author name, rating, text, date), must the user be enrolled or finished, one per user, rating range, edit allowed | M3/M4 reviews, rate after completion |
| 15 Related | related-courses endpoint (name it) | Path, JSON | M3 related courses |
| 16 Forms | `POST /feedback`, `POST /contact`, `GET /contact/topics`, `GET /contact/status/{id}` | Bodies, validation, rate limits, success JSON | M3 feedback/contact |
| 17 Gamification | `GET /gamification/me/xp`, `/me/badges`, `/badges`, `/leaderboard`, `GET /badges/me`, `GET /quiz-scores/courses/{id}` | Params, item JSON, XP and streak rules, leaderboard window | M4 XP, streak, badges, course quiz score |
| 18 AI | `GET /ai/usage`, `POST /ai/chat`, `/ai/explain-lesson`, `/ai/coding-hint`, `/ai/generate-quiz`, `/ai/recommend-learning` | Bodies, response JSON, the 3 per day limit and the 429 shape, whether history is stored | M8 AI tutor |
| 19 Coding | `GET /coding/challenges/lesson/{id}`, `POST /coding/run`, `POST /coding/challenges/{id}/submit`, `GET .../submissions/latest`, `GET /coding/submissions/me` | Languages, stdin, limits, result JSON, how Judge0 failures appear | M8 coding |
| 20 Community | all `/community/**` | Thread, reply, vote JSON, paging, who may delete, rate limits | M8 community |
| 21 Mentorship | `/mentors/**`, `/mentorship/**` | Slot time zone, booking and pay flow, refund and cancel rules, who sees the meet link | M8 mentorship |
| 22 Subscriptions | `GET /plans`, `POST /payments/checkout`, `GET /subscriptions/me`, `/status`, `POST /subscriptions/cancel` | JSON, effect on course access | M8 plans |
| 23 Payments extras | payments or receipts list; what the Razorpay webhook does if `verify` is never called | Path and JSON; recovery rule | M6 payment recovery, receipts |
| 24 Time zone | every `LocalDateTime` | Time zone in production | Correct times (today the app shows dates only) |

---

## C. Assumptions to confirm

| # | Assumption in the app | Where | If wrong |
|---|---|---|---|
| C1 | Lesson `duration` is in **seconds** (`480` shows as "8 min") | `LessonItem.durationLabel` | Wrong minutes in the lesson list |
| C2 | Website serves `/courses/{courseId}/lessons/{lessonId}` (id instead of slug) | "Interactive content" card | Link 404s; give the slug in the outline (B8) |
| C3 | Certificate is issued synchronously when the last lesson completes | Course complete screen | Screen shows "still being prepared" until it appears |
| C4 | A bad avatar upload can return **500** instead of 400 | `ProfileRepository` | Only the wording of the error changes |
| C5 | Reset link is `https://devflowacademy.com/reset-password?token=<uuid>` | App Link, paste field | Reset from email would not open the app |
| C6 | Production backend is the only environment | `env/prod.json` | Payment tests need a local backend with Razorpay test keys |
