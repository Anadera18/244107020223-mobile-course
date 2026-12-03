# Firebase setup

The beta build reports to Firebase Crashlytics and Analytics. The configuration
file is **not committed**, because this repository is public and the file
identifies the Firebase project.

## Files that stay out of git

```
android/app/google-services.json
android/key.properties
*.jks
```

They are listed in `.gitignore`.

## How the config was produced

```bash
npm i -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
flutterfire configure --project=week14-deploy-monitoring
```

`flutterfire configure` writes `android/app/google-services.json` and registers
the Android app with the package id `com.example.week14_deployment_monitoring`.

## How the build reacts to the file

`android/app/build.gradle.kts` applies the Google Services and Crashlytics
Gradle plugins **only when the file exists**:

```kotlin
val hasFirebaseConfig = file("google-services.json").exists()
if (hasFirebaseConfig) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}
```

Without the file, the build still succeeds and `initializeTelemetry()` catches
the failed `Firebase.initializeApp()` and returns `LocalTelemetry`. The home
screen shows which mode is active.

## Verifying on a device

Crashlytics does not report from a debug build on Android. Use a release build:

```bash
flutter build apk --release
flutter install --release
```

Then:

```bash
# Analytics debug view
adb shell setprop debug.firebase.analytics.app com.example.week14_deployment_monitoring

# Watch the events this app logs
adb logcat | findstr /i "telemetry firebase"
```

Trigger the in-app **Trigger test error** action and wait for the issue to
appear in Crashlytics under version `1.0.0+3`.

## What was not verified

The Firebase dashboard screenshots are captured manually after the release build
is installed, because the dashboard requires the project owner's Google session.
The code path, event name, and error type are verified locally through the
telemetry tests and `adb logcat`.
