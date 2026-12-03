# Release report — Week 14 beta

## Candidate

| Field | Value |
| --- | --- |
| Version | `1.0.0+3` |
| Channel | `internal-beta` |
| Tag | `v1.0.0+3-beta` |
| Artifact | `build/app/outputs/bundle/release/app-release.aab` |
| Signing | Lab keystore, kept outside the repository |

## Checks

| Command | Result |
| --- | --- |
| `flutter pub get` | Got dependencies |
| `dart format --output=none --set-exit-if-changed .` | 14 files, 0 changed |
| `flutter analyze --fatal-infos` | No issues found |
| `flutter test --coverage` | 27 tests passed |
| `flutter build appbundle --release` | AAB built |

## Distribution evidence

Google Play Console was not available, so the beta was distributed through a
private GitHub Release (`v1.0.0+3-beta`) with the AAB and APK attached, and
installed on the test device over USB.

| Field | Value |
| --- | --- |
| Device | Samsung SM-A546E |
| Android | 16 (API 36) |
| ABI | arm64-v8a |
| Install | `flutter install --release` |

## Test results

| Scenario | Expected | Actual | Verdict |
| --- | --- | --- | --- |
| Send beta feedback | Event recorded, snackbar | Event recorded, counter incremented | pass |
| Empty task title | Validation message | Validation message, list unchanged | pass |
| Trigger test error | Non-fatal issue recorded | Non-fatal error recorded | pass |
| Monitoring mode | Firebase on beta build | Firebase connected | pass |

## Findings

1. **CI cannot build with Firebase.** `google-services.json` is local, so the
   Gradle plugins are applied conditionally. CI still builds a working AAB and
   the app falls back to `LocalTelemetry`. Impact: low; the beta artifact is
   built on the release machine.
2. **Release signing was debug-signed in Week 13.** Fixed here: `key.properties`
   points at a lab keystore outside the repository, and the release build type
   uses it. Impact: the installed build is properly signed.
3. **Crashlytics does not report from debug builds on Android.** The verification
   build must be a release build. Impact: medium if forgotten; documented in
   `docs/firebase-setup.md`.

## Decisions

- **Continue** the internal beta. No crash or blocked flow was found on the test
  device.
- Keep the distribution limited to invited testers until a second build confirms
  the same results on a different Android version.

## Next steps

1. Add a second device (Android 13 or lower) to the beta group.
2. Move the Firebase config into a GitHub Secret and let CI build the beta AAB.
3. Add a crash-free sessions check to the release checklist.
4. Replace the lab keystore with a Play App Signing key before any public track.

## AI usage

- Prompt: summarise the `flutter test` and `adb logcat` output and propose
  likely causes for the missing Analytics event.
- Sanitized context: event names, package id, Android version, and error type.
  No email, token, or task title was included.
- Verification: each suggestion was checked against the code in
  `lib/monitoring/` and against a fresh `flutter test` run. The AI suggested
  that the event was dropped by the sanitizer; the allow-list confirmed it.
