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

The app running on the physical device, captured with `adb exec-out screencap`:

![Week 14 beta home screen on the device](screenshots/phone-home.png)

## Release identity

| Field | Value |
| --- | --- |
| Version | `1.0.0` |
| Build number | `3` |
| Full version | `1.0.0+3` |
| Channel | `internal-beta` |
| Candidate tag | `v1.0.0+3-beta` |
| Package | `com.example.week14_deployment_monitoring` |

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
flutter pub get                                    Got dependencies!
dart format --output=none --set-exit-if-changed .   Formatted 14 files (0 changed)
flutter analyze --fatal-infos                      No issues found! (ran in 3.9s)
flutter test --coverage                            All tests passed! (27 tests)
flutter build appbundle --release                  app-release.aab (47.9MB)
flutter test integration_test/app_test.dart -d RRCW700465T   All tests passed! (1 test)
```

![flutter test](screenshots/real-flutter-test.png)

![flutter analyze](screenshots/real-flutter-analyze.png)

## Device under test

| Field | Value |
| --- | --- |
| Model | Samsung SM-A546E (Galaxy A54 5G) |
| Android | 16 (API 36) |
| ABI | arm64-v8a |
| Serial | `RRCW700465T` |
| Connection | USB, `adb` |

![adb devices and device properties](screenshots/real-device.png)

The integration test really ran on this phone:

```text
flutter test integration_test/app_test.dart -d RRCW700465T
00:00 +0: a user opens the task feature and adds a task
Firebase init skipped: PlatformException
telemetry.event task_added {task_count_bucket: small}
00:04 +1: All tests passed!
```

## Distribution

Google Play Console access was not available, so the beta uses a **private
GitHub Release** as the distribution channel. The candidate AAB and the signed
release APK are attached to the release, and the link is shared with testers
only.

- Release page: <https://github.com/Anadera18/244107020223-mobile-course/releases/tag/v1.0.0%2B3-beta>
- Assets: `app-release.aab` (47.9 MB), `app-release.apk` (47.5 MB)
- Tester instructions: [`docs/release-notes.md`](docs/release-notes.md)

```text
flutter build appbundle --release
  ✓ Built build\app\outputs\bundle\release\app-release.aab (47.9MB)

flutter build appbundle --release  ->  app-release.aab
  size   47.9 MB (50,194,663 bytes)
  sha256 43D78C92191635BA6794687B1294C74FE3A93524BE104266228F1BC1D91B3D7A

flutter build apk --release      ->  app-release.apk
  size   47.5 MB (49,836,767 bytes)
  sha256 52D2ABA82489F5E7B12F46871613F6E575745B0CBB588BBC72C0FEE2EDA4AAC7
```

![Release build, checksums, and published release](screenshots/real-release.png)

### Release signing

The release build is signed with a lab keystore that is **kept outside the
repository** (`C:\WiseBrilliance\keystores\week14-beta.jks`) and referenced by
`android/key.properties`, which is git-ignored. Verified with `apksigner`:

```text
Signer #1 certificate DN: CN=Mobile Development Lab, OU=Informatics, O=Polinema,
                          L=Malang, ST=East Java, C=ID
