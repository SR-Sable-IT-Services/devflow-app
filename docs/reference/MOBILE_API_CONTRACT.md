# Dev Flow Academy — Mobile API Contract (facts from the code)

Prepared for the Flutter mobile app. Source: `learning-platform/` (Spring Boot) read on 2026-12-09. **No code was changed.**

**How to read this file**

- Everything here comes from reading controllers, DTOs, entities and services. Class and method names are given so
  each fact can be checked.
- **"NOT IMPLEMENTED"** = it is not in the code.
- **"(static reading)"** = derived from how the code and Spring behave, but not executed. Everything else is a direct
  quote of what the code says.
- JSON examples use made-up values with the **exact field names** from the DTOs. `null` marks a field that can be null.
- All paths are relative to the base URL `https://devflowacademy.com/api/v1` (every controller gets the `/api/v1`
  prefix from `WebMvcConfig`).

**Section numbers 1–12 match your request.** Section 11 (global rules: envelope, pagination, errors) applies to every
endpoint, read it first. Section 13 is the table of endpoints the web app calls that do not exist. Section 14 lists
other code behaviours the mobile client must know.

## 0. Corrections to the earlier `docs/MOBILE_APP_CONTEXT.md` (found while reading the code)

| Earlier statement | What the code actually says |
|---|---|
| Roles are `STUDENT`, … | The default role of a new user is **`USER`** (`UserServiceImpl.registerUser`). Valid roles: `USER`, `INSTRUCTOR`, `ADMIN`, `SUPER_ADMIN` (`UserAdminPolicy.ROLES`). Some `@PreAuthorize` rules mention `STUDENT`, which no user has. |
| Avatars are served from `/avatars/{file}` | Upload returns `https://<server-url>/api/v1/avatars/<uuid>.<ext>` |
| Quiz attempt: `POST /assessment/quizzes/{id}/attempts` | It **requires the query param `enrollmentId`** (400 without it) |
| `POST /learning/progress/lesson/{id}/complete` | **`courseId` query param is effectively required** (see 5.3) |
| Notification has `isRead` | The JSON key is **`read`** (Jackson naming of `boolean isRead()`) |
| Lesson has `durationSeconds` | Lesson has **`duration`** (seconds). `durationSeconds` exists only on content blocks. |
| Server times are IST | Timestamps are `LocalDateTime` with **no zone or offset**; the code sets no application time zone (see 11.7) |
| `GET /learning/dashboard` is used by the web | Only appears in a test file, the web does not call it |

---

## 1. Auth

Common: all six endpoints are public (no token). `POST /auth/login`, `/register`, `/forgot-password`,
`/reset-password` are additionally rate-limited per IP (see 11.5).

### 1.0 Bearer mode (what a native app uses)

`AuthCookieService.isBrowserRequest(request)` is true only when the request has header `X-Requested-With: XMLHttpRequest`.

| Request | Behaviour |
|---|---|
| **Without** that header (Flutter default) | `accessToken` and `refreshToken` are returned **in the JSON body**. Nothing is set in cookies. **Confirmed in code** (`AuthController.login`, `.refresh`). |
| With that header (the website) | Tokens go only into HttpOnly cookies; `accessToken` and `refreshToken` in the body are `null`. |

Rules for the Flutter client: never send `X-Requested-With`; send `Authorization: Bearer <accessToken>` on protected calls.
(`JwtAuthenticationFilter.extractToken` reads the Bearer header first; cookies only if no Bearer header.)

### 1.1 `POST /auth/login`

- Auth: public.
- Body:

| Field | Type | Required | Validation |
|---|---|---|---|
| `email` | string | yes | `@NotBlank`, `@Email` |
| `password` | string | yes | `@NotBlank` (no length rule on login) |

- 200, `message` = `"Login successful"`, `data` (`AuthResponse`):

```json
{
  "accessToken": "eyJhbGciOiJIUzI1NiJ9...",
  "refreshToken": "7f0c2c64-8d3e-4b1f-9a7e-2b8f6a1d9c11",
  "tokenType": "Bearer",
  "id": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
  "email": "asha@example.com",
  "firstName": "Asha",
  "lastName": "Rao",
  "role": "USER",
  "avatarUrl": null
}
```

Types: all strings except `id` (UUID string). `avatarUrl` is nullable. `tokenType` is always `"Bearer"`.
(The Java field is `Id`, but its getter is `getId()`, so the JSON key is `id`.)

- Errors:

| Status | `errorCode` | `message` | When |
|---|---|---|---|
| 400 | `VALIDATION_ERROR` | `Validation failed: email: must not be blank; …` | missing/blank/invalid fields |
| 400 | `BAD_REQUEST` | `Malformed or missing request parameter` | body missing or not JSON |
| 401 | `INVALID_CREDENTIALS` | `Bad credentials` | wrong password, unknown email (static reading: Spring hides "user not found") |
| 401 | `AUTHENTICATION_FAILED` | `Authentication failed` | account `LOCKED` or `INACTIVE` (static reading: `CustomUserDetailsService` marks them locked/disabled) |
| 429 | `RATE_LIMIT_EXCEEDED` | `Too many requests — please slow down and try again later.` | per-IP limit (11.5) |

- Notes: the email is **not** lower-cased on login (it is lower-cased on register). Whether `Asha@x.com` matches
  `asha@x.com` depends on the database collation, which is not in the code. There is **no failed-attempt lockout** in code
  (`failedLoginAttempts` is only reset when an admin unlocks), only the IP rate limit.

### 1.2 `POST /auth/register`

- Auth: public. Body (`RegisterRequest`):

| Field | Type | Required | Validation |
|---|---|---|---|
| `firstName` | string | yes | `@NotBlank`, `@Size(min=2, max=50)` |
| `lastName` | string | yes | `@NotBlank`, `@Size(min=2, max=50)` |
| `email` | string | yes | `@NotBlank`, `@Email` |
| `password` | string | yes | `@NotBlank`, `@Size(min=8, max=100)` |

**Password rules: only length 8–100.** There is no complexity rule (no digit/upper/symbol requirement) anywhere in the code.

- 201, `message` = `"Registration successful"`, `data` is a `UserResponse` (**no tokens**; call login next):

```json
{
  "id": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
  "firstName": "Asha",
  "lastName": "Rao",
  "email": "asha@example.com",
  "role": "USER",
  "status": "ACTIVE",
  "avatarUrl": null,
  "isEmailVerified": false,
  "lastLoginAt": null,
  "createdAt": "2026-12-09T10:15:30.123456"
}
```

- Errors: 400 `VALIDATION_ERROR` (messages are Hibernate Validator defaults such as `size must be between 8 and 100`,
  `must not be blank`, `must be a well-formed email address`; format `Validation failed: field: msg; field: msg`, order not
  fixed); **409 `CONFLICT` `Email already registered`**; 429 rate limit.
- A welcome email is sent best-effort; failure does not fail registration. No email verification is required to log in.

### 1.3 `POST /auth/refresh`

- Auth: public. Body (Bearer mode): `{ "refreshToken": "<uuid string>" }`. The body is optional at the Spring level
  (`@RequestBody(required=false)`) and is **not** `@Valid`-checked: a missing/blank token gives the 401 below.
- 200, `message` = `"Token refreshed"`, `data` = same shape as login (new `accessToken`; **`refreshToken` is the same one you sent**):

```json
{ "accessToken": "eyJ...new", "refreshToken": "7f0c2c64-8d3e-4b1f-9a7e-2b8f6a1d9c11", "tokenType": "Bearer",
  "id": "b35eecce-...", "email": "asha@example.com", "firstName": "Asha", "lastName": "Rao", "role": "USER", "avatarUrl": null }
```

- **Is the refresh token rotated? NO.** The code comment says "Return the same refresh token — issue a new one only on explicit
  rotation", and no rotation endpoint exists. A refresh token is an opaque random UUID stored in the DB with a fixed expiry of
  **7 days from login** (`jwt.refresh-expiration-ms` = 604800000); using it does not extend it.
- Errors: **401** `{"success":false,"message":"Invalid or expired refresh token","errorCode":"INVALID_TOKEN"}` for a missing, unknown, revoked or expired token.
  429 if the global limit is hit.
- The refresh path does **not** check whether the account is locked (it loads the user by id and issues a token), see section 14.

### 1.4 `POST /auth/logout`

- Auth: public. Body (Bearer mode): `{ "refreshToken": "<uuid>" }`.
- 200, `message` = `"Logged out successfully"`, no `data`. The refresh token is marked revoked. The **access token is not
  revoked** (stateless; it stays valid until it expires).
