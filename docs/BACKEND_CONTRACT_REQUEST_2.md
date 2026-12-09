# Contract request 2 (paste this into the Claude session on the backend repo)

```text
Same rules as before: read the code only, change nothing, no guessing. Append to
docs/MOBILE_API_CONTRACT.md as new numbered sections (15 onwards), in the same format
as sections 1 to 14 (method, path, auth, request fields with validation, exact response
JSON with every field, nullable fields, error statuses and exact messages, plus
"NOT IMPLEMENTED" and "(static reading)" markers).

Cover these, in this priority order:

15. Public and discovery: GET /public/lessons, GET /public/lessons/{lessonId},
    GET /public/courses/{courseKey}/sample-lessons (what is hidden, block types
    allowed), GET /topics, GET /topics/{slug}, GET /features (exact JSON),
    GET /courses/{courseId}/reviews (paged? item JSON), POST /courses/{courseId}/reviews
    (body, rules: must be enrolled? one per user? rating range), DELETE .../reviews/{id}.
16. Forms: POST /feedback, POST /contact, GET /contact/topics, GET /contact/status/{id}
    (bodies, validation, responses, rate limits).
17. Gamification: GET /gamification/me/xp, /gamification/me/badges, /gamification/badges,
    /gamification/leaderboard (params, item JSON, how XP and streaks are computed),
    GET /badges/me, GET /quiz-scores/courses/{courseId} (full JSON).
18. AI: GET /ai/usage, POST /ai/chat, /ai/explain-lesson, /ai/coding-hint,
    /ai/generate-quiz, /ai/recommend-learning (request bodies, response JSON, limits,
    errors, whether chat history is kept).
19. Coding: GET /coding/challenges/lesson/{lessonId}, POST /coding/run,
    POST /coding/challenges/{id}/submit, GET /coding/challenges/{id}/submissions/latest,
    GET /coding/submissions/me (languages supported, stdin, limits, response JSON,
    how Judge0 failures surface).
20. Community: all /community/** endpoints (thread, reply, vote JSON, pagination,
    who may delete, rate limits).
21. Mentorship: GET /mentors, /mentors/{id}, /mentors/{id}/slots, /mentors/{id}/reviews,
    POST /mentorship/bookings/create-order and /verify, GET /mentorship/bookings/my,
    GET /mentorship/sessions/my, /sessions/{id}, tasks, notes, meet-link, cancel,
    POST /mentorship/reviews, waitlist endpoints (exact JSON, time zones of slots,
    cancellation and refund rules, who can see the meet link).
22. Subscriptions: GET /plans, POST /payments/checkout, GET /subscriptions/me and /status,
    POST /subscriptions/cancel (and how a subscription affects course access).
23. Payments extras: any endpoint that lists a user's payments or receipts; what the
    Razorpay webhook does if the app never calls verify (so the app can recover).
24. Time zone: state what time zone LocalDateTime values are in, in production
    (JVM default, TZ env var, docker-compose), so the app can display times correctly.
25. For every endpoint above, say which ones the Flutter app can call with only a
    Bearer token (no cookies, no X-Requested-With) and which need something else.
```