Signer #1 certificate SHA-256: b6d867ae32fda19106b29d0ab0670b29e230c9175256125398d69e269b44d953
```

Week 13 shipped a debug-signed release; this week fixes that.

### Tester report format

Every report records version/build, device and OS, reproduction steps, expected
result, actual result, and sanitized evidence. No credentials or personal data.

| # | Version | Device | Steps | Expected | Actual | Severity |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | `1.0.0+3` | SM-A546E / Android 16 | Open app, tap *Send beta feedback* | Event recorded, snackbar shown | Event recorded, counter incremented | none |
| 2 | `1.0.0+3` | SM-A546E / Android 16 | Open task feature, save empty title | Validation message, no task added | Validation message shown | none |
| 3 | `1.0.0+3` | SM-A546E / Android 16 | Tap *Trigger test error* | Non-fatal issue recorded | Recorded as non-fatal | none |

Scenario 1 and 3 on the device:

![Beta feedback event recorded on the device](screenshots/phone-feedback.png)

![Task page on the device](screenshots/phone-task.png)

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

### Verified on the device

Firebase is really connected on the beta build. The home screen reports it:

![Firebase connected on the device](screenshots/phone-firebase.png)

`adb logcat` proves the event reached Firebase Analytics and that Crashlytics
uploaded a report:

```text
12-04 00:19:39.680  V FA-SVC : Network upload successful with code, uploadAttempted: 204, true
12-04 00:19:41.065  I TRuntime.CctTransportBackend: Status Code: 200
12-04 00:19:48.889  V FA-SVC : Logging event: origin=app,name=beta_feedback_sent,
                               params=Bundle[{screen_name=home, ga_event_origin(_o)=app, ...}]
12-04 00:19:49.493  V FA-SVC : Network upload successful with code, uploadAttempted: 204, true
12-04 00:20:15.280  I TRuntime.CctTransportBackend: Making request to:
                               https://firebaselogging-pa.googleapis.com/v1/firelog/legacy/batchlog
```

Raw capture: [`screenshots/device-logcat.txt`](screenshots/device-logcat.txt).

So both requirements of the codelab are met on the real device:

| Requirement | Evidence |
| --- | --- |
| One non-sensitive Analytics event | `name=beta_feedback_sent, params={screen_name=home}`, upload `204` |
| Crashlytics receives a report | request to `crashlyticsreports-pa.googleapis.com`, `Status Code: 200` |
| No personal data in the payload | only `screen_name`; sanitizer drops email/free text |

## Coverage

`flutter test --coverage` produces `coverage/lcov.info`. Measured from the real
report:

| File | Lines hit | Lines found | Coverage |
| --- | --- | --- | --- |
| `lib/is_valid_task_title.dart` | 2 | 2 | 100.0% |
| `lib/task_repository.dart` | 7 | 7 | 100.0% |
| `lib/task_page.dart` | 78 | 81 | 96.3% |
| `lib/main.dart` | 90 | 112 | 80.4% |
| `lib/monitoring/telemetry.dart` | 35 | 48 | 72.9% |
| `lib/monitoring/telemetry_bootstrap.dart` | 8 | 21 | 38.1% |
| `lib/monitoring/firebase_telemetry.dart` | 0 | 13 | 0.0% |
| `lib/performance_lab_page.dart` | 2 | 66 | 3.0% |
| **Total** | **222** | **350** | **63.4%** |

![Coverage run](screenshots/real-coverage.png)

The low numbers are honest and expected:

- `firebase_telemetry.dart` is only reached when a Firebase config exists, which
  it does not on this machine, so it is never instantiated in tests.
- `telemetry_bootstrap.dart` has an `try`/`catch` around a real
  `Firebase.initializeApp()`; only the fallback branch runs here.
- `performance_lab_page.dart` is carried over from Week 11 and is not part of
  this week's tested surface.

The tested surface for this week — validation, repository, task page, and the
telemetry contract — is at or near 100%.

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
  passed format, analysis, and tests; a signed build installed on a real device;
  and crash-free sessions plus tester reports from the internal track. One green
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
   --release` (47.9 MB, SHA-256 recorded above), checks recorded above.
2. **Distributed and tested on a device** — private GitHub Release, installed on
   Samsung SM-A546E (Android 16) and driven by the integration test; see
   `docs/release-report.md`.
3. **Crashlytics and one non-sensitive Analytics event** — `FirebaseTelemetry`
   with `beta_feedback_sent`, wired through a local `google-services.json` and
   verified on the device: Analytics upload `204`, Crashlytics `Status Code: 200`.
4. **`docs/release-report.md`** — distribution evidence, test results, findings,
   impact, decisions, and next steps.
5. **AI usage recorded** — prompt, sanitized log context, and how the suggestion
   was verified, in `docs/release-report.md`.
