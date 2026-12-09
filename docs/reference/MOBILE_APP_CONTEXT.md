# Dev Flow Academy — Mobile App: Full Context and Plan

> **How to use this file.** Give it to Claude at the start of a new project chat about building the Dev Flow Academy
> mobile app. It describes the product, the existing backend the app must talk to (every endpoint, the auth model,
> the response format, the payment flow), what is **missing** in the backend for a good mobile app, and a phased plan.
> Everything here was taken from the code in this repository on 2026-12-08 (backend `learning-platform/`, web app
> `frontend/`). Where something is a recommendation rather than a fact about the code, it says so.

---

## 1. Product in one page

**Dev Flow Academy** (devflowacademy.com, by Quantum Stack) is an online learning platform for software developers,
mainly in India (prices in INR, payments by Razorpay).

What a learner can do today on the web:

| Area | What it is |
|---|---|
| Course catalogue | Published courses (title, level, duration, price/offer price, free or paid, category, tags, rating). Topic pages (`/learn/java`) group courses by category/tag. |
| Free sample lessons | Some lessons are marked "free preview" and readable without signing in (text and images only). |
| Enrolment | Free courses: enrol directly. Paid: Razorpay checkout (one-time per course), coupon codes supported (percent/fixed; a 100% coupon enrols without payment). Plans/subscriptions also exist (`/plans`, `/subscriptions`). |
| Course player | Course → modules → lessons. Lesson types: text (Markdown content blocks), video (mostly YouTube links in content blocks), quiz, code. Progress per lesson (start/complete), course progress %, "continue learning". |
| Lesson summary | A reviewed summary above a lesson; a learner can request an AI summary when there is none. |
| Quizzes | Per-lesson quizzes with attempts, scores per course. |
| Coding challenges | Write code in the browser, run it and submit against tests (Judge0 on the server). |
| AI tutor | Chat, explain this lesson, coding hint, generate a practice quiz, learning recommendations. Gemini on the server; **daily limit per user** (`ai.daily-limit`, default 3) — `GET /ai/usage` tells the remaining count. |
| Gamification | XP, badges, leaderboard, achievements, activity feed. |
| Certificates | Issued on course completion; PDF download; public verification by certificate number. |
| Community | Forum threads per course/lesson, replies, votes; admins pin/lock. |
| Mentorship | Browse approved mentors (working engineers), see slots, book and pay a 1-on-1 session (Razorpay), session notes/tasks/meet link, reviews, waitlist. |
| Notifications | In-app notifications list + unread count; the web also gets live ones over WebSocket. |
| Profile | Name, avatar upload, change password, public profile. |
| Feedback / contact | Floating feedback form; contact form with ticket status. |

Other roles (web only; **not** in scope for the mobile MVP): **Instructor** (course editor, lessons, quizzes, coding
problems, free-sample switch, analytics, mentor workspace), **Admin / Super admin** (users, courses, coupons, billing,
mentors and payouts, summaries, feedback, email templates/schedules, course sync import, recycle bin).

Roles in the backend: `STUDENT`, `INSTRUCTOR`, `ADMIN`, `SUPER_ADMIN`. Mentors are instructors with an approved mentor
profile.

---

## 2. The existing system

### 2.1 Stack

| Part | Technology |
|---|---|
| Backend | Java 17, Spring Boot 3.3, Spring Security (JWT), Spring Data JPA, MySQL 8 (`ddl-auto: update`), Redis (rate limits; the app fails open without it), STOMP/SockJS WebSocket, Gradle. **Use JDK 17** — JDK 25 breaks the Mockito tests. |
| Web app | React 18 (Create React App), react-router 6, TanStack Query, Zustand (`uiStore`), axios, Bootstrap + own CSS tokens, `marked` + DOMPurify for lesson Markdown, light/dark themes. |
| Hosting | Docker Compose: `app` (Spring Boot), `frontend` (nginx serving the build and proxying `/api/v1`, `/ws`, `/oauth2`), MySQL, Redis. Public site `https://devflowacademy.com`, API `https://devflowacademy.com/api/v1`. |
| Third parties | Razorpay (payments + webhook), Google Gemini (AI), Judge0 via RapidAPI (code execution), SMTP (email), Google and Microsoft OAuth2 (web sign-in), Google Analytics + AdSense (web only). |

### 2.2 API conventions (apply to every endpoint)

- **Base URL:** `https://devflowacademy.com/api/v1` (every `@RestController` is prefixed with `/api/v1` in
  `WebMvcConfig`). Local dev: the backend defaults to HTTPS on port 9177; for plain HTTP set `SERVER_PORT=8080`,
  `SERVER_SSL_ENABLED=false`, `AUTH_COOKIE_SECURE=false`.
- **IDs** are UUID strings. Courses also have a readable `slug` (`/courses/{slug}` and `/courses/{uuid}` both work on
  `GET /courses/{id}`).
- **Envelope** — every JSON response:
  ```json
  { "success": true, "message": "Success", "data": { }, "errorCode": null, "timestamp": "2026-12-08T10:00:00" }
  ```
  Errors: `{ "success": false, "message": "human readable", "errorCode": "NOT_FOUND" }`.
  Error codes in use: `NOT_FOUND` (404), `BAD_REQUEST` (400), `VALIDATION_ERROR` (400), `CONSTRAINT_VIOLATION` (400),
  `CONFLICT` (409), `TOO_MANY_REQUESTS` (429), `METHOD_NOT_ALLOWED` (405), `UNSUPPORTED_MEDIA_TYPE` (415),
  `INVALID_TOKEN` (401 on refresh). 401 = not signed in / token expired, 403 = signed in but not allowed.
  **Known quirk:** `GlobalExceptionHandler` turns every `BadRequestException` into `BAD_REQUEST`, so custom error codes
  never reach clients. Show `message` to the user; do not branch on custom codes.
- **Pagination** — `PageResponse`: `{ content: [], page, size, totalElements, totalPages, first, last }`, request
  params `page` (0-based) and `size` (default 20).
- **Dates** are ISO local date-times without zone (server time, IST in production).
- **Files:** lesson images are served from `/api/v1/content/{file}` and avatars from `/avatars/{file}` (public). Stored
  URLs are usually absolute and point at the production domain, so on staging some images still load from production.
- **Money**: `BigDecimal` in rupees in course data; Razorpay order `amount` is in **paise** (long).

### 2.3 Authentication (important for mobile)

The backend has two modes, chosen per request:

| Mode | How the server decides | Tokens |
|---|---|---|
| Browser (web app) | request has header `X-Requested-With: XMLHttpRequest` | HttpOnly cookies `access_token` (path `/`) and `refresh_token` (path `/api/v1/auth`); **no tokens in bodies** |
| **Bearer (mobile, scripts)** | header absent | tokens returned **in the JSON body**; send `Authorization: Bearer <accessToken>` |

**The mobile app must use Bearer mode: never send `X-Requested-With`.** This already works today.

- `POST /auth/register` `{ firstName, lastName, email, password }` → 201, `data` = user (no tokens; log in next).
- `POST /auth/login` `{ email, password }` → `data` = `AuthResponse`:
  `{ accessToken, refreshToken, tokenType, id, email, firstName, lastName, role, avatarUrl }`
  (the Java field is `Id` but its getter is `getId()`, so the JSON key is `id`).
