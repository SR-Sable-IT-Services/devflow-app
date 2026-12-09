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

## What is translated so far

Done: bottom navigation, welcome, sign in, create account, reset-password request,
field validation messages, settings (including this language picker).

**Not yet** (still English, listed so nothing is forgotten): home, explore, course detail,
my learning, course player, quiz, notifications, profile, edit profile, change password,
reset password (new password), certificates, verify certificate, course complete, error and
empty-state messages, the update/maintenance screens, snackbar messages.
Move each screen the same way: replace literals with `context.l10n.*`, add the key to both
`.arb` files, run `flutter gen-l10n`, run the tests.

Server messages (for example "Invalid email or password") arrive in English from the backend and
are shown as received; translating them needs the backend (see
`BACKEND_API_REQUIREMENTS.md`, not requested yet).

## Review needed

The Hindi text was written by the developer assistant, not a native speaker. Have a Hindi
speaker review `app_hi.arb` before release (tone, and whether to keep "सर्टिफ़िकेट" and
"क्विज़" or use "प्रमाणपत्र" and "प्रश्नोत्तरी"). Product and brand names stay in Latin script.