- Errors: **400** `BAD_REQUEST` `refreshToken is required` when the body/token is missing or blank (Bearer mode). An unknown token is silently accepted (200).

### 1.5 `POST /auth/forgot-password`

- Body: `{ "email": "asha@example.com" }`: `@NotBlank`, `@Email`.
- Always 200 `message` = `"If the email exists, a reset link has been sent"` (also when the email does not exist, by design).
  400 `VALIDATION_ERROR` for a blank/invalid email.
- The email contains a link `https://devflowacademy.com/reset-password?token=<uuid>` (built from `app.frontend-url`). The token is a
  random UUID, **valid 30 minutes, single use** (`PasswordResetTokenServiceImpl`).

### 1.6 `POST /auth/reset-password`

- Body: `{ "token": "<uuid>", "newPassword": "..." }`: `token` `@NotBlank`; `newPassword` `@NotBlank`, `@Size(min=8, max=100)`.
- 200 `message` = `"Password reset successful"`.
- Errors (all HTTP 400 with `errorCode` **`BAD_REQUEST`**: the code throws `INVALID_RESET_TOKEN`/`EXPIRED_RESET_TOKEN` but
  `GlobalExceptionHandler` replaces every `BadRequestException` code with `BAD_REQUEST`):
  `Invalid or unknown reset token` | `Reset token has expired. Please request a new password reset.` | `VALIDATION_ERROR`.
- Resetting a password does **not** revoke existing refresh tokens (`RefreshTokenService.deleteByUser` exists but is never called).

---

## 2. Users

### 2.1 `GET /users/me`

- Auth: signed in. 200 `data` = full `UserResponse` (`UserController.toUserResponse`):

```json
{
  "id": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
  "firstName": "Asha",
  "lastName": "Rao",
  "email": "asha@example.com",
  "role": "USER",
  "status": "ACTIVE",
  "avatarUrl": "https://devflowacademy.com/api/v1/avatars/1f3c....png",
  "isEmailVerified": false,
  "lastLoginAt": "2026-12-09T10:20:00.5",
  "createdAt": "2026-12-01T08:00:00.1"
}
```

Nullable: `avatarUrl`, `lastLoginAt`. `role` values in use: `USER`, `INSTRUCTOR`, `ADMIN`, `SUPER_ADMIN`. `status` values seen in code:
`ACTIVE`, `LOCKED`, `INACTIVE`. `isEmailVerified` is `false` for password sign-ups (nothing in code sets it to true except OAuth sign-up).
`avatarUrl` is rewritten by `normalizeAvatarUrl` so old `/avatars/` addresses become `/api/v1/avatars/`.
Errors: 401 (no/invalid token).

### 2.2 `PUT /users/me`

- Body (`UpdateProfileRequest`), all fields optional (null = unchanged):

| Field | Type | Validation |
|---|---|---|
| `firstName` | string | `@Size(min=2, max=50)` when present (an empty string `""` fails) |
| `lastName` | string | `@Size(min=2, max=50)` when present |
| `avatarUrl` | string | none (any string is stored as is) |

- 200 `message` = `"Profile updated"`, `data` = `UserResponse` (as 2.1). Errors: 400 `VALIDATION_ERROR`, 401.
- `email` cannot be changed through this endpoint (not in the DTO).

### 2.3 `POST /users/me/avatar` (related)

- `multipart/form-data`, part name **`file`**. Max 5 MB; allowed `image/jpeg`, `image/png`, `image/webp`, `image/gif`, checked by file signature.
- 200 `message` = `"Avatar updated"`, `data` = `UserResponse` with the new `avatarUrl`.
- Errors (static reading, not run): `ImageUploadValidator` throws `ResponseStatusException(400, "No file uploaded." / invalid type / too large)`.
  `GlobalExceptionHandler` has no handler for `ResponseStatusException` but has a catch-all `Exception` handler, so these probably surface as
  **500 `INTERNAL_ERROR` `An unexpected error occurred`** instead of 400. Verify before relying on the message.
  Multipart size above the servlet limit gives 413 `FILE_TOO_LARGE` (message says 10 MB).

### 2.4 `PATCH /users/me/password`

- Body (`ChangePasswordRequest`):

| Field | Type | Required | Validation |
|---|---|---|---|
| `currentPassword` | string | yes | `@NotBlank` |
| `newPassword` | string | yes | `@NotBlank`, `@Size(min=8, max=100)` |