- `POST /auth/refresh` `{ refreshToken }` → new `accessToken`, **same** `refreshToken` (no rotation today).
- `POST /auth/logout` `{ refreshToken }` → revokes that refresh token (required in Bearer mode).
- `POST /auth/forgot-password` `{ email }` → always success (no account enumeration); email link goes to
  `https://devflowacademy.com/reset-password?token=…`.
- `POST /auth/reset-password` `{ token, newPassword }`.
- Lifetimes: access token **15 min** (`JWT_ACCESS_EXPIRATION_MS=900000`), refresh token **7 days**
  (`JWT_REFRESH_EXPIRATION_MS=604800000`), refresh tokens stored in the DB.
- Login is rate-limited (Redis, with an in-memory fallback). A 429 can happen.
- **Social sign-in (Google, Microsoft) is web-only today:** Spring OAuth2 redirect flow that ends by setting cookies and
  redirecting to `https://devflowacademy.com/oauth-success`. A native app cannot use it as is. See section 5.
- **No email-verification endpoint exists** (`UserResponse.isEmailVerified` is there but nothing sets it from the app).

### 2.4 Real-time

- STOMP over SockJS at `/ws`, broker prefixes `/topic`, `/queue`, user prefix `/user`. New notifications are pushed to
  `/topic/notifications/{userId}`.
- **The socket authenticates only from the `access_token` cookie** (`AuthHandshakeInterceptor`), and allowed origins
  are the web origins. A native app therefore **cannot** use it without backend changes. Recommendation for mobile: push
  notifications plus polling `GET /notifications/unread-count` on app foreground (see section 5).

### 2.5 Payments (Razorpay)

Course purchase (what the web does):

1. Optional: `POST /coupons/quote` `{ code, courseId }` → `{ code, courseId, originalAmount, discountAmount, … }`.
2. `POST /payments/course/create-order` `{ courseId, couponCode? }` →
   `{ orderId, amount (paise), currency, keyId, courseName, courseId, price, couponCode, discountAmount }`.
   If a coupon makes the price zero, use `POST /payments/course/redeem-coupon` `{ code, courseId }` instead (enrols with
   no payment).
3. Open Razorpay Checkout with `keyId`, `orderId`, `amount` (on mobile: `react-native-razorpay` or the native SDKs).
4. `POST /payments/course/verify` `{ razorpayOrderId, razorpayPaymentId, razorpaySignature, courseId }` →
   `{ success, message, enrollmentId, courseId }`. The server checks the signature and the amount saved with the order.
5. A webhook (`POST /payments/webhook`) also confirms payments server-side.

Mentorship booking: `GET /mentors/{id}/slots` → `POST /mentorship/bookings/create-order` → Razorpay →
`POST /mentorship/bookings/verify` → the session appears in `GET /mentorship/sessions/my`.

Subscriptions: `GET /plans`, `POST /payments/checkout`, `GET /subscriptions/me|status`, `POST /subscriptions/cancel`.

> **App-store rule warning (must be decided before building purchases):** Apple's App Store and Google Play generally
> require their own in-app purchase systems for **digital content consumed in the app** (pre-recorded courses,
> subscriptions). Real-time 1-on-1 services between people (mentorship sessions) are usually allowed to use external
> payment. Google Play has user-choice/alternative billing programmes in some countries, including India. Rules and
> fees change: **check the current App Store Review Guidelines (section 3.1) and Google Play payments policy before
> choosing.** See decision D1 in section 9.

### 2.6 Content format the app must render

- `GET /lessons/{id}` (enrolled users, or the free course) returns the lesson with `contentBlocks`:
  `{ id, lessonId, contentType, contentBody, mediaUrl, codeLanguage, sortOrder, durationSeconds }`.
  `contentType` ∈ `TEXT` (Markdown, GFM: tables, fenced code), `VIDEO` (`mediaUrl`, usually YouTube), `IMAGE`
  (`mediaUrl`, alt text in `contentBody`), `CODE` (code in `contentBody`, `codeLanguage`), `FILE` (PDF link),
  `EMBEDDED` (sanitised HTML/iframe).
