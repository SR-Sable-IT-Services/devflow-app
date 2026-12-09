# Languages (English and Hindi)

English is the default; Hindi is available from **Settings > Language** (or follows the phone's
language when set to "System default"). The choice is saved on the device.

## How it works

- Strings live in `lib/l10n/app_en.arb` (the template) and `lib/l10n/app_hi.arb`.
- After editing an `.arb` file run `flutter gen-l10n`; the generated Dart in `lib/l10n/gen/`
  is committed.
- In a widget: `context.l10n.signIn` (import `lib/l10n/l10n.dart`). It falls back to English if
  a screen is shown without the localisation setup (plain widget tests).
- Without a `BuildContext` (validators): pass the screen's `AppL10n`, e.g.
  `Validators.email(v, context.l10n)`; with no argument the message is English.
- Numbers go in as placeholders (`"Use at least {count} characters"`), never glued into a
  sentence in code, because Hindi word order differs.
- `test/l10n_test.dart` fails if Hindi is missing a key, has an extra key, has an empty string,
  copies the English text, or uses different placeholders.

## Adding a language

Add `app_xx.arb` (copy `app_en.arb`, translate, keep every key), add `Locale('xx')` to
`LocaleNotifier.supported`, add its name (in its own language) to the language picker, run
`flutter gen-l10n`. Check the font: the bundled fonts are subset to Latin, so other scripts use
the phone's system font (fine for Hindi/Devanagari on Android and iOS).

## What is translated

Every screen and widget: navigation, welcome, sign in and account screens, home, explore, course
detail, my learning, the course player, quizzes, notifications, profile and account screens,
certificates and verification, course complete, the update/maintenance screens, snackbars and
empty/error states.

Error messages the **app** writes (offline, too many requests, wrong password, photo problems, quiz
problems, social sign-in failures) carry an `ApiErrorKind` and are translated by `errorText()`.
`test/l10n_test.dart` also fails if a screen file gets a hard-coded English label or message.

Still English, by design or because it needs the backend:

- **Messages written by the server** (for example "Reset token has expired", validation
  messages) are shown exactly as received. Translating them needs the backend (not requested).
- **Course content** (titles, descriptions, lessons, quizzes) is whatever language the instructor
  wrote it in.
- Date and number formatting uses the platform defaults; dates are shown as the server sends them.
- Push notification text (when push exists) will come from the server.

## Review needed

The Hindi text was written by the developer assistant, not a native speaker. Have a Hindi
speaker review `app_hi.arb` before release (tone, and whether to keep "सर्टिफ़िकेट" and
"क्विज़" or use "प्रमाणपत्र" and "प्रश्नोत्तरी"). Product and brand names stay in Latin script.
