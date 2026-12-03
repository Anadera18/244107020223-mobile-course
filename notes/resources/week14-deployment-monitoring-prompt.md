# Prompt: Week 14 Jobsheet — Deployment & Monitoring

Reusable prompt to generate the Week 14 deliverable, mirroring the Week 12/13 workflow.

---

## Prompt

Do the Week 14 jobsheet, complete the folder with this output:

```
├── 14-week-14-deployment-monitoring/
│   ├── README.md
│   ├── docs/
│   │   ├── release-report.md
│   │   ├── release-notes.md
│   │   └── firebase-setup.md
│   ├── lib/               # app + monitoring layer
│   ├── test/
│   ├── integration_test/
│   ├── coverage/
│   └── screenshots/
```

Base it on Week 13 (`13-week-13-ci-cd-automation`). Use English in `README.md`,
include **real** screenshots (not dummy) that match the codelab sections, and
adapt to the codelab below.

Source (English):
- https://jti-polinema.github.io/flutter-codelab/14-minggu-14-deployment-monitoring/index-en.html#0
- ...#1 ...#2 ...#3 ...#4 ...#5 ...#6

Use only Week 14 screenshots; do not include Week 11–13 screenshots.

## Codelab content to cover

**#0 Welcome** — from a release candidate to beta testing; learning objectives;
what you need; internal distribution is still a release.

**#1 From CI to beta release** — confirm checks, increment the build number,
build the AAB, upload to internal testing, collect reports, reproduce and decide.

**#2 Testing tracks** — Play internal testing; Firebase App Distribution as the
alternative when Play Console is unavailable; document limitations.

**#3 Version and build** — `1.0.0+21` means version `1.0.0`, build `21`; link
the candidate to a commit or tag; run format, analyze, test, and
`flutter build appbundle --release`; keep the AAB with its notes.

**#4 Distribution** — Play Console internal track, or an approved private
method; record version/build, device and OS, steps, expected, actual, sanitized
evidence.

**#5 Firebase** — `firebase_crashlytics` + `firebase_analytics`, register error
handlers after `Firebase.initializeApp()`, log one non-sensitive event, never
send form contents, emails, or tokens.

**#6 Verify and triage** — trigger the event and a non-fatal error, check the
dashboard, compare crash-free sessions, decide to hold or continue, and sanitize
logs before using AI.

## Evidence requirements (real, not dummy)

- `flutter pub get`, `dart format --set-exit-if-changed .`,
  `flutter analyze --fatal-infos`, `flutter test --coverage` with real output.
- Real device evidence: `adb devices`, device model, Android version, ABI,
  install and screenshots from the phone.
- Real AAB build with size and SHA-256.
- Distribution evidence through the chosen channel, with the tag and link.
- Firebase mode visible in the app and in `adb logcat`; dashboard captures are
  taken by the project owner.

## Notes learned from doing this week

- `firebase projects:create` can fail with `addFirebase` 403 until the account
  accepts the Firebase Terms of Service in the console.
- Enabling `firebase.googleapis.com` via Service Usage is required before
  `addFirebase` succeeds on a fresh Cloud project.
- Crashlytics does not report from debug builds on Android; verify with a
  release build.
- Keep `google-services.json`, `key.properties`, and the keystore out of git and
  apply the Gradle plugins conditionally so CI still builds.
- Windows plugin builds need symlink support (Developer Mode); removing unused
  `web/` and `windows/` platforms avoids it on a non-admin machine.
