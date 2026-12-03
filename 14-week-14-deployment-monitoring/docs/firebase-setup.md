# Firebase setup

The beta build reports to Firebase Crashlytics and Analytics. The configuration
file is **not committed**, because this repository is public and the file
identifies the Firebase project.

## Files that stay out of git

```
android/app/google-services.json
lib/firebase_options.dart
android/key.properties
*.jks
```

They are listed in `.gitignore`.

## How the config was produced

```bash
npm i -g firebase-tools
dart pub global activate flutterfire_cli
firebase login
firebase projects:create week14-deploy-monitoring   # or Add project in console
flutterfire configure --project=week14-deploy-monitoring \
  --platforms=android \
  --android-package-name=com.example.week14_deployment_monitoring
```

`flutterfire configure` writes `android/app/google-services.json` and
`lib/firebase_options.dart`, and registers the Android app
`1:274304574854:android:e2497ede38fd64b8983807`.

### The console step that the CLI cannot do

On a fresh Cloud project, `firebase projects:addfirebase` returns
`403 PERMISSION_DENIED` until the Firebase Terms of Service are accepted in the
console. Create (or open) the project once at
<https://console.firebase.google.com/project/week14-deploy-monitoring/overview>
and accept the terms. After that, `firebase projects:list` shows the project and
`flutterfire configure` succeeds.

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
screen shows which mode is active, so a tester can tell a Firebase build from a
local one at a glance.

## Verifying on a device

Crashlytics does not report from a debug build on Android. Use a release build:

```bash
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Then enable Analytics debug logging and watch the app:

```bash
adb shell setprop debug.firebase.analytics.app com.example.week14_deployment_monitoring
adb shell setprop log.tag.FA VERBOSE
adb shell setprop log.tag.FA-SVC VERBOSE
adb logcat | findstr /i "FA-SVC beta_feedback crashlytics"
```

Expected output for the beta feedback action:

```text
V FA-SVC : Logging event: origin=app,name=beta_feedback_sent,params=Bundle[{screen_name=home, ...}]
V FA-SVC : Network upload successful with code, uploadAttempted: 204, true
I TRuntime.CctTransportBackend: Making request to: https://crashlyticsreports-pa.googleapis.com/...
I TRuntime.CctTransportBackend: Status Code: 200
```

## Dashboard

- Analytics: <https://console.firebase.google.com/project/week14-deploy-monitoring/analytics>
- Crashlytics: <https://console.firebase.google.com/project/week14-deploy-monitoring/crashlytics>

Data appears after a short processing delay. Use the Analytics **DebugView** while
the `debug.firebase.analytics.app` property is set to see events in near real
time.
