/// Firebase-backed monitoring, used by the beta build.
///
/// This file is only reached when a Firebase configuration is present on the
/// device. In CI the configuration file is deliberately absent, so the app
/// falls back to [LocalTelemetry] instead of crashing at startup.
library;

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';

import 'telemetry.dart';

/// Sends allow-listed events to Firebase Analytics and errors to Crashlytics.
///
/// Parameter filtering happens in [sanitizeParameters] before anything reaches
/// this class, so the same guarantee holds for both backends.
class FirebaseTelemetry implements Telemetry {
  FirebaseTelemetry({
    FirebaseAnalytics? analytics,
    FirebaseCrashlytics? crashlytics,
  })  : _analytics = analytics ?? FirebaseAnalytics.instance,
        _crashlytics = crashlytics ?? FirebaseCrashlytics.instance;

  final FirebaseAnalytics _analytics;
  final FirebaseCrashlytics _crashlytics;

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const <String, Object?>{},
  }) async {
    final cleaned = sanitizeParameters(name, parameters);
    await _analytics.logEvent(name: name, parameters: cleaned);
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    String? reason,
    bool fatal = false,
  }) async {
    await _crashlytics.recordError(
      error,
      stack,
      reason: reason,
      fatal: fatal,
    );
  }

  /// Tags the report with the build identity so a crash can be matched to a
  /// release candidate in the dashboard.
  Future<void> setReleaseContext({
    required String version,
    required String buildNumber,
    required String channel,
  }) async {
    await _crashlytics.setCustomKey('app_version', version);
    await _crashlytics.setCustomKey('build_number', buildNumber);
    await _crashlytics.setCustomKey('release_channel', channel);
    await _crashlytics.setUserIdentifier('');
  }
}
