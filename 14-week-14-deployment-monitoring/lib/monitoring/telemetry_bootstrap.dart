/// Chooses the monitoring backend at startup.
///
/// The beta build ships with a Firebase configuration, so it reports to
/// Analytics and Crashlytics. A build without that configuration (CI, or a
/// fresh clone) must still start, so the failure to initialise Firebase is
/// caught and the app falls back to [LocalTelemetry]. That fallback is a
/// deliberate design decision, not an accident: it keeps the repository free
/// of Firebase keys while keeping the pipeline green.
library;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../app_info.dart';
import 'firebase_telemetry.dart';
import 'telemetry.dart';

/// Which backend is active, and why.
enum TelemetryMode {
  /// Firebase Analytics and Crashlytics are connected.
  firebase,

  /// Everything stays on the device; used when Firebase is not configured.
  local,
}

/// Result of [initializeTelemetry].
class TelemetrySetup {
  const TelemetrySetup({
    required this.telemetry,
    required this.mode,
    required this.detail,
  });

  final Telemetry telemetry;
  final TelemetryMode mode;

  /// Short human readable explanation, shown on the home screen so a tester
  /// can see which mode a build is running in.
  final String detail;

  bool get isFirebase => mode == TelemetryMode.firebase;
}

/// Initialises monitoring and installs the global error handlers.
///
/// [forceLocal] lets a test or a widget test skip Firebase entirely.
Future<TelemetrySetup> initializeTelemetry({bool forceLocal = false}) async {
  Telemetry telemetry;
  TelemetryMode mode;
  String detail;

  if (forceLocal) {
    telemetry = LocalTelemetry();
    mode = TelemetryMode.local;
    detail = 'Local telemetry (forced)';
  } else {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      final firebaseTelemetry = FirebaseTelemetry();
      await firebaseTelemetry.setReleaseContext(
        version: appVersion,
        buildNumber: appBuildNumber,
        channel: releaseChannel,
      );
      telemetry = firebaseTelemetry;
      mode = TelemetryMode.firebase;
      detail = 'Firebase Crashlytics + Analytics connected';
    } catch (error) {
      telemetry = LocalTelemetry();
      mode = TelemetryMode.local;
      detail = 'Firebase not configured, using local telemetry';
      if (kDebugMode) {
        debugPrint('Firebase init skipped: ${error.runtimeType}');
      }
    }
  }

  _installErrorHandlers(telemetry);

  return TelemetrySetup(
    telemetry: telemetry,
    mode: mode,
    detail: detail,
  );
}

void _installErrorHandlers(Telemetry telemetry) {
  // Mirrors the pattern from the codelab: framework errors and uncaught
  // asynchronous errors both reach the monitoring backend.
  FlutterError.onError = (FlutterErrorDetails details) {
    telemetry.recordError(
      details.exception,
      details.stack ?? StackTrace.empty,
      reason: 'FlutterError: ${details.library ?? 'unknown'}',
      fatal: true,
    );
    FlutterError.presentError(details);
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    telemetry.recordError(error, stack, reason: 'uncaught', fatal: true);
    return true;
  };
}
