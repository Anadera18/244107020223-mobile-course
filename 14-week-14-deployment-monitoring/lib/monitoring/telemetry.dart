/// Monitoring contract for the Week 14 beta release.
///
/// The app never talks to a monitoring SDK directly. It talks to [Telemetry],
/// which keeps the release code testable and lets the same app run with or
/// without a Firebase configuration.
///
/// Only allow-listed events and parameters are accepted. Anything that looks
/// like personal data (an email address, a token, a long free-text value) is
/// dropped before it leaves the app, so a mistake in a call site cannot leak
/// user data into Analytics or Crashlytics.
library;

import 'dart:async';
import 'dart:collection';

/// Event names used by the beta build.
///
/// Keeping the names in one place makes the analytics dashboard and the code
/// agree, and makes an accidental typo a compile error instead of a silent
/// missing event.
abstract final class TelemetryEvent {
  /// A tester tapped "Send beta feedback" on the home screen.
  static const String betaFeedbackSent = 'beta_feedback_sent';

  /// A task was added successfully from the task feature.
  static const String taskAdded = 'task_added';

  /// A deliberately raised non-fatal error, used to prove that error
  /// reporting works on a test build.
  static const String syntheticTestError = 'synthetic_test_error';
}

/// The parameters each event is allowed to carry.
///
/// A parameter that is not listed here is discarded. That is a hard rule, not
/// a convention: it means a new field added at a call site cannot start
/// shipping user content by accident.
const Map<String, Set<String>> allowedEventParameters = <String, Set<String>>{
  TelemetryEvent.betaFeedbackSent: <String>{'screen_name'},
  TelemetryEvent.taskAdded: <String>{'task_count_bucket'},
  TelemetryEvent.syntheticTestError: <String>{'trigger'},
};

/// Values that are safe to send for a parameter.
///
/// Identifiers and short enum-like labels pass. Free text, email addresses,
/// and long tokens fail, because they are the shapes personal data takes.
final RegExp _safeParameterValue = RegExp(r'^[a-zA-Z0-9_.-]{1,32}$');

/// Returns true when [value] is short and shaped like an identifier.
bool isSafeParameterValue(String value) => _safeParameterValue.hasMatch(value);

/// Removes every parameter that is not allow-listed for [eventName], and every
/// allow-listed parameter whose value is not shaped like an identifier.
///
/// The result is what actually gets sent to a monitoring backend.
Map<String, Object> sanitizeParameters(
  String eventName,
  Map<String, Object?> parameters,
) {
  final allowed = allowedEventParameters[eventName];
  if (allowed == null || allowed.isEmpty) {
    return <String, Object>{};
  }
  final cleaned = <String, Object>{};
  for (final entry in parameters.entries) {
    if (!allowed.contains(entry.key)) continue;
    final value = entry.value;
    if (value is String) {
      if (!isSafeParameterValue(value)) continue;
      cleaned[entry.key] = value;
    } else if (value is int) {
      cleaned[entry.key] = value;
    } else if (value is bool) {
      cleaned[entry.key] = value;
    }
  }
  return cleaned;
}

/// Buckets a task count so the exact number of user tasks is never shipped.
String taskCountBucket(int count) {
  if (count <= 0) return 'none';
  if (count <= 2) return 'small';
  if (count <= 5) return 'medium';
  return 'large';
}

/// A single recorded call, kept in memory for local verification.
class TelemetryRecord {
  TelemetryRecord.event(this.name, this.parameters)
      : error = null,
        stack = null,
        fatal = false;

  TelemetryRecord.error(this.error, this.stack, {required this.fatal})
      : name = 'error',
        parameters = const <String, Object>{};

  final String name;
  final Map<String, Object> parameters;
  final Object? error;
  final StackTrace? stack;
  final bool fatal;

  bool get isError => error != null;

  @override
  String toString() {
    if (isError) {
      return 'telemetry.error fatal=$fatal type=${error.runtimeType}';
    }
    return 'telemetry.event $name $parameters';
  }
}

/// Monitoring backend used by the app.
abstract interface class Telemetry {
  /// Records a product event. [parameters] is filtered before it is stored.
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const <String, Object?>{},
  });

  /// Records a caught error. [fatal] mirrors what the backend should treat as
  /// a crash.
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    String? reason,
    bool fatal = false,
  });
}

/// Monitoring implementation that keeps everything on the device.
///
/// It is the fallback when no Firebase configuration is present, for example
/// in CI where the Firebase config file is deliberately absent. It writes a
/// structured line to the debug console, so the same event can be verified
/// with `adb logcat` on a real device without sending anything anywhere.
class LocalTelemetry implements Telemetry {
  LocalTelemetry({
    this.printToConsole = true,
    this.maxRecords = 50,
  });

  final bool printToConsole;
  final int maxRecords;

  final List<TelemetryRecord> _records = <TelemetryRecord>[];

  /// Most recent first, at most [maxRecords] entries.
  List<TelemetryRecord> get records => UnmodifiableListView(_records);

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const <String, Object?>{},
  }) async {
    final cleaned = sanitizeParameters(name, parameters);
    final record = TelemetryRecord.event(name, cleaned);
    _remember(record);
    if (printToConsole) {
      // Structured and greppable: `adb logcat | findstr telemetry`.
      printToConsoleLine(record.toString());
    }
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    String? reason,
    bool fatal = false,
  }) async {
    final record = TelemetryRecord.error(error, stack, fatal: fatal);
    _remember(record);
    if (printToConsole) {
      printToConsoleLine(
        'telemetry.error fatal=$fatal type=${error.runtimeType} '
        'reason=${reason ?? '-'}',
      );
    }
  }

  void _remember(TelemetryRecord record) {
    _records.insert(0, record);
    if (_records.length > maxRecords) {
      _records.removeRange(maxRecords, _records.length);
    }
  }

  /// Overridable so tests do not depend on the console.
  void printToConsoleLine(String line) {
    // ignore: avoid_print
    print(line);
  }
}
