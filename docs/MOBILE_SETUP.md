# Mobile setup: what is configured and what you still must provide

App id (Android `applicationId` and iOS bundle id): `com.devflowacademy.app`.
Display name: Dev Flow Academy. Backend: production, override with
`--dart-define=API_BASE_URL=...`.

## Already configured in the repo
- **Android:** `INTERNET` permission (release builds need it), UPI and https
  `<queries>` (Razorpay, url_launcher), R8 shrinking with Razorpay keep rules
  (`android/app/proguard-rules.pro`), App Links filter for
  `https://devflowacademy.com/courses/*`, release signing read from
  `android/key.properties` (git-ignored; falls back to the debug key).
- **iOS:** UPI app schemes for Razorpay, `ITSAppUsesNonExemptEncryption=false`,
  `Runner.entitlements` with Sign in with Apple and
  `applinks:devflowacademy.com`, bundle id, deployment target 15.0.
- **Dart:** `https://devflowacademy.com/courses/...` links are redirected to the
  matching app screen.

## You must provide (cannot be generated here)
1. **Release keystore (Android).** Create it once and keep it safe:
   `keytool -genkey -v -keystore ~/devflow-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias devflow`
   then create `android/key.properties`:
   ```
   storeFile=/absolute/path/devflow-release.jks
   storePassword=...
   keyAlias=devflow
   keyPassword=...
   ```
   Losing this key means you cannot update the app on Google Play unless you
   enrol in Play App Signing (recommended).
2. **Apple Developer team.** Open `ios/Runner.xcworkspace` in Xcode, select the
   Runner target, set the Team, and confirm the capabilities *Sign in with
   Apple* and *Associated Domains* appear (they come from `Runner.entitlements`).
   Register the App ID `com.devflowacademy.app` with those capabilities.
3. **Google sign-in client ids** (Google Cloud Console, one project):
   - a **Web** client id: pass it as `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`
     (the backend must accept it as the token audience);
   - an **Android** client id: package `com.devflowacademy.app` plus the SHA-1
     of the debug key, the release key and the Play App Signing key;
   - an **iOS** client id: add to `ios/Runner/Info.plist` the keys `GIDClientID`
     (the iOS client id) and a `CFBundleURLTypes` entry whose scheme is the
     *reversed* iOS client id. Do not add placeholder values: an empty URL
     scheme fails App Store validation.
4. **Deep-link verification files** served by nginx on devflowacademy.com
   (backend item B4), otherwise links open in the browser:
   - `/.well-known/assetlinks.json` with package `com.devflowacademy.app` and
     the SHA-256 of the signing certificate(s);
   - `/.well-known/apple-app-site-association` with `<TEAM_ID>.com.devflowacademy.app`
     and paths `/courses/*` `/reset-password` and `/verify/*` (the Android manifest already
     declares both; the reset link opens the in-app reset screen).
5. **Launcher icon and splash.** Use `frontend/public/logo-1024x1024.png` from the
   web repo (e.g. the `flutter_launcher_icons` package). Still the Flutter
   default today.
6. **Razorpay.** Nothing to configure in the app: the key id comes from the
   server with each order. Test with the server's test keys, not production.

## Build and run
Pick the environment with a define file. `dev` points at a backend on your own machine
(Android emulator reaches it at `10.0.2.2:8080`) so payments use test keys; `prod` is the live site.

```bash
flutter run --dart-define-from-file=env/dev.json  --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>
flutter run --dart-define-from-file=env/prod.json --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>
flutter build appbundle --release --dart-define-from-file=env/prod.json --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>
flutter build ipa --release --dart-define-from-file=env/prod.json --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>
```

Production has real accounts and real money. Use a dedicated test account there and never run
payment tests against it.
