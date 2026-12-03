# Release notes — v1.0.0+3-beta

## Changes

- Added build identity `1.0.0+3` (channel `internal-beta`) to the home screen.
- Added a monitoring layer: `Telemetry` contract with `FirebaseTelemetry` and
  `LocalTelemetry`.
- Added one Analytics event, `beta_feedback_sent`, with `screen_name = home`.
- Added a manual non-fatal error action for verifying Crashlytics on a test build.
- Added release signing through a keystore kept outside the repository.

## Known limitations

- `google-services.json` is local; CI builds without Firebase and falls back to
  local telemetry.
- Tested on one device only (Samsung SM-A546E, Android 16).
- Distributed through a private GitHub Release, not the Play internal track.
- Release key is a lab keystore, not a Play App Signing key.

## Test instructions

1. Install the attached APK.
2. Open **Week 14 Beta** and confirm the header shows `1.0.0+3 · internal-beta`.
3. Tap **Send beta feedback** — a snackbar appears and the counter increments.
4. Tap **Trigger test error** — a non-fatal error is recorded.
5. Open the task feature, try an empty title, then add a task.