- 200 `message` = `"Password changed"`, no `data`.
- Errors: 400 `BAD_REQUEST` `Current password is incorrect` (the code's `WRONG_PASSWORD` is replaced by `BAD_REQUEST`); 400 `VALIDATION_ERROR`; 401.
- Existing sessions/refresh tokens are **not** revoked. Accounts created only through Google/Microsoft have no password hash; the
  code has no special handling for them here.

---

## 3. Courses, modules, lessons

### 3.1 `GET /courses`

- Auth: **public**. Query params:

| Param | Type | Default | Behaviour |
|---|---|---|---|
| `search` | string | none | case-insensitive `LIKE` on title **or** description, published courses only. **If given, `category` is ignored.** |
| `category` | string | none | exact match on `category`, published only |
| `page` | int | 0 | values below 0 become 0 |
| `size` | int | 20 | clamped to **1..100** |

- Always only `status = PUBLISHED`, not deleted, sorted `createdAt` descending (no other sort option).
- 200 `data` = `PageResponse<CourseResponse>` (envelope in 11.2). Exact item (`CourseResponse`, all keys always present, null shown as `null`):

```json
{
  "content": [
    {
      "id": "079cb849-c33f-4bd1-89e7-d135fc52b4c5",
      "title": "Core Java Questionz",
      "description": "Long markdown or plain text …",
      "shortDescription": "Comprehensive Core Java interview prep with deep theory.",
      "slug": "core-java-questionz",
      "thumbnailUrl": "https://devflowacademy.com/api/v1/content/course-1.png",
      "status": "PUBLISHED",
      "difficultyLevel": "INTERMEDIATE",
      "category": "Programming",
      "tags": "java,interview,oop",
      "language": "en",
      "instructorId": "11111111-2222-3333-4444-555555555555",
      "instructorName": "Sushen Sable",
      "isFree": false,
      "price": 499.00,
      "originalPrice": null,
      "offerPrice": 99.00,
      "offerExpiresAt": null,
      "estimatedDurationMinutes": 900,
      "enrolledCount": 12,
      "averageRating": 4.5,
      "reviewCount": 3,
      "createdAt": "2026-03-01T10:00:00"
    }
  ],
  "page": 0, "size": 20, "totalElements": 1, "totalPages": 1, "first": true, "last": true
}
```

Types: strings except `isFree` (bool), `price`/`originalPrice`/`offerPrice`/`averageRating` (JSON numbers from `BigDecimal`),
`estimatedDurationMinutes` (int), `enrolledCount`/`reviewCount` (long), `offerExpiresAt`/`createdAt` (date-time string).
**Nullable (can be null):** `description`, `shortDescription`, `slug` (only courses created before slugs existed and not yet back-filled), `thumbnailUrl`,
`difficultyLevel`, `category`, `tags`, `language`, `instructorId`, `instructorName` (null/absent when the instructor cannot be loaded; it is only set when non-empty, so treat as nullable), `price`, `originalPrice`, `offerPrice`,
`offerExpiresAt`, `estimatedDurationMinutes`, `averageRating`, `reviewCount`.
`isFree` is the **effective** rule: true if the flag is set, or `offerPrice` is not > 0 and `price` is null or 0 (`CourseAccessService.isFree`).
Price actually charged = `offerPrice` if > 0, else `price` (`CouponPricing.payablePrice`). `difficultyLevel` values: not enforced by code (the web shows BEGINNER / INTERMEDIATE / ADVANCED).
`tags` is one comma-separated string. `status` is always `PUBLISHED` in this list.

- Errors: 400 `BAD_REQUEST` `Malformed or missing request parameter` for a non-numeric `page`/`size`.

### 3.2 `GET /courses/{id}`

- Auth: public. `{id}` is a **string**: a UUID or a slug.
  - UUID → `getCourseById`: returns the course if not deleted, **whatever its status (DRAFT included)**.
  - slug → published courses only (lower-cased).
- 200 `data` = one `CourseResponse` (same keys as 3.1), `enrolledCount` = active or completed enrolments.
- Errors: 404 `NOT_FOUND` `Course not found with id : '<uuid>'` or `Course not found with slug : '<slug>'`.

### 3.3 `GET /courses/categories`

- Auth: public. 200 `data` = **list of strings** (not objects), distinct, sorted, from published non-deleted courses, nulls excluded:

```json
["DevOps", "Programming", "Web Development"]
```

### 3.4 `GET /courses/{id}/modules`

- Auth: public. `{id}` must be a **UUID** (a slug gives 400 `Malformed or missing request parameter`).
- **No check of course status or access**: returns modules of draft courses too. Order: `orderIndex` ascending.
- 200 `data` = array of `CourseModuleResponse`. **`lessons` is always an empty array here** (lessons are not embedded; call 3.5 per module):

```json
[
  {
    "id": "aaaaaaaa-0000-4000-8000-000000000001",
    "courseId": "079cb849-c33f-4bd1-89e7-d135fc52b4c5",
    "title": "Java Fundamentals",
    "description": "Intro module",
    "orderIndex": 1,
    "estimatedDurationMinutes": 120,
    "createdAt": "2026-03-01T10:00:00",
    "lessons": []
  }
]
```

Nullable: `description`, `estimatedDurationMinutes`. Unknown course id → 200 with `[]`.

### 3.5 `GET /modules/{moduleId}/lessons`

- Auth: **public** (so the curriculum can be shown before enrolling). `{moduleId}` UUID. Order: `orderIndex` ascending.
- 200 `data` = array of `LessonResponse` **without** content:

```json
[
  {
    "id": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
    "moduleId": "aaaaaaaa-0000-4000-8000-000000000001",
    "title": "Java 8 Quick Syntax Reference",
    "type": "ARTICLE",
    "contentUrl": null,
    "duration": 480,
    "orderIndex": 1,
    "createdAt": "2026-03-01T10:00:00",
    "summary": null,
    "summaryStatus": "PUBLISHED",
    "freePreview": false,
    "contentBlocks": []
  }
]
```

| Field | Type | Notes |
|---|---|---|
| `id`, `moduleId` | UUID string | |
| `title` | string | |
| `type` | string | **Not `contentType`.** Documented values (entity comment, not enforced): `VIDEO`, `ARTICLE`, `QUIZ`, `CODE`, `FILE`. Code that decides behaviour treats only `QUIZ` and `CODE` specially. Treat unknown values as text. |
| `contentUrl` | string \| null | direct video/file URL. **`null` unless the caller may access the course** (free course, enrolled user, the instructor, or an admin). |
| `duration` | int \| null | **seconds** (entity comment). There is **no `durationSeconds` field** on a lesson. |
| `orderIndex` | int | 1-based within the module |
| `createdAt` | date-time string | |
| `summary` | string \| null | **always null in this list** (the list clears it) |
| `summaryStatus` | string \| null | `null`, `"AI_DRAFT"` or `"PUBLISHED"` |
| `freePreview` | bool | flag set by instructors. Note: it does **not** grant access through `GET /lessons/{id}` (see 6.1); it only drives the public sample-lesson pages |
| `contentBlocks` | array | always `[]` in this list |

---

## 4. Enrolment

### 4.1 `GET /enrollments`

- Auth: signed in. Query: `page` (default 0), `size` (default 20), **no sort, no filter, no size cap or validation** (`PageRequest.of(page, size)`).
- 200 `data` = **`PageResponse<EnrollmentResponse>`** (paged, not a plain list). All of the user's non-deleted enrolments (every status).
- Exact item (`EnrollmentResponse`):

```json
{
  "id": "e1e1e1e1-0000-4000-8000-000000000001",
  "userId": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
  "courseId": "079cb849-c33f-4bd1-89e7-d135fc52b4c5",
  "status": "ACTIVE",
  "progressPercentage": 0.0,
  "completedAt": null,
  "createdAt": "2026-12-09T10:30:00",
  "thumbnail": "https://devflowacademy.com/api/v1/content/course-1.png",
  "title": "Core Java Questionz"
}
```

`status` values (entity comment): `ACTIVE`, `COMPLETED`, `CANCELLED`, `EXPIRED`. `progressPercentage` is a double 0.0–100.0 (nullable in the entity;
new enrolments get 0.0). Nullable: `completedAt`, `thumbnail`, `title` (copied from the course at enrolment time; they do **not** follow later course edits).
`paymentStatus` exists on the entity but is **not** returned.
- **The web uses `GET /learning/enrollments` instead**, which has filters: `status` (`all` | `in_progress` | `completed` | `not_started` | `active` | `cancelled` | `expired`, default `all`),
  `search` (title contains), `sort` (`last_accessed` (default), `title`, `progress`, `enrolled_date`), `page`, `size` (1–100). Same item and `PageResponse` shape.
  Errors there: 400 `BAD_REQUEST` with the messages `Invalid status. Allowed values: all, in_progress, completed, not_started, active, cancelled, expired`,
  `Invalid sort. Allowed values: last_accessed, title, progress, enrolled_date`, `Size must be between 1 and 100`, `Page must be >= 0`.

### 4.2 `POST /enrollments?courseId={uuid}`

- Auth: signed in. **Query param `courseId` (UUID), not a body.** Free courses only.
- 201 `message` = `"Enrolled successfully"`, `data` = `EnrollmentResponse` (as above, `status` `"ACTIVE"`, `progressPercentage` `0.0`, `completedAt` null).
- **Paid course:** 400 `BAD_REQUEST` `This is a paid course — purchase it to enroll.` (the code's `PAYMENT_REQUIRED` is replaced by `BAD_REQUEST`). Use the payment flow (section 10).
- Other errors: 400 `Selected course is currently not available to enroll` (course missing, deleted or not `PUBLISHED`);
  400 `User is already enrolled in this course.`; 400 `Malformed or missing request parameter` (no/invalid `courseId`); 401.

### 4.3 `GET /enrollments/courses/{courseId}`

- Auth: signed in. 200 `data` = the user's `EnrollmentResponse` for that course (any status, including CANCELLED).
- 404 `NOT_FOUND` `Enrollment not found with userId+courseId : '<userId>+<courseId>'` when not enrolled (this is how to test "am I enrolled?").

---

## 5. Progress

Progress is stored **per lesson and per user** (`LessonProgress`), and the course percentage is stored on the **enrolment**.

### 5.1 `GET /learning/progress/me`

- Auth: signed in. No params, **not paged, not per course**: it returns every lesson-progress row of the user across all courses.
- 200 `data` = array of `LessonProgressResponse`:

```json
[
  {
    "id": "c1c1c1c1-0000-4000-8000-000000000001",
    "userId": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
    "lessonId": "fa773e0f-8ec8-4183-8876-f479d2de1331",
    "status": "COMPLETED",
    "watchTime": 0,
    "completedAt": "2026-12-09T10:40:00",
    "createdAt": "2026-12-09T10:35:00"
  }
]
```

- **A completed lesson** = a row with `status: "COMPLETED"` and `completedAt` set. `status` values: `NOT_STARTED`, `IN_PROGRESS`, `COMPLETED`.
  A lesson never started has **no row**. `watchTime` is an int (default 0; the API has no way to update it). `completedAt` is null unless completed.

### 5.2 `POST /learning/progress/lesson/{lessonId}/start`

- Auth: signed in. No body. 200 `data` = `LessonProgressResponse` (as above). Creates the row if missing and sets `IN_PROGRESS` if it was `NOT_STARTED`;
  a `COMPLETED` row stays completed. **No access/enrolment check and no check that the lesson exists** (static reading of `LearningServiceImpl.markLessonInProgress`).

### 5.3 `POST /learning/progress/lesson/{lessonId}/complete?courseId={uuid}`

- Auth: signed in. Query: `courseId` (UUID, declared optional) and `watchTime` (the web sends it; **the server ignores it**: not a declared parameter).
- 200 `data` = `LessonProgressResponse` with `status: "COMPLETED"` and `completedAt` = now (it is overwritten on every call, even if already completed).
- Side effects, in order: (1) the lesson row is saved as COMPLETED, and on the first completion XP and the daily streak are awarded; (2) the controller then calls
  `courseProgressService.calculateCourseProgress(userId, courseId)`, which **updates the enrolment's `progressPercentage`**, sets the enrolment to `COMPLETED` at 100 %,
  and issues the certificate on first completion.
- **If `courseId` is missing or the user has no enrolment for it, step 2 throws 404** `NOT_FOUND` `Enrollment not found with userId+courseId : '<userId>+null'`, **after** the lesson was
  already saved as COMPLETED (the service is not transactional, `//@Transactional` is commented out). So the mobile app **must always send `courseId`**, and a 404 here does not mean the lesson was not saved.
- Percentage = completed lessons ÷ all non-deleted lessons of the course × 100 (all modules; quiz/code lessons count the same).

### 5.4 `GET /learning/continue-learning`

- Auth: signed in. Not paged; one entry per **`ACTIVE`** enrolment (completed/cancelled are excluded). Sorted: courses already started (progress > 0) first, by progress descending; then the rest.
- 200 `data`:

```json
[
  {
    "enrollmentId": "e1e1e1e1-0000-4000-8000-000000000001",
    "courseId": "079cb849-c33f-4bd1-89e7-d135fc52b4c5",
    "courseTitle": "Core Java Questionz",
    "courseThumbnail": "https://devflowacademy.com/api/v1/content/course-1.png",
    "progressPercentage": 33.3,
    "lastLessonTitle": "Streams in Java",
    "nextLessonId": "fa773e0f-8ec8-4183-8876-f479d2de1331"
  }
]
```

- **Naming trap:** `lastLessonTitle` is the title of the **next** lesson to do (the first not-completed lesson in course order), not the last one done. `nextLessonId` and
  `lastLessonTitle` are `null` when every lesson is completed or the course has no lessons. `courseTitle`/`courseThumbnail` are null if the course was deleted. `progressPercentage` is never null here.

---

## 6. Lessons

### 6.1 `GET /lessons/{id}`

- Auth: **signed in** (not in the public list). Access rule (`CourseAccessService.requireLessonAccess`): the course is free, **or** the caller is admin / the course's instructor / has a non-`CANCELLED` enrolment.
  `freePreview` does **not** open this endpoint.
- 200 `data` (`LessonResponse` with blocks). All keys always present:

```json
{
  "id": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
  "moduleId": "aaaaaaaa-0000-4000-8000-000000000001",
  "title": "Java 8 Quick Syntax Reference",
  "type": "ARTICLE",
  "contentUrl": null,
  "duration": 480,
  "orderIndex": 1,
  "createdAt": "2026-03-01T10:00:00",
  "summary": "Short reviewed summary text …",
  "summaryStatus": "PUBLISHED",
  "freePreview": true,
  "contentBlocks": [
    {
      "id": "d1d1d1d1-0000-4000-8000-000000000001",
      "lessonId": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
      "contentType": "TEXT",
      "contentBody": "# Lambda Syntax\n\n```java\nRunnable r = () -> System.out.println(\"hi\");\n```",
      "mediaUrl": null,
      "codeLanguage": null,
      "sortOrder": 1,
      "durationSeconds": null
    }
  ]
}
```

- `contentBlocks` item fields (`ContentBlockResponse`): `id`, `lessonId` (UUID strings), `contentType` string, `contentBody` string|null, `mediaUrl` string|null,
  `codeLanguage` string|null, `sortOrder` int, `durationSeconds` int|null. **Blocks are sorted by `sortOrder` ascending.**
  `contentType` values (entity comment): `TEXT` (Markdown), `VIDEO` (usually a YouTube address in `mediaUrl` or `contentBody`), `CODE`, `IMAGE` (`mediaUrl`, alt text in `contentBody`),
  `FILE` (document/PDF address), `EMBEDDED` (HTML). Unknown values are rendered by the web as Markdown text.
- **`summary`** is non-null **only when `summaryStatus` is `"PUBLISHED"`**. An unreviewed AI draft is never included here.
- **All possible `summaryStatus` values:** `null` (no summary), **`"AI_DRAFT"`**, **`"PUBLISHED"`** (the only two constants in `LessonSummaryStatus`).
- Errors: 401 `UNAUTHORIZED` `Authentication required`; **403 `ACCESS_DENIED` `Enroll in this course to access its lessons.`**; 404 `NOT_FOUND` `Lesson not found with Id : '<uuid>'`; 400 for a non-UUID id.

### 6.2 `POST /lessons/{lessonId}/summary/request`

- Auth: signed in **and** able to read the lesson (same access rule as 6.1). No body.
- 200 `data` (`LearnerSummaryResponse`):

```json
{ "summary": "One or two sentences on what the lesson teaches…\n\n- Key point", "status": "AI_DRAFT" }
```

`status` is `"AI_DRAFT"` or `"PUBLISHED"`. A draft is **not reviewed**: show it as such.

- **Behaviour:**
  1. If the lesson already has a stored summary (draft **or** published) it is returned immediately with its status. There is **no error** for "already exists" or "pending", and **it does not count against the daily limit**.
  2. Otherwise the server generates one with AI (one request per lesson at a time; a concurrent caller receives the first one's result), stores it as `AI_DRAFT`, notifies the admins, and returns it.
- **Daily limit:** per user, **5 generations per day** (`ai.summary.user-daily-limit`, default 5), on its own counter (separate from the AI-tutor quota). The counter is incremented **before** the AI call, so a failed generation still uses one. A global cap of 400 per day (`ai.summary.daily-budget`) also applies.
  The counter key uses the server's local date; the AI-usage `resetAt` is computed in UTC (see 14).
- Errors:

| Status | `errorCode` | `message` |
|---|---|---|
| 400 | `BAD_REQUEST` | `Quiz and coding lessons do not get a summary.` |
| 400 | `BAD_REQUEST` | `This lesson has too little text to summarise.` (fewer than 400 characters of text) |
| 400 | `BAD_REQUEST` | `This lesson is too long to summarise in one go.` (over 60 000 characters) |
| 400 | `BAD_REQUEST` | `The AI could not write a usable summary. Please try again.` |
| 429 | `TOO_MANY_REQUESTS` | `Daily AI request limit of 5 reached. Try again tomorrow.` |
| 429 | `TOO_MANY_REQUESTS` | `AI summaries are paused for today. Please try again tomorrow.` |
| 403 | `ACCESS_DENIED` | `Enroll in this course to access its lessons.` |
| 404 | `NOT_FOUND` | `Lesson not found with id : '<uuid>'` |
| 401 | `UNAUTHORIZED` | `Authentication required` |

Failures of the AI provider itself are not mapped specially in this code (they come back through the generic handler: 500 `INTERNAL_ERROR` unless the service wraps them).

---

## 7. Quizzes (`/assessment/**`)

Access: all learner endpoints need a signed-in user. Quiz/lesson access errors: 403 `ACCESS_DENIED` `Enroll in this course to access its lessons.` (lesson-based) or
`Enroll in this course to access its content.` (course-based quizzes); 404 `Quiz not found with Id : '<uuid>'`.

### 7.1 `GET /assessment/quizzes/lesson/{lessonId}`

200 `data` = array (a lesson can have several quizzes) of `QuizResponse`:

```json
[
  {
    "id": "99999999-0000-4000-8000-000000000001",
    "courseId": "079cb849-c33f-4bd1-89e7-d135fc52b4c5",
    "moduleId": "aaaaaaaa-0000-4000-8000-000000000001",
    "title": "Java Basics Quiz",
    "description": null,
    "passingScore": 70,
    "timeLimit": 15,
    "totalPoints": null,
    "maxAttempts": 7,
    "quizType": "GRADED",
    "createdAt": "2026-03-01T10:00:00"
  }
]
```

`passingScore` = pass mark in **percent** (default 70 when created through the API). `timeLimit` = **minutes**, nullable.
**The server does not enforce the time limit** (no check in `startAttempt`/`submitAttempt`): the app must run its own timer if it wants one. `maxAttempts` default **7** (null is reported as 7).
`quizType`: `GRADED`, `PRACTICE`, `SURVEY` (entity comment). Nullable: `courseId`, `moduleId`, `description`, `timeLimit`, `totalPoints`.

### 7.2 `GET /assessment/quizzes/{quizId}/questions`

- 200 `data` = array of `QuizQuestionResponse`, ordered by `sortOrder`:

```json
[
  {
    "id": "88888888-0000-4000-8000-000000000001",
    "quizId": "99999999-0000-4000-8000-000000000001",
    "questionText": "Which interface has the method test(T t)?",
    "questionType": "SINGLE_CHOICE",
    "optionsJson": "[{\"index\":0,\"text\":\"Function\"},{\"index\":1,\"text\":\"Predicate\"},{\"index\":2,\"text\":\"Consumer\"}]",
    "explanation": "Predicate.test returns boolean.",
    "points": 1,
    "sortOrder": 0,
    "createdAt": "2026-03-01T10:00:00"
  }
]
```

- **Are correct answers hidden? In this response, yes:** `correctAnswerJson` is **not** a field of `QuizQuestionResponse`, and `optionsJson` contains only `index` and `text`.
  **But `explanation` is included before answering** (it is a normal field here, so it may reveal the answer).
  Also see 7.5: `GET /assessment/attempts/{id}` returns each option's `isCorrect`, even for an attempt that is still `IN_PROGRESS` once option rows exist.
- **`optionsJson` is a JSON-encoded string** (a string containing JSON), not an array: decode it yourself. Item shape: `{ "index": int, "text": string }`. The validator
  requires `text` non-empty; `index` is optional (defaults to the item's position). Treat `index` as the answer value.
- **Question types** (`validateQuestionPayload`): `SINGLE_CHOICE`, `MULTIPLE_CHOICE`, `TRUE_FALSE`, `SHORT_ANSWER`. `SINGLE_CHOICE`/`TRUE_FALSE` have exactly one correct option; `TRUE_FALSE` uses the same option JSON (two options). `SHORT_ANSWER` has no options (`optionsJson` may be null/empty).
- `points` int ≥ 1.

### 7.3 `POST /assessment/quizzes/{quizId}/attempts?enrollmentId={uuid}`

- **Query param `enrollmentId` (UUID) is required** (400 `Malformed or missing request parameter` without it). No body. The server does **not** check that the enrolment belongs to the user.
- 201 `data` (`QuizAttemptResponse`):

```json
{
  "id": "77777777-0000-4000-8000-000000000001",
  "quizId": "99999999-0000-4000-8000-000000000001",
  "userId": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
  "score": null,
  "maxScore": null,
  "status": "IN_PROGRESS",
  "startedAt": "2026-12-09T11:00:00",
  "submittedAt": null,
  "createdAt": "2026-12-09T11:00:00"
}
```

`score` and `maxScore` are **points** (not percent). `status` values written by this flow: `IN_PROGRESS`, `PASSED`, `FAILED` (the entity also documents `SUBMITTED`, `TIMED_OUT`, never set here).
- Errors: 400 `BAD_REQUEST` **`Maximum attempts reached`** (attempts used ≥ `maxAttempts`; counted over all of the user's non-deleted attempts of that quiz); 403/404 as above.

### 7.4 `POST /assessment/attempts/{attemptId}/submit`

- Auth: the attempt's owner (or admin). Body (`SubmitQuizAttemptRequest`): **`answers` is required** (`@NotNull`), a JSON object whose **keys are question ids** (UUID strings).

**EXACT request body, by question type** (these are all JSON *numbers* or arrays of numbers; strings like `"2"` are NOT treated as indexes):

```json
{
  "answers": {
    "88888888-0000-4000-8000-000000000001": 1,
    "88888888-0000-4000-8000-000000000002": [0, 2],
    "88888888-0000-4000-8000-000000000003": 0,
    "88888888-0000-4000-8000-000000000004": "free text"
  }
}
```

| Question type | Value | Rule (from `AssessmentServiceImpl.submitAttempt`) |
|---|---|---|
| `SINGLE_CHOICE` | one integer = the option `index` | also accepted: the option **UUID as a string** (only known from the attempt-detail response) |
| `TRUE_FALSE` | one integer = the option `index` (0 or 1 by position) | handled exactly like single choice |
| `MULTIPLE_CHOICE` | array of integers (option indexes) or UUID strings; a single value is also accepted | **all-or-nothing**: correct only if the selected set equals the set of correct options exactly (an empty selection is wrong) |
| `SHORT_ANSWER` | string | stored as text but **never marked correct** (code comment: "requires manual review; default to false") — it still adds its `points` to the maximum score, so it can only lower the result |

- A question with no key in `answers` counts as wrong (still included in the maximum). Numbers that arrive as decimals (`1.0`) or numeric strings (`"1"`) are treated as free text and are **wrong**.
- **Scoring and pass mark:** `earned` = sum of `points` of correct questions; `maxScore` = sum of all questions' `points`; **`percentage = (earned * 100) / maxScore` with integer division (rounded down)**;
  **`passed = percentage >= quiz.passingScore`**. `status` becomes `PASSED` or `FAILED`; `submittedAt` = now. XP is awarded on pass.
- 200 `message` = `"Quiz submitted"`, `data` = `QuizAttemptDetailResponse` (see 7.5).
- Errors: 400 `BAD_REQUEST` `Attempt already submitted` (second submit); 400 `VALIDATION_ERROR` (`answers: answers must not be null`); 403 `ACCESS_DENIED` `This quiz attempt belongs to another user.`; 404 `NOT_FOUND` `QuizAttempt not found with id : '<uuid>'`; 401.

### 7.5 `GET /assessment/attempts/{attemptId}` (also the response of 7.4)

Auth: the owner or an admin. 200 `data` (`QuizAttemptDetailResponse` = the attempt fields plus the two below):

```json
{
  "id": "77777777-0000-4000-8000-000000000001",
  "quizId": "99999999-0000-4000-8000-000000000001",
  "userId": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
  "score": 2,
  "maxScore": 3,
  "status": "FAILED",
  "startedAt": "2026-12-09T11:00:00",
  "submittedAt": "2026-12-09T11:05:00",
  "createdAt": "2026-12-09T11:00:00",
  "passed": null,
  "questionResults": [
    {
      "questionId": "88888888-0000-4000-8000-000000000001",
      "questionText": "Which interface has the method test(T t)?",
      "questionType": "SINGLE_CHOICE",
      "explanation": "Predicate.test returns boolean.",
      "options": [
        { "id": "66666666-0000-4000-8000-000000000001", "text": "Function",  "isCorrect": false, "orderIndex": 0 },
        { "id": "66666666-0000-4000-8000-000000000002", "text": "Predicate", "isCorrect": true,  "orderIndex": 1 }
      ],
      "selectedOptionId": "66666666-0000-4000-8000-000000000002",
      "isCorrect": true
    }
  ]
}
```

- **Fields requested: there is NO `percentage` field.** `score`/`maxScore` are points; compute `percentage = floor(score * 100 / maxScore)` yourself and compare with `passingScore` from the quiz, or simply use `status`.
- **`passed` is always `null`** in both responses: `QuizAttemptServiceImpl.getAttemptDetail` never calls `setPassed` (only an unused factory does). **Use `status == "PASSED"`.**
- Per-question feedback: `questionResults[]` as above. `selectedOptionId` is null if unanswered or for a short-answer question; `isCorrect` (per question) is `null` if unanswered; for multiple choice the same
  `isCorrect` value is stored on every selected option, and `selectedOptionId` is only the first selected option found. `options[].isCorrect` reveals the correct options.
- **Leak to be aware of (static reading):** this endpoint does not require the attempt to be submitted, so the correct options are returned for an `IN_PROGRESS` attempt too, as soon as the question's option rows exist (they are created at the first submit of any attempt of that quiz, or already exist for seeded quizzes).
- `GET /assessment/attempts/me`: optional `quizId` → plain array of `QuizAttemptResponse` for that quiz; without it a `PageResponse<QuizAttemptResponse>` (`page`, `size`, default unsorted).
- `GET /quiz-scores/courses/{courseId}`: the user's course quiz score (`CourseQuizScoreResponse`; fields not expanded here).

---

## 8. Notifications

### 8.1 `GET /notifications`

- Auth: signed in. Query `page` (0), `size` (20), no cap. Newest first (`createdAt` desc). 200 `data` = `PageResponse<NotificationResponse>`:

```json
{
  "content": [
    {
      "id": "55555555-0000-4000-8000-000000000001",
      "title": "Mentorship session completed",
      "message": "Your session with Asha has been completed.",
      "read": false,
      "type": "MENTORSHIP_SESSION",
      "actionUrl": "/dashboard/mentorship",
      "createdAt": "2026-12-09T12:00:00"
    }
  ],
  "page": 0, "size": 20, "totalElements": 1, "totalPages": 1, "first": true, "last": true
}
```

- **The read flag key is `read`** (bool), not `isRead` (`boolean isRead()` serialises as `read`; the web mapper comments this). `message` is the entity's `body`.
  `type` = the notification's **entity type** when set, otherwise its notification type. `actionUrl` is nullable and is a **website path**, not an app route.
- **Types and `actionUrl` values the server actually generates** (every `notificationService.send(...)` call in the code):

| Recipient | notification type | `type` in the API (entity type) | `actionUrl` |
|---|---|---|---|
| mentor (instructor) | `MENTORSHIP_BOOKING` | `MENTORSHIP_BOOKING` | `/instructor/mentorship/manage` |
| mentor | `NEW_REVIEW` | `MENTORSHIP_REVIEW` | `/instructor/mentorship/manage` |
| mentor | `SESSION_SCHEDULED` | `MENTORSHIP_SESSION` | `/instructor/mentorship/manage` |
| mentor | `SESSION_CANCELLED` | `MENTORSHIP_SESSION` | `/instructor/mentorship/manage` |
| **learner** | `SESSION_COMPLETED` | `MENTORSHIP_SESSION` | `/dashboard/mentorship` |
| **learner** | `SESSION_CANCELLED` | `MENTORSHIP_SESSION` | `/dashboard/mentorship` |
| **learner** | `MENTOR_AVAILABLE` | `MENTOR` | `/mentors/{mentorId}` |
| admins | `SUMMARY_REVIEW` | `LESSON` | `/admin/summaries` |

  **NOT IMPLEMENTED:** notifications for enrolment, payments, certificates, badges, quizzes or course updates. A plain learner currently receives only the three mentorship rows above.
- The server also pushes the raw `Notification` entity over STOMP to `/topic/notifications/{userId}` (different shape: `recipientId`, `notificationType`, `body`, `entityType`, `entityId`, `status`, …).
  It is not usable from a native app today (see 11.6/12).

### 8.2 `GET /notifications/unread-count`

200 `data` is an **object**, not a number: `{ "count": 3 }` (`Map<String, Long>`).

### 8.3 `PATCH /notifications/{id}/read`

200 `message` = `"Marked as read"`, no `data`. 404 `NOT_FOUND` `Notification not found with Id : '<uuid>'`.
**The code does not check that the notification belongs to the caller** (`markAsRead` ignores `recipientId`), so any signed-in user can mark any notification read (see 14).

### 8.4 `PATCH /notifications/read-all`

200 `message` = `"All marked as read"`, no `data`. Marks all of the caller's unread notifications.

---

## 9. Certificates

### 9.1 `GET /learning/certificates`

Auth: signed in. Not paged. 200 `data` = array of `CertificateResponse`:

```json
[
  {
    "id": "44444444-0000-4000-8000-000000000001",
    "userId": "b35eecce-37ca-43ae-ab47-3ec71cc6bbb7",
    "courseId": "079cb849-c33f-4bd1-89e7-d135fc52b4c5",
    "enrollmentId": "e1e1e1e1-0000-4000-8000-000000000001",
    "certificateNumber": "CERT-3F9A1B2C4D5E",
    "pdfUrl": "uploads/certificates/44444444-....pdf",
    "verifyUrl": "https://devflowacademy.com/verify/CERT-3F9A1B2C4D5E",
    "isVerified": true,
    "createdAt": "2026-12-09T13:00:00",
    "courseTitle": "Core Java Questionz"
  }
]
```

`certificateNumber` = `CERT-` + 12 upper-case hex characters. **`pdfUrl` is an internal server file path (or null) and must not be used as a link**; use 9.2 to download, `verifyUrl` to share. Nullable: `pdfUrl`, `enrollmentId`, `courseTitle`.
A certificate is created automatically when a course reaches 100 % (5.3). (`GET /certificates/user/{userId}` returns the same items for the owner/admin only: 403 `Access denied` otherwise.)

### 9.2 `GET /certificates/{certificateNumber}`

- Auth: **signed in** (any signed-in user can download any certificate by number; the number is not guessable). 
- Success: **`Content-Type: application/pdf`**, `Content-Disposition: attachment; filename="certificate-<number>.pdf"`, body = PDF bytes (no JSON envelope). If the stored file is missing, it is regenerated on the fly.
- Errors are JSON envelopes: 404 `NOT_FOUND` `Certificate not found with certificateNumber : '<number>'`; 401. Check the response `Content-Type` before saving as a file.

### 9.3 `GET /certificates/verify/{certificateNumber}`

- Auth: **public**. **Always HTTP 200.** `data` (`CertificateVerifyResponse`):

```json
{ "valid": true, "certificateNumber": "CERT-3F9A1B2C4D5E", "studentName": "Asha Rao", "courseName": "Core Java Questionz",
  "courseId": "079cb849-c33f-4bd1-89e7-d135fc52b4c5", "issuedDate": "2026-12-09" }
```

Unknown number → `{ "valid": false, "certificateNumber": "<as sent>", "studentName": null, "courseName": null, "courseId": null, "issuedDate": null }`.
`issuedDate` is a date only (`yyyy-MM-dd`). (There is also `GET /learning/certificates/verify/{certNumber}`, signed-in, returns a `CertificateResponse` and 404 `Certificate not found with number : '…'` for an unknown number.)

---

## 10. Payments

Currency is always `INR`. Money fields are JSON numbers (BigDecimal, two decimals); Razorpay `amount` is **paise** (long).

### 10.1 `POST /coupons/quote`

- Auth: signed in. Body (`CouponDtos.CodeRequest`):

| Field | Type | Required | Validation |
|---|---|---|---|
| `courseId` | UUID | yes | `@NotNull` (`courseId is required`) |
| `code` | string | yes | `@NotBlank` (`Enter a coupon code`), `@Size(max=60)` (`That code is too long`) |

  Codes are normalised: whitespace removed, upper-cased; must match `^[A-Z0-9_-]{3,40}$` or they are "invalid".
- 200 `data` (`Quote`); nothing is reserved or used:

```json
{ "code": "SAVE25", "courseId": "079cb849-c33f-4bd1-89e7-d135fc52b4c5", "originalAmount": 499.00, "discountAmount": 124.75,
  "finalAmount": 374.25, "free": false, "discountType": "PERCENT", "discountValue": 25.00 }
```

`discountType` = `PERCENT` | `FIXED`. `free` is true when `finalAmount` is 0 (any remainder below ₹1.00 becomes free).
- Errors (all HTTP 400, `errorCode` `BAD_REQUEST`, because the handler replaces the code `COUPON_INVALID` etc.): `That code isn't valid for this course.` (unknown, inactive, not started, other course, bad format) |
  `That code has expired.` | `That code has been fully used.` | `You have already used that code.` | `Course not found` | `Course is not available for purchase` |
  `This course is free, so no coupon is needed.` | **429** `TOO_MANY_REQUESTS` `Too many codes tried. Please wait a while and try again.` (10 failed tries per user per hour) | `VALIDATION_ERROR` | 401.

### 10.2 `POST /payments/course/create-order`

- Auth: signed in. Body (`CourseOrderRequest`): `courseId` UUID **required** (`courseId is required`); `couponCode` string optional (`@Size(max=60)`, `That code is too long`).
- 200 `message` = `"Razorpay order created"`, `data` (`CourseOrderResponse`):

```json
{
  "orderId": "order_QxY1234567890",
  "amount": 37425,
  "currency": "INR",
  "keyId": "rzp_live_XXXXXXXXXXXX",
  "courseName": "Core Java Questionz",
  "courseId": "079cb849-c33f-4bd1-89e7-d135fc52b4c5",
  "price": 374.25,
  "couponCode": "SAVE25",
  "discountAmount": 124.75
}
```

`amount` is in **paise** and already includes the coupon; **`price` is the amount payable in rupees (after the coupon)**, not the list price. `couponCode` and `discountAmount` are `null` when no coupon was used.
`keyId` is the publishable Razorpay key id; pass `orderId`, `amount`, `currency`, `keyId` to the Razorpay SDK. The server reserves the coupon use at this point.
- Errors (HTTP 400 `BAD_REQUEST` unless noted): `Course not found` | `Course is not available for purchase` (not `PUBLISHED`) | **`This course is free — use the enroll endpoint instead`** | the coupon messages from 10.1 |
  `This code covers the full price. Use "Enroll for free" instead.` (use 10.4 instead) | `Payment provider authentication failed. Check RAZORPAY_KEY_ID/RAZORPAY_KEY_SECRET pair and test/live mode.` | `Payment provider error: <provider text>` | 429 coupon guard | `VALIDATION_ERROR`.
- **"Already enrolled" is NOT checked here:** a user who already owns the course can create an order and pay (verify then returns the existing enrolment).

### 10.3 `POST /payments/course/verify`

- Auth: signed in. Body (`PaymentVerifyRequest`), all four required:

| Field | Type | Message when missing |
|---|---|---|
| `razorpayOrderId` | string | `razorpayOrderId is required` |
| `razorpayPaymentId` | string | `razorpayPaymentId is required` |
| `razorpaySignature` | string | `razorpaySignature is required` |
| `courseId` | UUID | `courseId is required` |

- 200 `message` = `"Payment verified"`, `data` (`PaymentVerifyResponse`):

```json
{ "success": true, "message": "Payment successful! You are now enrolled in Core Java Questionz",
  "enrollmentId": "e1e1e1e1-0000-4000-8000-000000000001", "courseId": "079cb849-c33f-4bd1-89e7-d135fc52b4c5" }
```

- **Idempotent:** if this `razorpayPaymentId` already succeeded, it returns 200 with `data.message` = `"Payment already verified"` and the existing enrolment.
- Errors (all 400 `BAD_REQUEST`): `Order not found for this user` | `Order and course mismatch` | `Payment verification failed: invalid signature` | `Course not found` |
  `Payment does not belong to the given order` | **`Paid amount does not match the order amount`** (amount mismatch; compared against the amount saved with the order) | `Payment is not successful` (provider status other than captured/authorized) |
  `Invalid amount returned by payment provider` | `Could not validate payment with provider` | the provider-authentication message from 10.2 | `VALIDATION_ERROR` | 401.
- On success the enrolment is created (or the existing one reused); the transaction becomes `SUCCEEDED`; a Razorpay webhook (`POST /payments/webhook`) is a second, server-side confirmation path.

### 10.4 `POST /payments/course/redeem-coupon`

- For a code that covers the **whole** price. Auth: signed in. Body = same `CodeRequest` as 10.1 (`courseId`, `code`).
- 200 `message` = `"Coupon applied"`, `data` = `PaymentVerifyResponse` with `message` `"You are now enrolled in <course title>"` (same shape as 10.3).
- Errors (400 `BAD_REQUEST`): **`You are already enrolled in this course.`** | **`This code does not cover the full price. Continue to payment instead.`** | `That code isn't valid for this course.` | `That code has expired.` | `That code has been fully used.` |
  `You have already used that code.` | `This course is free, so no coupon is needed.` | `Course not found` | `Course is not available for purchase` | 429 guard message | `VALIDATION_ERROR` | 401.

(For completeness: `POST /payments/checkout` + `GET /plans`, `GET /subscriptions/me|status`, `POST /subscriptions/cancel` handle subscriptions; they were not requested and are not documented here.)

---

## 11. Global

### 11.1 Response envelope (`ApiResponse`, `@JsonInclude(NON_NULL)`)

```json
{ "success": true, "message": "Success", "data": { }, "timestamp": "2026-12-09T10:15:30.123456" }
```

```json
{ "success": false, "message": "Enroll in this course to access its lessons.", "errorCode": "ACCESS_DENIED", "timestamp": "2026-12-09T10:15:30.123456" }
```

- Fields: `success` bool, `message` string, `data` any, `errorCode` string, `timestamp` date-time string. **Null fields are omitted** from the envelope (an endpoint with no payload has no `data`; success responses have no `errorCode`).
  This omission applies only to the envelope itself: inside `data`, DTO fields that are null **are present as `null`** (no `@JsonInclude` on the DTOs).
- Default success `message` is `"Success"`. The 401 produced by the security entry point has **no `timestamp`**: `{"success":false,"message":"Authentication required","errorCode":"UNAUTHORIZED"}`. The rate-limit 429 body is written by the filter.
- Binary endpoints (certificate PDF) return raw bytes on success.

### 11.2 Pagination object (`PageResponse`)

```json
{ "content": [ ], "page": 0, "size": 20, "totalElements": 57, "totalPages": 3, "first": true, "last": false }
```

`page` is 0-based. `totalPages = ceil(totalElements / size)`; `first = (page == 0)`; `last = (page >= totalPages - 1)` (so an empty result has `totalPages: 0`, `first: true`, `last: true`).
Request params are always `page` and `size`. Caps: `/courses` 1–100 (silently clamped), `/learning/enrollments` 1–100 (400 otherwise), others none.

### 11.3 Error codes and HTTP statuses (`GlobalExceptionHandler`)

| HTTP | `errorCode` | Raised by | Message |
|---|---|---|---|
| 400 | `BAD_REQUEST` | every `BadRequestException` (**its own code is always replaced by `BAD_REQUEST`**) and malformed requests | the thrown message; malformed: `Malformed or missing request parameter` |
| 400 | `VALIDATION_ERROR` | `@Valid` body failures | `Validation failed: field: msg; field: msg` |
| 400 | `CONSTRAINT_VIOLATION` | `ConstraintViolationException` | exception message |
| 401 | `UNAUTHORIZED` | missing/invalid/expired token on a protected endpoint (entry point), or `UnauthorizedException` | `Authentication required` (or the thrown message) |
| 401 | `INVALID_CREDENTIALS` | wrong login | `Bad credentials` |
| 401 | `AUTHENTICATION_FAILED` | other Spring authentication failures (locked/disabled account) | `Authentication failed` |
| 401 | `INVALID_TOKEN` | `/auth/refresh` | `Invalid or expired refresh token` |
| 403 | `ACCESS_DENIED` | no access to the resource / `@PreAuthorize` | the thrown message, or `Access denied` |
| 404 | `NOT_FOUND` | `ResourceNotFoundException`, unknown route | `<Resource> not found with <field> : '<value>'`, or `Resource not found` for unknown routes |
| 405 | `METHOD_NOT_ALLOWED` | wrong verb | `Request method 'X' is not supported` |
| 409 | `CONFLICT` | `ConflictException` (e.g. duplicate email) | the thrown message |
| 413 | `FILE_TOO_LARGE` | upload above the servlet limit | `File too large. Maximum allowed upload size is 10 MB.` |
| 415 | `UNSUPPORTED_MEDIA_TYPE` | wrong `Content-Type` | `Unsupported media type` |
| 429 | `TOO_MANY_REQUESTS` | AI daily limit, coupon guard | the thrown message |
| 429 | `RATE_LIMIT_EXCEEDED` | `RateLimitFilter` | `Too many requests — please slow down and try again later.` |
| 500 | `INTERNAL_ERROR` | any unhandled exception | `An unexpected error occurred` |

Consequence: **do not branch on custom error codes** (`PAYMENT_REQUIRED`, `MAX_ATTEMPTS`, `COUPON_INVALID`, `ALREADY_SUBMITTED`, …); they never reach the client. Branch on **HTTP status** and, where unavoidable, on the exact `message`.

### 11.4 JWT access token

- Library jjwt, signed HS256-style HMAC with `jwt.secret` (`JWT_SECRET`); `JwtUtils.generateAccessToken(subject = email, role, id)`.
- **Claims:** `sub` = the user's **email**, `role` = role string, `pid` = user id (string UUID), `iat`, `exp`. **Lifetime 15 minutes** (`jwt.access-expiration-ms` = 900000).
- Validation per request (`JwtAuthenticationFilter`): signature and expiry are checked; **the `role` claim is not used**: the user is loaded from the database by `sub` (email) and authorities come from the current `role` in the DB, so a role change takes effect immediately.
  Expired or invalid tokens are silently ignored (the request continues as anonymous): protected endpoints then answer 401 `Authentication required`; **public endpoints still work** (so an expired token on `/courses` does not give a 401).
  A token for a user that no longer exists throws `UsernameNotFoundException` from the filter, which is not caught there (static reading: likely 401/500, not specified in code).
- The filter does **not** check `LOCKED`/`INACTIVE` status for an already issued token (it builds the authentication directly from the loaded user).
- Refresh token: opaque UUID string in the DB, 7 days, not rotated (1.3).

### 11.5 Rate limits (`RateLimitFilter`, Redis; fails open if Redis is down)

| Limit | Default | Scope | Config |
|---|---|---|---|
| All requests | **100 per 60 s** | per client IP | `security.rate-limit.max-requests` (`RATE_LIMIT_MAX`), `window-seconds` (`RATE_LIMIT_WINDOW`) |
| Extra limit on `POST /auth/login`, `/auth/register`, `/auth/forgot-password`, `/auth/reset-password` | **20 per window** (60 s) | per client IP (in-memory fallback if Redis is down) | `security.rate-limit.auth-max-requests` |
| Excluded | `/api/v1/actuator/`, `/api/v1/payments/webhook` | | |
| AI tutor (`POST /ai/chat`, `explain-lesson`, `coding-hint`, `generate-quiz`, `recommend-learning`) | **3 per day** (`ai.daily-limit` / `AI_DAILY_LIMIT`) | per user, shared counter | `GET /ai/usage` → `{ used, limit, remaining, resetAt }` (`resetAt` = next midnight **UTC**, ISO offset date-time). `ai.limit.fail-open` default false |
| Lesson-summary requests | 5 per day per user; 400 per day for the whole platform | see 6.2 | |
| Coupon wrong tries | 10 per hour per user | | |

Headers on rate-limited-path responses when Redis counted the request: `X-RateLimit-Limit`, `X-RateLimit-Remaining`. The 429 body is the `RATE_LIMIT_EXCEEDED` envelope.
**Mobile note:** the limit is per **IP**; many phones behind one carrier-grade NAT or Wi-Fi share one budget.

### 11.6 CORS / Origin rules relevant to a native client

- `SecurityConfig.corsConfigurationSource`: allowed origins = `cors.allowed-origins` (default `http://localhost:3000`, `http://localhost:3001`, `https://skillora.stacknora.com`, plus env overrides); methods GET, POST, PUT, PATCH, DELETE, OPTIONS; headers `*`; credentials allowed.
- A native Android/iOS HTTP client sends **no `Origin` header**, so CORS does not apply to it (Spring only enforces CORS on requests that carry `Origin`). Flutter **Web** would send an `Origin` and be rejected unless its origin is added to `cors.allowed-origins`.
- **WebSocket (`/ws`, STOMP over SockJS):** allowed origins are the same list plus `app.frontend-url`; the handshake authenticates **only from the `access_token` cookie** (`AuthHandshakeInterceptor`) → a native app cannot authenticate a socket. 
- The security filter chain applies the `X-Requested-With` rule only to cookie authentication; Bearer calls are unaffected. CSRF is not used for Bearer.

### 11.7 Other global facts

- Ids are UUID strings. Dates/times are `LocalDateTime` serialised as `yyyy-MM-ddTHH:mm:ss[.fraction]` **without offset or zone** (`spring.jackson.time-zone: UTC` and `write-dates-as-timestamps: false` are set, but they do not add an offset to `LocalDateTime`);
  the code does not define which zone the values are in (it is the server JVM's zone). Do not assume UTC or IST; treat them as server-local and display carefully. The AI `resetAt` is the only value with an explicit offset.
- Jackson naming: a `boolean isX()` getter serialises as `x` (so `read`, `success`, `valid`, `freePreview`, `first`, `last`, `free`); a `Boolean getIsX()` getter serialises as `isX` (`isFree`, `isVerified`, `isEmailVerified`, `isCorrect`).
- Role names have no `ROLE_` prefix in the API (`role: "USER"`).

---

## 12. What is MISSING for mobile

| Capability | Exists? | Evidence | Where it would best be added |
|---|---|---|---|
| `DELETE /users/me` (account deletion) | **NOT IMPLEMENTED** | `UserController` has no `@DeleteMapping`. `UserService.softDeleteUser(id)` exists but no controller calls it (it only sets `isDeleted`, does not revoke tokens or anonymise). | `UserController` (new `DELETE /users/me`) calling a new `AccountDeletionService` (revoke refresh tokens via `RefreshTokenService.deleteByUser`, anonymise personal data, keep payment records), with password re-check |
| Native Google sign-in `POST /auth/oauth/google` with an ID token | **NOT IMPLEMENTED** | No such route; Google/Microsoft work only through the Spring redirect flow (`/oauth2/authorize/{provider}` → `OAuth2SuccessHandler` sets cookies and redirects to `/oauth-success`). | `AuthController` (new endpoint) that verifies the Google ID token (audience = the app's client ids) and then reuses `UserServiceImpl.findOrCreateOAuthUser(email, firstName, lastName, provider, providerId)` and the login token code. Note that method links an existing account by email without any extra check. |
| Sign in with Apple | **NOT IMPLEMENTED** | No Apple provider in `application.yml`, no code. | Same place as above (`POST /auth/oauth/apple`) |
| Device-token registration for push | **NOT IMPLEMENTED** | No device/FCM/APNs entity, controller or sender. | New `DeviceController` + entity; send from `NotificationServiceImpl.send(...)` (the single place all notifications pass through) |
| `GET /app/config` (min app version) | **NOT IMPLEMENTED** | No route or setting. `GET /features` exists (feature-flag list `{id, featureKey, description, enabled, createdAt}`, public) and can carry flags. | New `AppConfigController` (public), reading settings + `FeatureFlagService` |
| Course outline in one call | **NOT IMPLEMENTED** | The player needs `GET /courses/{id}/modules` + one `GET /modules/{moduleId}/lessons` per module + `GET /learning/progress/me`. | `CourseController` (new `GET /courses/{id}/outline`) combining `CourseModuleService`, `LessonService`, `LessonProgressRepository` and the access check |
| Email verification | **NOT IMPLEMENTED** | `isEmailVerified` exists, nothing sets it except OAuth sign-up. | `AuthController` |
| Refresh-token rotation / session list | **NOT IMPLEMENTED** | 1.3 | `AuthController.refresh` + `RefreshTokenServiceImpl` |
| Native-friendly realtime | **NOT IMPLEMENTED** | 11.6 | accept a Bearer token in the STOMP CONNECT frame, or use push |
| In-app purchase verification (Apple/Google) | **NOT IMPLEMENTED** | Only Razorpay exists | `PaymentController` |

---

## 13. Endpoints used by the web app that do NOT exist on the server

Method: every `api.get/post/put/patch/delete('<literal path>')` call in `frontend/src/**` (non-test files, 252 distinct calls) was matched against the controller mappings (same HTTP method, `{var}` matches any segment). Result: 7 calls have no matching mapping.

| Web call | Defined in | What the server has instead | What the server answers |
|---|---|---|---|
| `GET /adaptive/me/recommendations` | `services/adaptive.service.js` | `GET /adaptive/recommendations/{userId}` | 404 `Resource not found` |
| `POST /adaptive/me/recommendations` | same | `POST /adaptive/recommendations/{userId}` | 404 |
| `GET /adaptive/me/weak-skills` | same | `GET /adaptive/weak-skills/{userId}` | 404 |
| `GET /adaptive/me/skill-progress` | same | nothing | 404 |
| `GET /adaptive/me/next-lesson/{lessonId}` | same | nothing | 404 |
| `GET /coding/challenges/{challengeId}` | `services/coding.service.js` | `GET /coding/challenges/lesson/{lessonId}` (list for a lesson); `DELETE /coding/challenges/{id}` exists | **405** `METHOD_NOT_ALLOWED` (static reading: the path matches only the DELETE mapping) |
| `DELETE /community/threads/{threadId}` | `services/community.service.js` | `DELETE /community/thread/{threadId}` (singular) | 404 |

(`/learning/dashboard`, `/a`, `/b`, `/c`, `/x` appear only in `api.test.js` as test fixtures, not as real calls.)

Also note (not a missing endpoint, but a trap): `GET /courses/{id}/modules` requires a UUID, while `GET /courses/{id}` also accepts a slug.

---

## 14. Other behaviours in the code that the mobile client or backend owner should know

1. **`POST …/complete` needs `courseId`** and fails with 404 after saving if it is missing (5.3).
2. **`passed` is always null** on quiz results; use `status` (7.5). `SHORT_ANSWER` questions can never be correct (7.4). Quiz time limit is not enforced by the server (7.1).
3. **Locked accounts keep working:** the filter and `/auth/refresh` do not check `status`, so a locked user keeps access until the refresh token expires (up to 7 days) (1.3, 11.4).
4. **Password change/reset does not revoke refresh tokens** (1.6, 2.4); `deleteByUser` exists but is unused.
5. **Any signed-in user can mark any notification read** (8.3).
6. **Draft courses are readable by UUID** (`GET /courses/{uuid}`, `GET /courses/{uuid}/modules`) and their module lists need no access (3.2, 3.4).
7. **Certificate `pdfUrl` exposes a server file path** (9.1).
8. `GET /assessment/attempts/{id}` reveals correct options of an in-progress attempt (7.5); question `explanation` is sent with the questions (7.2).
9. Custom error codes never reach clients (11.3); some upload errors probably surface as 500 (2.3).
10. `isEmailVerified` stays false for password sign-ups and nothing requires it (1.2).
11. The AI daily counter key uses the server's local date while `resetAt` is midnight UTC (11.5).
12. `application.yml` ships default values for live payment and AI keys. Not an API contract matter, but they must come from the environment in any deployment the app talks to (the Razorpay `keyId` returned by `create-order` is the publishable key and is meant for the app).
13. The role value is `USER`, there is no `STUDENT` (0).
