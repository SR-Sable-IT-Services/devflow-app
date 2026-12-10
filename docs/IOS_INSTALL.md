# Installing the app on an iPhone

iOS apps can only be built on macOS, so this repo builds them on GitHub's Mac
machines (`.github/workflows/ios-build.yml`). The result is an **unsigned** `.ipa`.
Apple only lets an iPhone run apps that are signed, so pick one route below.

## Build the file
1. GitHub -> **Actions** -> **iOS build (unsigned IPA for sideloading)** -> **Run workflow**.
2. Wait about 10 to 20 minutes, open the finished run, download the artifact
   **devflow-academy-ios** (a zip holding `devflow-academy-unsigned.ipa`).

## Route A: test on your own iPhone, free (7-day signature)
1. Install **Sideloadly** (Windows or Mac) or **AltStore** on your computer.
2. Connect the iPhone by cable, trust the computer.
3. Drag `devflow-academy-unsigned.ipa` into Sideloadly, enter your Apple ID, press Start.
4. On the iPhone: Settings -> General -> VPN & Device Management -> trust your Apple ID.
5. The app stops opening after 7 days; install it again to renew.
Limits: Sign in with Apple does not work with a free account (the capability is
removed when re-signing); email sign-in, courses, lessons and quizzes do.

## Route B: TestFlight (testers, up to 90 days), needs a paid Apple Developer account (US$99/year)
1. In App Store Connect create the app with bundle id `com.devflowacademy.app`.
2. Add a distribution certificate and provisioning profile (or use Xcode "Automatic").
3. On a Mac: `tools/build_release.sh ios`, then upload `build/ios/ipa/*.ipa` with
   Transporter or `xcrun altool`. Testers install through the TestFlight app.
   To build this in CI as well, tell us and we will add the signing secrets
   (certificate p12, profile, App Store Connect API key) to the workflow.

## Not yet configured for iOS
- Google sign-in needs the iOS client id and reversed URL scheme in `Info.plist`
  (see `docs/MOBILE_SETUP.md`). The backend endpoint for social sign-in also does not exist yet.
- Push notifications need an APNs key and Firebase (not started).
- Nothing has been run on a real iPhone yet, so expect small fixes after the first install.