- Lesson `type` (from the module's lesson list) ∈ text/article, `VIDEO`, `QUIZ`, `CODE`, … — the web shows quizzes for
  `QUIZ` lessons and challenges + blocks for `CODE` lessons.
- The web renders Markdown with `marked` + DOMPurify. On mobile use a Markdown renderer with code highlighting and table
  support, or render the same HTML in a WebView. YouTube: use an embed player.
- Lesson `summary` is present only when published; `summaryStatus` says whether one exists.
- Free samples (no login): `GET /public/lessons`, `GET /public/lessons/{id}` (TEXT and IMAGE blocks only),
  `GET /public/courses/{courseKey}/sample-lessons`.

### 2.7 Data shapes the app will use most

- `CourseResponse`: `id, title, description, shortDescription, slug, thumbnailUrl, status, difficultyLevel, category,
  tags, language, instructorId, instructorName, isFree, price, originalPrice, offerPrice, offerExpiresAt,
  estimatedDurationMinutes, enrolledCount, averageRating, reviewCount, createdAt`.
  **Price rule** used everywhere: a positive `offerPrice` replaces `price`; free when `isFree` or the effective price is 0.
- `EnrollmentResponse`: `id, userId, courseId, status, progressPercentage, completedAt, createdAt, thumbnail, title`.
- `ContinueLearningResponse`: `enrollmentId, courseId, courseTitle, courseThumbnail, progressPercentage,
  lastLessonTitle, nextLessonId`.
- `UserResponse`: `id, firstName, lastName, email, role, status, avatarUrl, isEmailVerified, lastLoginAt, createdAt`.
- `NotificationResponse`: `id, title, message, isRead, type, actionUrl, createdAt` (`actionUrl` is a **web path** such as
  `/dashboard/my-courses`; the app needs a mapping from web paths to app screens).

---

## 3. Recommended mobile approach (recommendation, not a decision yet)

**React Native with Expo (TypeScript), one codebase for Android and iOS.**

Why: the web app is React, so the team already knows the model, and the pure logic can be ported almost as is
(`utils/seo.js` price rules, `courseCatalog.normalizeCourse`, `coupon.js`, `lessonSummary.js`, `sampleLesson.js`,
`apiError.js`, TanStack Query hooks). Expo gives OTA updates (EAS Update), managed push notifications, and EAS Build.

| Need | Suggested library |
|---|---|
| Navigation | `expo-router` (file-based; deep links come almost free) |
| Server data | `@tanstack/react-query` (same patterns as the web), `axios` with an auth interceptor |
| Local state | `zustand` (same as the web) |
| Token storage | `expo-secure-store` (Keychain / Keystore) — never AsyncStorage for tokens |
| Markdown | `react-native-markdown-display` + a code highlighter, or a WebView that renders `marked` output |
| Video | `react-native-youtube-iframe` for YouTube blocks; `expo-av`/`expo-video` for direct mp4 |
| Payments | `react-native-razorpay` (needs a dev build, not Expo Go), or store billing (see D1) |
| Push | `expo-notifications` (FCM on Android, APNs on iOS) |
| Code editor | A WebView with CodeMirror 6, or a plain monospace `TextInput` for the MVP |
| PDFs (certificates) | `expo-file-system` + `expo-sharing` |
| Crash reporting | Sentry (`sentry-expo`) |
| Theming | light + dark from the web tokens (section 7) |

Alternative: Flutter (also good; no code reuse from the web). Native Kotlin/Swift costs two codebases.

---

## 4. Mobile app scope

### 4.1 MVP: learner app

1. Onboarding and auth: sign up, log in, forgot password, log out, token refresh, (Google sign-in in phase 2).
2. Home: continue learning, my courses, featured courses, free lessons.
3. Catalogue: search, category filter, topic pages, course detail (modules outline, price, reviews, FAQ, free samples).
4. Free sample lesson reader (no login).
5. Enrol in a free course; buy a paid course (per decision D1) with coupon.
6. Course player: outline with progress, lesson reader (text, images, code blocks, YouTube video, PDF link), mark
   complete, next/previous, published summary, "ask for a summary".
7. Quizzes: take a quiz, see the result, course quiz score.
8. Notifications: list, unread badge, mark read (push in phase 2).
9. Profile: edit name, avatar, change password, certificates list + PDF download/share, XP and badges.
10. Feedback form; account deletion (store requirement, needs a new API).

### 4.2 Later phases

- Coding challenges (run/submit), AI tutor chat with daily limit, community forum, leaderboard/achievements/activity.
- Mentorship: browse mentors, slots, book, pay, my sessions, join meet link, review, waitlist.
- Offline lessons (download text lessons of enrolled courses).
- Mentor/instructor tools (sessions, availability, earnings) — maybe never; the web covers them.
- **Admin stays web-only.**

### 4.3 Screen map (suggested)

```
(public)  Welcome · Login · Register · ForgotPassword · ResetPassword (deep link)
(tabs)    Home · Explore · My Learning · Notifications · Profile
Explore   Catalogue (search, category) → Topic → CourseDetail → SampleLesson → Checkout/Enrol
Learning  MyCourses → CoursePlayer (Outline) → Lesson (Text|Video|Quiz|Code) → Certificate
Profile   EditProfile · ChangePassword · Certificates · Badges/XP · Settings (theme, notifications) · DeleteAccount · Feedback
Later     AiTutor · Community (Threads → Thread) · Mentors → Mentor → Book → MySessions → Session · Leaderboard
```

---

## 5. Backend work needed for a good mobile app

Ordered by priority. P0 = needed before the first store release; P1 = needed for the full MVP; P2 = later.

| # | Pri | What | Why / notes | Suggested API |
|---|---|---|---|---|
| B1 | P0 | **Account deletion** | Apple and Google both require in-app account deletion for apps with sign-up. Soft-delete + anonymise; keep payment records as the law requires. | `DELETE /users/me` (password or recent login confirmation); optional `POST /users/me/deletion-request` with grace period |
| B2 | P0 | **Rotate and remove leaked default secrets** | `application.yml` has default values for live Razorpay keys and an AI key. Rotate them and use env only. The app must only ever see the Razorpay **key id** (returned by create-order). | config only |
| B3 | P0 | **App config / version gate** | Force-update old builds, maintenance mode, feature switches for mobile. `GET /features` exists and can be reused. | `GET /app/config` → `{ minVersion: {android, ios}, latestVersion, maintenance, features: {...}, supportEmail }` |
| B4 | P0 | **Deep links (Universal/App Links)** | Password-reset emails, notification `actionUrl`s and shared course links should open the app. | Serve `/.well-known/apple-app-site-association` and `/.well-known/assetlinks.json` from nginx (static files); map web paths → screens in the app |
| B5 | P1 | **Native Google (and Microsoft) sign-in** | The OAuth flow today is redirect + cookies. Native: the app gets an ID token from Google Sign-In; the server verifies it (Google's public keys, audience = the app's client IDs) and returns Bearer tokens. Reuse `CustomOAuth2UserService`'s "find or create user" logic. Apple requires **Sign in with Apple** if Google sign-in is offered on iOS. | `POST /auth/oauth/google` `{ idToken }`, `POST /auth/oauth/apple` `{ identityToken, fullName? }` → `AuthResponse` |
| B6 | P1 | **Push notifications** | Store device tokens per user; send through FCM/APNs (or the Expo push service) whenever `NotificationService` creates a notification; respect user settings. | `POST /devices` `{ token, platform, appVersion }`, `DELETE /devices/{token}`, `GET/PUT /users/me/notification-settings` |
| B7 | P1 | **Refresh-token rotation and sessions** | Today the same refresh token lives 7 days and is never rotated. Rotate on each refresh, detect reuse, bind to a device id, allow "log out of other devices". | `POST /auth/refresh` returns a new refresh token; `GET /auth/sessions`, `DELETE /auth/sessions/{id}` |
| B8 | P1 | **Course outline in one call** | The player today needs `GET /courses/{id}/modules`, then `GET /modules/{id}/lessons` per module, then `GET /learning/progress/me`. On mobile networks that is slow. | `GET /courses/{id}/outline` → modules[] with lessons[] `{ id, title, type, duration, isFreePreview, completed, locked }` + course progress |
| B9 | P1 | **Home in one call** | Continue learning + enrolments + XP/streak + unread count + featured + free lessons. | `GET /me/home` |
| B10 | P1 | **Store billing (if decision D1 = in-app purchase)** | Map courses/plans to store product ids; verify receipts server-side; enrol on success; handle refunds via store notifications. | `POST /payments/iap/google/verify` `{ productId, purchaseToken }`, `POST /payments/iap/apple/verify` `{ transactionId / signedTransaction }`, `POST /payments/iap/notifications/{apple|google}` (server-to-server), product mapping table |
| B11 | P1 | **Email verification** (if wanted) | `isEmailVerified` exists but nothing sets it. | `POST /auth/verify-email/send`, `POST /auth/verify-email` `{ token }` |
| B12 | P2 | **Mobile-friendly real-time** | The socket only accepts the cookie and web origins. Either accept `Authorization` in the STOMP CONNECT frame (and allow native clients with no Origin), or rely on push + polling. Recommendation: push + polling. | — |
| B13 | P2 | **Offline lessons** | Download text lessons of enrolled courses with a version/etag; sync completions made offline. | `GET /courses/{id}/offline-bundle` (JSON with blocks, ETag), `POST /learning/progress/batch` `[{ lessonId, completedAt }]` (idempotent) |
| B14 | P2 | **API version header and logging** | Old app builds stay in the wild; keep `/api/v1` backward compatible; log `X-App-Version` / `X-Platform` to see who calls what. | headers only |
| B15 | P2 | **Image sizes** | Thumbnails and avatars are served at full size; add resized variants or a CDN with resize params. | `?w=` on `/api/v1/content/**` and avatars, or a CDN |

**Clean-up worth doing before mobile depends on it:**

- The web client calls a few endpoints that do **not** exist on the server (`GET /learning/dashboard`,
  `GET /adaptive/me/*`, `GET /coding/challenges/{id}`, `DELETE /community/threads/{id}`). The mobile app must not copy
  them. Use the endpoints in section 8.
- There are two quiz APIs: `/assessment/**` (used by the course player) and older `/quiz-attempts/**` + `/quizzes/**`.
  Use `/assessment/**` for taking quizzes; `/quiz-scores/courses/{courseId}` for the course score.
- There are two leaderboards (`/gamification/leaderboard` used by the web, and `/leaderboard`). Use the gamification one.
- `GET /courses/{uuid}` returns DRAFT courses by id (known issue). Do not rely on it to hide drafts; slugs only resolve
  for published courses.
- The `GlobalExceptionHandler` error-code quirk (section 2.2).

---

## 6. Key flows (sequence summaries)

**App start:** read tokens from secure storage → if present, `GET /users/me` (on 401, `POST /auth/refresh`; on failure go
to Login) → `GET /app/config` (B3) → Home.

**Token refresh (interceptor):** on a 401 from any call except `/auth/*`, run **one** shared `POST /auth/refresh`
(queue other requests meanwhile), retry once; if refresh fails, clear storage and go to Login.

**Browse and buy:** `GET /courses?search=&category=&page=&size=` → `GET /courses/{slug}` → `GET /courses/{id}/modules`
+ `GET /public/courses/{slug}/sample-lessons` + `GET /courses/{id}/reviews` → `GET /enrollments/courses/{courseId}`
(already enrolled?) → free: `POST /enrollments?courseId=` · paid: flow in 2.5.

**Learn:** `GET /learning/continue-learning` → outline (B8 or the 3 calls) → `POST /learning/progress/lesson/{id}/start`
→ `GET /lessons/{id}` → render blocks → `POST /learning/progress/lesson/{id}/complete` → next lesson. On course
completion a certificate appears in `GET /learning/certificates`; PDF at `GET /certificates/{certificateNumber}`.

**Quiz:** `GET /assessment/quizzes/lesson/{lessonId}` → `POST /assessment/quizzes/{quizId}/attempts` →
`GET /assessment/quizzes/{quizId}/questions` → `POST /assessment/attempts/{attemptId}/submit` →
`GET /assessment/attempts/{attemptId}`.

**Code:** `GET /coding/challenges/lesson/{lessonId}` → `POST /coding/run` → `POST /coding/challenges/{id}/submit` →
`GET /coding/challenges/{id}/submissions/latest`.

**AI tutor:** `GET /ai/usage` (remaining today) → `POST /ai/chat` / `explain-lesson` / `coding-hint`. Show the limit
clearly; handle 429.

**Notifications:** `GET /notifications/unread-count` on foreground and every few minutes while open;
`GET /notifications?page=`; `PATCH /notifications/{id}/read`; `PATCH /notifications/read-all`. Push via B6.

---

## 7. Design system (from the web app, `frontend/src/styles/variables.css`)

Brand: "Midnight Developer" — deep navy, royal violet primary, indigo accents, cyan for progress and live data.

| Token | Light | Dark |
|---|---|---|
| Primary (`--df-accent`) | `#6d28d9` | `#7c3aed` |
| Accent (`--mx-accent`) | `#4f46e5` | `#a5b4fc` |
| Ink / main text (`--mx-ink`) | `#0b1020` | `#e8ebf7` |
| Surface / cards (`--mx-surface`) | `#ffffff` | `#121a2e` |

Fonts: display **Bricolage Grotesque**, body **Inter** (fallback Plus Jakarta Sans), code **JetBrains Mono**. Dark mode
is live on the web (`REACT_APP_DARK_MODE=true`): offer System / Light / Dark. Keep text contrast at least 4.5:1 and
touch targets at least 44 pt. Logos and icons are in `frontend/public/` (`logo-1024x1024.png`,
`android-chrome-512x512.png`, `apple-touch-icon-180x180.png`, `og-image-1200x630.jpg`). Read the full token list from
`variables.css` when building the theme.

---

## 8. Endpoint catalogue

Generated from the controllers (`learning-platform/src/main/java/com/platform/**/*Controller.java`). Paths include
`/api/v1`. **Auth:** "public" = no token needed; "signed in" = any logged-in user (checked by the security filter or in
the service); a role list = `@PreAuthorize`. Request and response DTOs: read the controller method named in the table.

**Legend:** ✅ use in the mobile MVP · 🟡 later phase · ⛔ web/admin only.

### Auth

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| ✅ | `POST` | `/api/v1/auth/register` | public | AuthController.register |  |
| ✅ | `POST` | `/api/v1/auth/login` | public | AuthController.login | Bearer mode: tokens in body (no `X-Requested-With`) |
| ✅ | `POST` | `/api/v1/auth/refresh` | public | AuthController.refresh | body `{ refreshToken }` |
| ✅ | `POST` | `/api/v1/auth/logout` | public | AuthController.logout | body `{ refreshToken }` (required in Bearer mode) |
| ✅ | `POST` | `/api/v1/auth/forgot-password` | public | AuthController.forgotPassword |  |
| ✅ | `POST` | `/api/v1/auth/reset-password` | public | AuthController.resetPassword |  |

### Users and profile

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| ✅ | `GET` | `/api/v1/users/me` | signed in | UserController.getMe |  |
| ✅ | `GET` | `/api/v1/users/{Id}/public` | public | UserController.getPublicProfile |  |
| ✅ | `PUT` | `/api/v1/users/me` | signed in | UserController.updateProfile |  |
| ✅ | `POST` | `/api/v1/users/me/avatar` | signed in | UserController.uploadAvatar | multipart image |
| ✅ | `PATCH` | `/api/v1/users/me/password` | signed in | UserController.changePassword |  |

### Catalogue and courses

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| ✅ | `GET` | `/api/v1/courses` | public | CourseController.listPublished | params `search`, `category`, `page`, `size` |
| ✅ | `GET` | `/api/v1/courses/{id}` | public | CourseController.getCourse | `id` may be the UUID or the slug |
| ✅ | `GET` | `/api/v1/courses/categories` | public | CourseController.getCategories |  |
| ✅ | `GET` | `/api/v1/courses/{id}/modules` | public | CourseController.getModules |  |
| ✅ | `GET` | `/api/v1/courses/{courseId}/reviews` | public | CourseController.getReviews |  |
| ✅ | `POST` | `/api/v1/courses/{courseId}/reviews` | signed in | CourseController.addReview |  |
| ✅ | `DELETE` | `/api/v1/courses/{courseId}/reviews/{reviewId}` | signed in | CourseController.deleteReview |  |
| ✅ | `GET` | `/api/v1/modules/{moduleId}/lessons` | public | ModuleController.listLessonsByModule |  |
| ✅ | `GET` | `/api/v1/public/lessons` | public | PublicLessonController.list |  |
| ✅ | `GET` | `/api/v1/public/lessons/{lessonId}` | public | PublicLessonController.get | free sample: TEXT + IMAGE blocks only |
| ✅ | `GET` | `/api/v1/public/courses/{courseKey}/sample-lessons` | public | PublicLessonController.forCourse |  |
| ✅ | `GET` | `/api/v1/topics` | public | TopicController.list |  |
| ✅ | `GET` | `/api/v1/topics/{slug}` | public | TopicController.get |  |

### Enrolment, payments, coupons, plans

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| ✅ | `POST` | `/api/v1/coupons/quote` | signed in | CouponController.quote | `{ code, courseId }` |
| ✅ | `POST` | `/api/v1/enrollments` | signed in | EnrollmentController.enrollUser | query param `courseId`; free courses only (paid → payments) |
| ✅ | `GET` | `/api/v1/enrollments` | signed in | EnrollmentController.getUserEnrollments |  |
| ✅ | `GET` | `/api/v1/enrollments/courses/{courseId}` | signed in | EnrollmentController.getEnrollmentByCourse |  |
| 🟡 | `POST` | `/api/v1/payments/checkout` | signed in | PaymentController.createCheckout |  |
| ⛔ | `POST` | `/api/v1/payments/webhook` | public | PaymentController.handleWebhook | Razorpay server-to-server only |
| ✅ | `POST` | `/api/v1/payments/course/create-order` | signed in | PaymentController.createCourseOrder | `{ courseId, couponCode? }` → Razorpay order (amount in paise) |
| ✅ | `POST` | `/api/v1/payments/course/verify` | signed in | PaymentController.verifyCoursePayment | `{ razorpayOrderId, razorpayPaymentId, razorpaySignature, courseId }` |
| ✅ | `POST` | `/api/v1/payments/course/redeem-coupon` | signed in | PaymentController.redeemCoupon | coupon that makes the price 0 |
| ✅ | `GET` | `/api/v1/plans` | public | PlanController.listActivePlans |  |
| ✅ | `GET` | `/api/v1/subscriptions/me` | signed in | SubscriptionController.getCurrentSubscription |  |
| ✅ | `GET` | `/api/v1/subscriptions/status` | signed in | SubscriptionController.getSubscriptionStatus |  |
| ✅ | `POST` | `/api/v1/subscriptions/cancel` | signed in | SubscriptionController.cancelSubscription |  |

### Learning, lessons, progress, certificates

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| ✅ | `GET` | `/api/v1/certificates/{certificateNumber}` | signed in | CertificateController.downloadCertificate | PDF download |
| ✅ | `GET` | `/api/v1/certificates/user/{userId}` | signed in | CertificateController.getUserCertificates |  |
| ✅ | `GET` | `/api/v1/certificates/verify/{certificateNumber}` | public | CertificateController.verifyCertificate |  |
| ✅ | `GET` | `/api/v1/learning/enrollments` | signed in | LearningController.myEnrollments |  |
| ✅ | `GET` | `/api/v1/learning/continue-learning` | signed in | LearningController.continueLearning |  |
| 🟡 | `GET` | `/api/v1/learning/activity-feed` | signed in | LearningController.activityFeed |  |
| 🟡 | `GET` | `/api/v1/learning/activity-feed/paginated` | signed in | LearningController.activityFeedPaginated |  |
| 🟡 | `GET` | `/api/v1/learning/activity-feed/stats` | signed in | LearningController.activityFeedStats |  |
| 🟡 | `GET` | `/api/v1/learning/activity-feed/course/{courseId}` | signed in | LearningController.activityFeedByCourse |  |
| 🟡 | `GET` | `/api/v1/learning/activity-feed/lesson/{lessonId}` | signed in | LearningController.activityFeedByLesson |  |
| 🟡 | `GET` | `/api/v1/learning/activity-feed/export` | signed in | LearningController.exportActivityFeed |  |
| ✅ | `POST` | `/api/v1/learning/progress/lesson/{lessonId}/complete` | signed in | LearningController.completeLesson |  |
| ✅ | `POST` | `/api/v1/learning/progress/lesson/{lessonId}/start` | signed in | LearningController.startLesson |  |
| ✅ | `GET` | `/api/v1/learning/progress/me` | signed in | LearningController.getMyProgress |  |
| ✅ | `GET` | `/api/v1/learning/certificates` | signed in | LearningController.myCertificates |  |
| ✅ | `GET` | `/api/v1/learning/certificates/verify/{certNumber}` | signed in | LearningController.verifyCertificate |  |
| ✅ | `GET` | `/api/v1/lessons/{id}` | signed in | LessonController.getLesson | lesson + contentBlocks; needs access (enrolled or free course) |
| ✅ | `GET` | `/api/v1/lessons/{lessonId}/content-blocks` | signed in | LessonController.listContentBlocks |  |
| ✅ | `POST` | `/api/v1/lessons/{lessonId}/summary/request` | signed in | LessonSummaryController.request |  |

### Quizzes

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| ✅ | `GET` | `/api/v1/assessment/quizzes/lesson/{lessonId}` | signed in | AssessmentController.getQuizzes |  |
| ✅ | `GET` | `/api/v1/assessment/quizzes/{quizId}/questions` | signed in | AssessmentController.getQuestions |  |
| ✅ | `POST` | `/api/v1/assessment/quizzes/{quizId}/attempts` | signed in | AssessmentController.startAttempt |  |
| ✅ | `POST` | `/api/v1/assessment/attempts/{attemptId}/submit` | signed in | AssessmentController.submitAttempt |  |
| ✅ | `GET` | `/api/v1/assessment/attempts/{attemptId}` | signed in | AssessmentController.getAttemptDetail |  |
| ✅ | `GET` | `/api/v1/assessment/attempts/me` | signed in | AssessmentController.myAttempts |  |
| ⛔ legacy | `POST` | `/api/v1/quiz-attempts/quizzes/{quizId}/start` | signed in | QuizAttemptController.startQuizAttempt |  |
| ⛔ legacy | `POST` | `/api/v1/quiz-attempts/{attemptId}/submit` | signed in | QuizAttemptController.submitAttempt |  |
| ⛔ legacy | `GET` | `/api/v1/quiz-attempts/{attemptId}/result` | signed in | QuizAttemptController.getAttemptResult |  |
| ⛔ legacy | `GET` | `/api/v1/quiz-attempts` | signed in | QuizAttemptController.getQuizAttempts |  |
| ⛔ legacy | `POST` | `/api/v1/quizzes` | Instructor, Admin, Super | QuizController.createQuiz |  |
| ⛔ legacy | `GET` | `/api/v1/quizzes/{quizId}` | signed in | QuizController.getQuiz |  |
| ⛔ legacy | `GET` | `/api/v1/quizzes/course/{courseId}` | signed in | QuizController.listQuizzesByCourse |  |
| ✅ | `GET` | `/api/v1/quiz-scores/courses/{courseId}` | signed in | QuizScoreController.getMyCourseQuizScore |  |

### Coding

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| 🟡 | `GET` | `/api/v1/code-playground/challenges/enrolled` | signed in | CodePlaygroundController.listEnrolledChallenges |  |
| 🟡 | `GET` | `/api/v1/code-playground/challenges` | signed in | CodePlaygroundController.listChallenges |  |
| 🟡 | `GET` | `/api/v1/code-playground/challenges/{challengeId}` | signed in | CodePlaygroundController.getChallenge |  |
| 🟡 | `GET` | `/api/v1/code-playground/challenges/difficulty/{difficulty}` | signed in | CodePlaygroundController.getChallengesByDifficulty |  |
| 🟡 | `POST` | `/api/v1/code-playground/challenges/{challengeId}/submit` | signed in | CodePlaygroundController.submitSolution |  |
| 🟡 | `POST` | `/api/v1/code-playground/execute` | signed in | CodePlaygroundController.executeCode |  |
| 🟡 | `POST` | `/api/v1/code-submissions` | signed in | CodeSubmissionController.submitCode |  |
| 🟡 | `GET` | `/api/v1/code-submissions/me` | signed in | CodeSubmissionController.getUserSubmissions |  |
| 🟡 | `GET` | `/api/v1/code-submissions/{submissionId}` | signed in | CodeSubmissionController.getSubmission |  |
| 🟡 | `POST` | `/api/v1/coding/run` | signed in | CodingController.runCode |  |
| 🟡 | `POST` | `/api/v1/coding/challenges/{challengeId}/submit` | signed in | CodingController.submit |  |
| 🟡 | `GET` | `/api/v1/coding/challenges/lesson/{lessonId}` | signed in | CodingController.getChallenges |  |
| 🟡 | `GET` | `/api/v1/coding/submissions/me` | signed in | CodingController.mySubmissions |  |
| 🟡 | `GET` | `/api/v1/coding/challenges/{challengeId}/submissions/latest` | signed in | CodingController.getLatestSubmission |  |

### AI and adaptive

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| 🟡 | `POST` | `/api/v1/adaptive/recommendations/{userId}` | Student, Instructor, Admin, Super | AdaptiveLearningController.generateRecommendations |  |
| 🟡 | `GET` | `/api/v1/adaptive/recommendations/{userId}` | Student, Instructor, Admin, Super | AdaptiveLearningController.getRecommendations |  |
| 🟡 | `GET` | `/api/v1/adaptive/weak-skills/{userId}` | Student, Instructor, Admin, Super | AdaptiveLearningController.getWeakSkills |  |
| 🟡 | `GET` | `/api/v1/ai/usage` | signed in | AiController.usage | remaining AI requests today |
| 🟡 | `POST` | `/api/v1/ai/chat` | signed in | AiController.chat |  |
| 🟡 | `POST` | `/api/v1/ai/explain-lesson` | signed in | AiController.explainLesson |  |
| 🟡 | `POST` | `/api/v1/ai/coding-hint` | signed in | AiController.codingHint |  |
| 🟡 | `POST` | `/api/v1/ai/generate-quiz` | signed in | AiController.generateQuiz |  |
| 🟡 | `POST` | `/api/v1/ai/recommend-learning` | signed in | AiController.recommendLearning |  |

### Gamification

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| ✅ | `GET` | `/api/v1/badges/me` | signed in | BadgeController.listBadges |  |
| 🟡 | `GET` | `/api/v1/gamification/leaderboard` | signed in | GamificationController.leaderboard |  |
| ✅ | `GET` | `/api/v1/gamification/me/xp` | signed in | GamificationController.myXp |  |
| ✅ | `GET` | `/api/v1/gamification/me/badges` | signed in | GamificationController.myBadges |  |
| ✅ | `GET` | `/api/v1/gamification/badges` | signed in | GamificationController.allBadges |  |
| ⛔ legacy | `GET` | `/api/v1/leaderboard` | signed in | LeaderboardController.getLeaderboard |  |

### Community

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| 🟡 | `GET` | `/api/v1/community/threads` | signed in | CommunityController.getThreads |  |
| 🟡 | `POST` | `/api/v1/community/thread` | signed in | CommunityController.createThread |  |
| 🟡 | `GET` | `/api/v1/community/course/{courseId}/threads` | signed in | CommunityController.getThreadsByCourse |  |
| 🟡 | `GET` | `/api/v1/community/lesson/{lessonId}/threads` | signed in | CommunityController.getThreadsByLesson |  |
| 🟡 | `GET` | `/api/v1/community/thread/{threadId}` | signed in | CommunityController.getThreadDetail |  |
| 🟡 | `DELETE` | `/api/v1/community/thread/{threadId}` | signed in | CommunityController.deleteThread |  |
| 🟡 | `POST` | `/api/v1/community/thread/{threadId}/reply` | signed in | CommunityController.addReply |  |
| 🟡 | `DELETE` | `/api/v1/community/reply/{replyId}` | signed in | CommunityController.deleteReply |  |
| 🟡 | `POST` | `/api/v1/community/thread/{threadId}/vote` | signed in | CommunityController.voteThread |  |
| 🟡 | `POST` | `/api/v1/community/reply/{replyId}/vote` | signed in | CommunityController.voteReply |  |

### Notifications

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| ✅ | `GET` | `/api/v1/notifications` | signed in | NotificationController.getNotifications |  |
| ✅ | `GET` | `/api/v1/notifications/unread-count` | signed in | NotificationController.unreadCount |  |
| ✅ | `PATCH` | `/api/v1/notifications/{Id}/read` | signed in | NotificationController.markRead |  |
| ✅ | `PATCH` | `/api/v1/notifications/read-all` | signed in | NotificationController.markAllRead |  |

### Mentors and mentorship

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| 🟡 | `POST` | `/api/v1/mentor/apply` | Instructor, Admin, Super | MentorController.apply |  |
| 🟡 | `PUT` | `/api/v1/mentor/profile` | Instructor, Admin, Super | MentorController.updateProfile |  |
| 🟡 | `GET` | `/api/v1/mentor/profile` | Instructor, Admin, Super | MentorController.getProfile |  |
| 🟡 | `PUT` | `/api/v1/mentor/availability` | Instructor, Admin, Super | MentorController.setAvailability |  |
| 🟡 | `GET` | `/api/v1/mentor/availability` | Instructor, Admin, Super | MentorController.getAvailability |  |
| 🟡 | `GET` | `/api/v1/mentor/earnings` | Instructor, Admin, Super | MentorController.getEarnings |  |
| 🟡 | `POST` | `/api/v1/mentor/payout` | Instructor, Admin, Super | MentorController.requestPayout |  |
| 🟡 | `POST` | `/api/v1/mentorship/bookings/create-order` | signed in | MentorshipBookingController.createOrder |  |
| 🟡 | `POST` | `/api/v1/mentorship/bookings/verify` | signed in | MentorshipBookingController.verifyPayment |  |
| 🟡 | `GET` | `/api/v1/mentorship/bookings/my` | signed in | MentorshipBookingController.getMyBookings |  |
| 🟡 | `GET` | `/api/v1/mentorship/bookings/mentor` | Instructor, Admin, Super | MentorshipBookingController.getMentorBookings |  |
| 🟡 | `GET` | `/api/v1/mentorship/bookings/{bookingId}` | signed in | MentorshipBookingController.getBooking |  |
| 🟡 | `POST` | `/api/v1/mentorship/reviews` | signed in | MentorshipReviewController.submitReview |  |
| 🟡 | `PUT` | `/api/v1/mentorship/reviews/{reviewId}/reply` | signed in | MentorshipReviewController.replyToReview |  |
| 🟡 | `POST` | `/api/v1/mentorship/sessions/schedule` | signed in | MentorshipSessionController.scheduleSession |  |
| 🟡 | `POST` | `/api/v1/mentorship/sessions/{sessionId}/complete` | signed in | MentorshipSessionController.completeSession |  |
| 🟡 | `POST` | `/api/v1/mentorship/sessions/{sessionId}/cancel` | signed in | MentorshipSessionController.cancelSession |  |
| 🟡 | `PUT` | `/api/v1/mentorship/sessions/{sessionId}/notes` | signed in | MentorshipSessionController.updateNotes |  |
| 🟡 | `PUT` | `/api/v1/mentorship/sessions/{sessionId}/meet-link` | signed in | MentorshipSessionController.updateMeetLink |  |
| 🟡 | `GET` | `/api/v1/mentorship/sessions/my` | signed in | MentorshipSessionController.getMySessions |  |
| 🟡 | `GET` | `/api/v1/mentorship/sessions/mentor` | signed in | MentorshipSessionController.getMentorSessions |  |
| 🟡 | `GET` | `/api/v1/mentorship/sessions/{sessionId}` | signed in | MentorshipSessionController.getSession |  |
| 🟡 | `GET` | `/api/v1/mentorship/sessions/{sessionId}/tasks` | signed in | MentorshipSessionController.getSessionTasks |  |
| 🟡 | `PUT` | `/api/v1/mentorship/sessions/tasks/{taskId}/status` | signed in | MentorshipSessionController.updateTaskStatus |  |
| 🟡 | `POST` | `/api/v1/mentorship/waitlist/{mentorId}` | signed in | MentorshipWaitlistController.joinWaitlist |  |
| 🟡 | `DELETE` | `/api/v1/mentorship/waitlist/{mentorId}` | signed in | MentorshipWaitlistController.leaveWaitlist |  |
| 🟡 | `GET` | `/api/v1/mentorship/waitlist/{mentorId}/status` | signed in | MentorshipWaitlistController.getWaitlistStatus |  |
| 🟡 | `GET` | `/api/v1/mentors` | public | PublicMentorController.listMentors |  |
| 🟡 | `GET` | `/api/v1/mentors/{mentorId}` | public | PublicMentorController.getMentor |  |
| 🟡 | `GET` | `/api/v1/mentors/{mentorId}/reviews` | public | PublicMentorController.getMentorReviews |  |
| 🟡 | `GET` | `/api/v1/mentors/{mentorId}/slots` | public | PublicMentorController.getMentorSlots |  |

### Feedback, contact, newsletter, features

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| ✅ | `POST` | `/api/v1/contact` | public | ContactController.submitContact |  |
| ✅ | `GET` | `/api/v1/contact/topics` | public | ContactController.getContactTopics |  |
| ✅ | `GET` | `/api/v1/contact/status/{submissionId}` | public | ContactController.getSubmissionStatus |  |
| ✅ | `GET` | `/api/v1/features` | public | FeatureFlagController.getAllFeatures |  |
| ✅ | `POST` | `/api/v1/feedback` | public | FeedbackController.submit |  |
| 🟡 | `POST` | `/api/v1/newsletter/subscribe` | public | NewsletterController.subscribe |  |

### Analytics

| | Method | Path | Auth | Controller.method | Notes |
|---|---|---|---|---|---|
| 🟡 | `GET` | `/api/v1/analytics/me/activity` | signed in | AnalyticsController.getMyActivity |  |
| ⛔ | `POST` | `/api/v1/analytics/track` | public | AnalyticsController.trackPageView | web page-view tracking |

### Instructor, mentor-management and admin endpoints (⛔ not for the mobile learner app)

Listed so the new project knows they exist; the web app covers them. Grouped by controller.

- **AdminBillingController**: `GET /admin/billing/stats`; `GET /admin/billing/payments`; `GET /admin/billing/subscriptions`
- **AdminContactController**: `GET /admin/contacts`; `GET /admin/contacts/{id}`; `PATCH /admin/contacts/{id}/status`
- **AdminCouponController**: `GET /admin/coupons`; `POST /admin/coupons`; `POST /admin/coupons/generate`; `PATCH /admin/coupons/{id}`; `GET /admin/coupons/{id}/redemptions`; `POST /admin/coupons/grant-access`
- **AdminCourseOwnerController**: `PUT /admin/courses/{courseId}/instructor`
- **AdminFeedbackController**: `GET /admin/feedback`; `GET /admin/feedback/stats`; `PATCH /admin/feedback/{id}`
- **AdminMentorController**: `GET /admin/mentors`; `GET /admin/mentors/{mentorId}/analytics/offerings`; `POST /admin/mentors/{mentorId}/approve`; `POST /admin/mentors/{mentorId}/suspend`; `GET /admin/mentors/payouts`; `POST /admin/mentors/payouts/{payoutId}/approve`; `POST /admin/mentors/payouts/{payoutId}/reject`; `POST /admin/mentors/reviews/{reviewId}/hide`
- **AdminRecycleBinController**: `GET /admin/recycle-bin/courses`; `POST /admin/recycle-bin/courses/{id}/restore`; `DELETE /admin/recycle-bin/courses/{id}`; `POST /admin/recycle-bin/courses/clear`; `GET /admin/recycle-bin/stats`
- **AdminSummaryController**: `GET /admin/summaries/overview`; `GET /admin/summaries/queue`; `POST /admin/summaries/publish`; `POST /admin/summaries/generate-missing`; `GET /admin/summaries/run`; `POST /admin/summaries/run/cancel`
- **AnalyticsController**: `GET /analytics/admin/dashboard`; `GET /analytics/courses/{courseId}`; `GET /analytics/admin/full`; `GET /analytics/platform/statistics`; `GET /analytics/admin/visitors`
- **AssessmentController**: `POST /assessment/quizzes`; `PUT /assessment/quizzes/{quizId}`; `DELETE /assessment/quizzes/{quizId}`; `POST /assessment/quizzes/{quizId}/questions`; `PUT /assessment/questions/{questionId}`; `DELETE /assessment/questions/{questionId}`
- **CodePlaygroundController**: `POST /code-playground`; `PUT /code-playground/challenges/{challengeId}`
- **CodingController**: `POST /coding/challenges/link`; `DELETE /coding/challenges/{challengeId}`
- **CommunityController**: `PATCH /community/thread/{threadId}/pin`; `PATCH /community/thread/{threadId}/lock`
- **CourseController**: `POST /instructor/courses`; `PUT /instructor/courses/{id}`; `PATCH /instructor/courses/{id}/publish`; `PATCH /instructor/courses/{id}/unpublish`; `DELETE /instructor/courses/{id}`; `GET /instructor/courses`; `GET /admin/courses`
- **CourseSyncApplyController**: `POST /admin/course-sync/apply`
- **CourseSyncExportController**: `POST /admin/courses/{courseId}/export`
- **CourseSyncMaintenanceController**: `POST /admin/course-sync/maintenance/retry-promotions`; `POST /admin/course-sync/maintenance/run-retention`
- **CourseSyncPlanController**: `POST /admin/course-sync/plan`
- **CourseSyncResolveController**: `POST /admin/course-sync/resolve`
- **CourseSyncScanController**: `POST /admin/course-sync/scan`
- **CourseSyncSessionController**: `GET /admin/course-sync/sessions/{sessionId}`; `POST /admin/course-sync/sessions/{sessionId}/plan`; `POST /admin/course-sync/sessions/{sessionId}/resolve`; `POST /admin/course-sync/sessions/{sessionId}/approve`; `GET /admin/course-sync/sessions/{sessionId}/result`; `GET /admin/course-sync/sessions`; `POST /admin/course-sync/sessions/{sessionId}/cancel`
- **EmailScheduleController**: `GET /admin/email-schedules`; `GET /admin/email-schedules/{id}`; `POST /admin/email-schedules`; `PUT /admin/email-schedules/{id}`; `DELETE /admin/email-schedules/{id}`; `POST /admin/email-schedules/{id}/run-now`
- **EmailTemplateController**: `GET /admin/email-templates`; `GET /admin/email-templates/{id}`; `POST /admin/email-templates`; `PUT /admin/email-templates/{id}`; `DELETE /admin/email-templates/{id}`; `POST /admin/email-templates/{id}/test`
- **FeatureFlagController**: `POST /features/{featureKey}/enable`; `POST /features/{featureKey}/disable`
- **GamificationController**: `POST /gamification/admin/badges`; `PUT /gamification/admin/badges/{badgeId}`; `DELETE /gamification/admin/badges/{badgeId}`; `GET /gamification/admin/xp-rewards`; `PUT /gamification/admin/xp-rewards/{action}`
- **InstructorAnalyticsController**: `GET /analytics/instructor/courses`
- **LegacyImportController**: `POST /admin/course-sync/legacy-import/course`; `POST /admin/course-sync/legacy-import/modules/{moduleId}/lessons`
- **LessonController**: `POST /lessons`; `PUT /lessons/{lessonId}`; `PUT /lessons/{lessonId}/free-preview`; `DELETE /lessons/{lessonId}`; `POST /lessons/{lessonId}/content-blocks`; `PUT /lessons/{lessonId}/content-blocks/{blockId}`; `DELETE /lessons/{lessonId}/content-blocks/{blockId}`; `POST /lessons/{lessonId}/content-blocks/upload-image`
- **LessonSummaryController**: `GET /lessons/{lessonId}/summary`; `POST /lessons/{lessonId}/summary/generate`; `PUT /lessons/{lessonId}/summary`; `DELETE /lessons/{lessonId}/summary`
- **MentorController**: `GET /mentor/analytics/offerings`
- **ModuleController**: `POST /modules`; `PUT /modules/{moduleId}`; `DELETE /modules/{moduleId}`
- **PlanController**: `POST /plans`; `PUT /plans/{id}`; `DELETE /plans/{id}`
- **QuizScoreController**: `GET /quiz-scores/courses/{courseId}/students/{studentId}`
- **UserController**: `GET /users`; `PATCH /users/{Id}/role`; `PATCH /users/{Id}/lock`; `PATCH /users/{Id}/unlock`; `GET /users/{Id}`; `GET /users/{Id}/enrollments`; `GET /users/{Id}/activity`; `POST /users/{Id}/send-email`

---

## 9. Decisions the owner must make (ask before building)

| # | Decision | Options |
|---|---|---|
| D1 | **How paid courses are sold in the app** | (a) Store in-app purchase for courses/plans (needs B10, store fees, price tiers); (b) no purchasing in the app — users buy on the website and the app only shows what they own (check the stores' current rules on mentioning or linking to outside purchase); (c) Razorpay inside the app only where store rules allow (e.g. mentorship sessions as person-to-person services; Google Play alternative billing in India). Get this checked against current store policy. |
| D2 | Framework | React Native + Expo (recommended) / Flutter / native |
| D3 | Social sign-in at launch | Email only for v1, or Google (+ Apple on iOS) via B5 |
| D4 | Offline lessons in v1? | Recommended: no (phase 3) |
| D5 | Push provider | Expo push service (simplest) or FCM/APNs directly |
| D6 | App identity | Package/bundle id (e.g. `com.devflowacademy.app`), store accounts (Google Play Console, Apple Developer), app name, support email, privacy policy URL (`/privacy` exists), data-safety answers |
| D7 | Analytics in the app | none / Firebase Analytics / the backend's own `POST /analytics/track` |

---

## 10. Phased plan (suggested)

| Phase | Backend | App | Exit criteria |
|---|---|---|---|
| 0. Prep (1 wk) | B2 secrets, B1 account deletion, B3 app config, B4 `.well-known` files, decide D1–D7 | Repo, Expo project, CI with EAS Build, theme tokens, API client with envelope + refresh interceptor, error mapping | Login works against staging on a real device |
| 1. MVP learner (3–5 wk) | B8 outline, B9 home | Auth, home, catalogue, course detail, free samples, free enrolment, player (text/image/code/video/PDF), progress, quizzes, notifications (polling), profile, certificates, feedback, delete account, dark mode | Internal testing track / TestFlight; crash-free sessions ≥ 99% |
| 2. Money + reach (2–4 wk) | B5 Google/Apple sign-in, B6 push, B7 token rotation, B10 if D1=(a) | Paid courses per D1, coupons, push, deep links | Public release on both stores |
| 3. Engagement (3–4 wk) | B12 if needed, B11 | Coding challenges, AI tutor, community, leaderboard, mentorship booking and sessions | Feature parity with the web for learners |
| 4. Offline + polish | B13, B14, B15 | Offline lessons, performance, accessibility audit | — |

**Store-release checklist:** privacy policy URL, Google Play data-safety form and Apple privacy labels (account data,
purchase history, usage data, crash logs), in-app account deletion (B1), Sign in with Apple if Google sign-in is offered
on iOS, demo account for reviewers, content rating questionnaire, screenshots for phone and tablet, support URL.

**Testing:** unit tests for ported logic (prices, coupons, Markdown rules), component tests, an end-to-end suite
(Maestro or Detox) for login → enrol → complete lesson → quiz; run against **staging**, never production. Use
Razorpay **test keys** on staging.

---

## 11. Facts and constraints to remember

- Production (devflowacademy.com) is live with real users and payments: read-only for development and tests.
- Backend tests: `gradlew test` with JDK 17 (about 1,133 tests). Web tests: `react-scripts test --watchAll=false`
  (about 1,039). Keep both green when changing shared backend code for mobile.
- The web app must keep working: every backend change for mobile must be backward compatible (Bearer mode and cookie
  mode both stay).
- Everything the server sends is already sanitised for the web, but the app must still treat `EMBEDDED` blocks and
  Markdown HTML as untrusted (render in a sandboxed WebView or strip HTML).
- Course URLs are `https://devflowacademy.com/courses/{slug}`, sample lessons
  `/courses/{slug}/lessons/{lessonId}`, topics `/learn/{topic}`, mentors `/mentors/{mentorId}`, certificates verify
  `/verify/{certificateNumber}` — use these for sharing and deep links.
- `docs/PHASE_PLAN.md` in the repository is the running tracker for the web/backend work (security fixes, coupons,
  SEO, free samples, AdSense runbook); read it for history.
