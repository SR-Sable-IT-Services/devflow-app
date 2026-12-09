# App size and cold start

Measured in the cloud session (no Android SDK or device there): assets, dependencies and the
code that runs before the first frame. **Not measured:** the real APK/AAB size and the cold
start time. Do those on a mid-range Android phone before release (steps below).

## Done

| Change | Before | After |
|---|---|---|
| Bundled fonts (Inter, Bricolage Grotesque, JetBrains Mono) | 1,472 KB | 335 KB |
| Unused `cupertino_icons` package | listed | removed |
| Release flags | none documented | `tools/build_release.sh` (`--obfuscate --split-debug-info`, bundle for Play) |

- Fonts are subset to Latin, Latin Extended-A, punctuation, currency (including the rupee sign)
  and arrows, with the weight ranges the app uses (Inter 400-700, Bricolage 500-800,
  JetBrains Mono 400-700). Other scripts (for example Devanagari) fall back to the phone's
  system font. Regenerate with `tools/subset_fonts.py` (originals live in `tools/font-src/`,
  outside the app bundle). All three fonts are SIL OFL 1.1, which allows subsetting; the
  licence texts still ship in the app.
- Android release already has R8 minify and resource shrinking on. Flutter tree-shakes icon
  fonts in release builds by default.
- `test/budget_test.dart` fails if fonts grow past 450 KB, all assets pass 1 MB, a removed
  package comes back, or `main()` awaits anything besides SharedPreferences.

## What runs before the first frame

`main()` does two things: register font licences (lazy, only when the licences page opens) and
read SharedPreferences (needed for the first-launch redirect). Everything else is lazy:

- Session restore (secure storage + `GET /users/me`) runs after the first frame; screens show
  skeletons meanwhile.
- `GET /app/config`, notification count and payment recovery are background calls that never
  block the UI.

## Heavy dependencies (cannot be removed without losing a feature)

| Package | Why it is large | Note |
|---|---|---|
| `razorpay_flutter` | Razorpay native SDK | Needed for in-app payment; if R1 forces website-only purchase on a platform, removing it there saves several MB. |
| `youtube_player_iframe` | Pulls a WebView plugin | Needed for video lessons. |
| `google_sign_in`, `sign_in_with_apple` | Native auth SDKs | Needed for D3. |

## Targets (to confirm on a device)

- Cold start to first usable frame: under 2.5 s on a mid-range Android phone (release build).
- Download size from Play (per-device, from the bundle): aim for under 25 MB.
- Universal APK (side-loading only): expect larger; do not use it as the budget.

## How to measure

```bash
# Size breakdown by package (open the .json in Dart DevTools "App Size")
flutter build apk --release --analyze-size --target-platform android-arm64 \
  --dart-define-from-file=env/prod.json

# Play-style size: build the bundle, then use bundletool to get per-device APK sizes
tools/build_release.sh android

# Cold start (release APK installed, app fully closed first)
adb shell am force-stop com.devflowacademy.app
adb shell am start -W -n com.devflowacademy.app/.MainActivity   # read TotalTime
```

Run the start-time check 5 times and take the median; the first run after install is slower.
Keep `build/symbols/` for every release: it is needed to read obfuscated crash stacks.
