# Release report — Week 14 beta

## Candidate

| Field | Value |
| --- | --- |
| Version | `1.0.0+3` |
| Channel | `internal-beta` |
| Tag | `v1.0.0+3-beta` |
| Artifact | `build/app/outputs/bundle/release/app-release.aab` (47.9 MB) |
| APK | `build/app/outputs/flutter-apk/app-release.apk` (47.5 MB) |
| Signing | Lab keystore, kept outside the repository |

## Checks

| Command | Result |
| --- | --- |
| `flutter pub get` | Got dependencies |
| `dart format --output=none --set-exit-if-changed .` | 14 files, 0 changed |
| `flutter analyze --fatal-infos` | No issues found |
| `flutter test --coverage` | 27 tests passed |
| `flutter build apk --release` | APK built, release-signed |
| `flutter build appbundle --release` | AAB built (47.9 MB) |
| `flutter test integration_test/app_test.dart -d RRCW700465T` | 1 test passed on device |

## Distribution evidence

Google Play Console was not available, so the beta was distributed through a
private GitHub Release (`v1.0.0+3-beta`) with the AAB and APK attached, and
installed on the test device over USB.

| Field | Value |
| --- | --- |
| Device | Samsung SM-A546E |
| Android | 16 (API 36) |
| ABI | arm64-v8a |
| Install | `adb install app-release.apk` |

## Test results

| Scenario | Expected | Actual | Verdict |
| --- | --- | --- | --- |
| Send beta feedback | Event recorded, snackbar | Event recorded, counter incremented, Analytics upload `204` | pass |
| Empty task title | Validation message | Validation message, list unchanged | pass |
| Trigger test error | Non-fatal issue recorded | Non-fatal error recorded, Crashlytics `200` | pass |
| Monitoring mode | Firebase on beta build | "Firebase Crashlytics + Analytics connected" | pass |

## Firebase evidence

| Requirement | Evidence |
| --- | --- |
| Analytics event | `Logging event: origin=app,name=beta_feedback_sent,params=Bundle[{screen_name=home, ...}]` |
| Analytics delivery | `Network upload successful with code, uploadAttempted: 204, true` |
| Crashlytics delivery | `crashlyticsreports-pa.googleapis.com` → `Status Code: 200` |
| No personal data | payload carries only `screen_name`; the sanitizer drops email and free text |

Dashboard: https://console.firebase.google.com/project/week14-deploy-monitoring/analytics
and https://console.firebase.google.com/project/week14-deploy-monitoring/crashlytics

## Findings

1. **Crashlytics does not report from debug builds on Android.** The verification
   build must be a release build. Impact: medium if forgotten; documented in
   `docs/firebase-setup.md`.
2. **Release signing was debug-signed in Week 13.** Fixed here: `key.properties`
   points at a lab keystore outside the repository, and the release build type
   uses it. Impact: the installed build is properly signed
   (`CN=Mobile Development Lab`, SHA-256 `b6d867ae…44d953`).
3. **`google-services.json` cannot be committed.** The repository is public, so
   the file stays local and the Gradle plugins are applied conditionally. CI
   still builds a working AAB in local-telemetry mode. Impact: low.
4. **Firebase project activation needed a console click.** `projects:addfirebase`
   returned `403` until the Firebase Terms of Service were accepted in the
   console. Impact: one manual step, now done.

## Decisions

- **Continue** the internal beta. No crash or blocked flow was found on the test
  device, and both telemetry channels delivered.
- Keep the distribution limited to invited testers until a second build confirms
  the same results on a different Android version.

## Next steps

1. Add a second device (Android 13 or lower) to the beta group.
2. Move the Firebase config into a GitHub Secret and let CI build the beta AAB.
3. Add a crash-free sessions check to the release checklist.
4. Replace the lab keystore with a Play App Signing key before any public track.

## AI usage

- Prompt: summarise the `flutter test` and `adb logcat` output and propose
  likely causes for a missing Analytics event.
- Sanitized context: event names, package id, Android version, and error type.
  No email, token, or task title was included.
- Verification: each suggestion was checked against the code in
  `lib/monitoring/` and against a fresh `flutter test` run. The AI suggested
  that an event could be dropped by the sanitizer; the allow-list in
  `allowedEventParameters` confirmed the rule and the logcat output confirmed
  the real payload.
