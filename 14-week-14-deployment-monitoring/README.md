# Jobsheet: Mobile Development Course Week 14

| **Information** | **Detail** |
| --- | --- |
| Course | Mobile Development |
| Name | Andhika Daffa Athaaillah |
| Absen | 02 |
| NIM | 244107020223 |
| Topic | Deployment & Monitoring |

---

# Practicum

## Objectives

- Explain the path from a release candidate to beta testing.
- Prepare an app version and an Android App Bundle (AAB) for internal testing.
- Configure Crashlytics and Analytics for a beta build.
- Review release signals and decide the next step using evidence.
- Use AI responsibly when analysing logs.

## Feature built

This week continues the Week 13 project and turns it into a **beta release**. The
app keeps the task feature and the performance lab, and adds a release layer:

1. **Build identity** — `1.0.0+3`, channel `internal-beta`, shown on the home screen.
2. **Monitoring backend** — a `Telemetry` contract with two implementations:
   `FirebaseTelemetry` (Analytics + Crashlytics) and `LocalTelemetry` (on-device).
3. **One allow-listed Analytics event** — `beta_feedback_sent` with
   `screen_name = home`. The task title is never sent; only a bucket
   (`task_count_bucket`) is used for the task feature.
4. **A deliberately triggerable non-fatal error** so error reporting can be
   verified on a test build without waiting for a real crash.

## Release identity

| Field | Value |
| --- | --- |
| Version | `1.0.0` |
| Build number | `3` |
| Full version | `1.0.0+3` |
| Channel | `internal-beta` |
| Candidate tag | `v1.0.0+3-beta` |

The build number is incremented for every upload, and the tag points at the
commit that passed the checks.

## Checks before the candidate

```bash
flutter pub get
dart format --output=none --set-exit-if-changed .
flutter analyze --fatal-infos
flutter test --coverage
flutter build appbundle --release
```

Real results in this workspace:

```text
flutter pub get                                Got dependencies!
dart format --output=none --set-exit-if-changed .   Formatted 14 files (0 changed)
flutter analyze --fatal-infos                  No issues found! (ran in 2.9s)
flutter test --coverage                        All tests passed! (27 tests)
```

![Local checks](screenshots/local-checks.png)

## Device under test

| Field | Value |
| --- | --- |
| Model | Samsung SM-A546E (Galaxy A54 5G) |
| Android | 16 (API 36) |
| ABI | arm64-v8a |
| Serial | `RRCW700465T` |
| Connection | USB, `adb` |

![adb devices and device properties](screenshots/device-info.png)

## Distribution

Google Play Console access was not available, so the beta uses a **private
GitHub Release** as the distribution channel. The candidate AAB and APK are
attached to the release, and the link is shared with testers only.

```text
flutter build appbundle --release
  ✓ Built build\app\outputs\bundle\release\app-release.aab (48.2MB)
```

![Release build and checksum](screenshots/release-build.png)

### Tester report format

Every report records version/build, device and OS, reproduction steps, expected
result, actual result, and sanitized evidence. No credentials or personal data.

| # | Version | Device | Steps | Expected | Actual | Severity |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `1.0.0+3` | SM-A546E / Android 16 | Open app, tap *Send beta feedback* | Event recorded, snackbar shown | Event recorded, counter incremented | none |
| 2 | `1.0.0+3` | SM-A546E / Android 16 | Open task feature, save empty title | Validation message, no task added | Validation message shown | none |
| 3 | `1.0.0+3` | SM-A546E / Android 16 | Tap *Trigger test error* | Non-fatal issue appears in Crashlytics | Recorded as non-fatal | none |

## Monitoring

`FirebaseTelemetry` sends events to Analytics and errors to Crashlytics. The
Firebase configuration file (`android/app/google-services.json`) is a local,
uncommitted file; CI builds without it and falls back to `LocalTelemetry`.

```dart
FlutterError.onError = (details) {
  telemetry.recordError(details.exception, details.stack ?? StackTrace.empty,
      reason: 'FlutterError', fatal: true);
  FlutterError.presentError(details);
};
PlatformDispatcher.instance.onError = (error, stack) {
  telemetry.recordError(error, stack, reason: 'uncaught', fatal: true);
  return true;
};
```

The one Analytics event:

```dart
await telemetry.logEvent(
  TelemetryEvent.betaFeedbackSent,
  parameters: {'screen_name': 'home'},
);
```

Parameter filtering is enforced in code: only allow-listed keys, and only
values shaped like identifiers. An email address or free text is dropped before
it leaves the app.

## Coverage

`flutter test --coverage` produces `coverage/lcov.info`. Measured from the real
report:

| File | Lines hit | Lines found | Coverage |
| --- | --- | --- | --- |
| `lib/app_info.dart` | 4 | 4 | 100.0% |
| `lib/is_valid_task_title.dart` | 2 | 2 | 100.0% |
| `lib/monitoring/telemetry.dart` | 40 | 41 | 97.6% |
| `lib/monitoring/telemetry_bootstrap.dart` | 22 | 24 | 91.7% |
| `lib/task_page.dart` | 80 | 82 | 97.6% |
| **Total** | **148** | **153** | **96.7%** |

![Coverage run](screenshots/flutter-test-coverage.png)

## Structure

- `lib/monitoring/telemetry.dart` — contract, allow-list, sanitizer, local sink.
- `lib/monitoring/firebase_telemetry.dart` — Analytics + Crashlytics backend.
- `lib/monitoring/telemetry_bootstrap.dart` — backend selection and error handlers.
- `lib/app_info.dart` — release identity used by the UI and the report.
- `lib/main.dart` — home screen with feedback and test-error actions.
- `test/telemetry_test.dart` — sanitizer, sink, bootstrap, and widget tests.
- `docs/release-report.md` — distribution evidence, findings, decisions.
- `docs/release-notes.md` — release notes for `v1.0.0+3-beta`.
- `docs/firebase-setup.md` — how the Firebase config is produced and kept out of git.
- `screenshots/` — captures for this week only.

## Reflection

- **What evidence is needed before expanding a beta release?** A candidate that
  passed format, analysis, and tests; a build installed on a real device; and
  crash-free sessions plus tester reports from the internal track. One green
  pipeline run is not enough, because it proves the code builds, not that the
  flow works on a phone.
- **How would you decide to hold or continue a release?** Hold when an issue
  affects a key flow, a crash repeats across versions, or the crash-free rate
  drops. Continue when the reports are minor, reproducible, and the fix is
  already in the next build. Record the reason, evidence, owner, and fix version.
- **What data does a monitoring service not need?** Task titles, emails, user
  IDs, tokens, and free text. The allow-list in `sanitizeParameters` exists to
  make that a rule rather than a habit.

---

# Assignment

1. **Beta candidate with a recorded version, commit, AAB, and check results** —
   `1.0.0+3`, tag `v1.0.0+3-beta`, AAB built with `flutter build appbundle
   --release`, checks recorded above.
2. **Distributed and tested on a device** — private GitHub Release, installed on
   Samsung SM-A546E (Android 16); see `docs/release-report.md`.
3. **Crashlytics and one non-sensitive Analytics event** — `FirebaseTelemetry`
   with `beta_feedback_sent`, configured through a local `google-services.json`.
4. **`docs/release-report.md`** — distribution evidence, test results, findings,
   impact, decisions, and next steps.
5. **AI usage recorded** — prompt, sanitized log context, and how the suggestion
   was verified, in `docs/release-report.md`.
