import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:week14_deployment_monitoring/main.dart';
import 'package:week14_deployment_monitoring/monitoring/telemetry.dart';
import 'package:week14_deployment_monitoring/monitoring/telemetry_bootstrap.dart';

/// Telemetry that records calls without printing, for widget tests.
class RecordingTelemetry implements Telemetry {
  final List<String> events = <String>[];
  final List<Map<String, Object>> parameters = <Map<String, Object>>[];
  final List<Object> errors = <Object>[];

  @override
  Future<void> logEvent(
    String name, {
    Map<String, Object?> parameters = const <String, Object?>{},
  }) async {
    events.add(name);
    this.parameters.add(sanitizeParameters(name, parameters));
  }

  @override
  Future<void> recordError(
    Object error,
    StackTrace stack, {
    String? reason,
    bool fatal = false,
  }) async {
    errors.add(error);
  }
}

void main() {
  group('sanitizeParameters', () {
    test('keeps allow-listed identifier values', () {
      final cleaned = sanitizeParameters(
        TelemetryEvent.betaFeedbackSent,
        <String, Object?>{'screen_name': 'home'},
      );

      expect(cleaned, <String, Object>{'screen_name': 'home'});
    });

    test('drops parameters that are not allow-listed', () {
      final cleaned = sanitizeParameters(
        TelemetryEvent.betaFeedbackSent,
        <String, Object?>{
          'screen_name': 'home',
          'task_title': 'Pay my tuition',
          'user_email': 'student@example.com',
        },
      );

      expect(cleaned.keys, <String>['screen_name']);
    });

    test('drops values that look like personal data', () {
      final cleaned = sanitizeParameters(
        TelemetryEvent.betaFeedbackSent,
        <String, Object?>{'screen_name': 'student@example.com'},
      );

      expect(cleaned, isEmpty);
    });

    test('drops free text that is too long to be an identifier', () {
      final cleaned = sanitizeParameters(
        TelemetryEvent.betaFeedbackSent,
        <String, Object?>{'screen_name': 'a' * 40},
      );

      expect(cleaned, isEmpty);
    });

    test('returns nothing for an unknown event', () {
      final cleaned = sanitizeParameters(
        'not_registered',
        <String, Object?>{'screen_name': 'home'},
      );

      expect(cleaned, isEmpty);
    });
  });

  group('taskCountBucket', () {
    test('buckets counts instead of sending exact numbers', () {
      expect(taskCountBucket(0), 'none');
      expect(taskCountBucket(1), 'small');
      expect(taskCountBucket(2), 'small');
      expect(taskCountBucket(3), 'medium');
      expect(taskCountBucket(5), 'medium');
      expect(taskCountBucket(6), 'large');
    });
  });

  group('LocalTelemetry', () {
    test('records an event with sanitized parameters', () async {
      final telemetry = LocalTelemetry(printToConsole: false);

      await telemetry.logEvent(
        TelemetryEvent.betaFeedbackSent,
        parameters: <String, Object?>{
          'screen_name': 'home',
          'task_title': 'secret'
        },
      );

      expect(telemetry.records, hasLength(1));
      expect(telemetry.records.first.name, 'beta_feedback_sent');
      expect(
        telemetry.records.first.parameters,
        <String, Object>{'screen_name': 'home'},
      );
    });

    test('records an error as non-fatal by default', () async {
      final telemetry = LocalTelemetry(printToConsole: false);

      await telemetry.recordError(StateError('boom'), StackTrace.current);

      expect(telemetry.records, hasLength(1));
      expect(telemetry.records.first.isError, isTrue);
      expect(telemetry.records.first.fatal, isFalse);
    });

    test('keeps at most maxRecords entries, newest first', () async {
      final telemetry = LocalTelemetry(printToConsole: false, maxRecords: 2);

      await telemetry.logEvent(
        TelemetryEvent.betaFeedbackSent,
        parameters: <String, Object?>{'screen_name': 'home'},
      );
      await telemetry.logEvent(
        TelemetryEvent.taskAdded,
        parameters: <String, Object?>{'task_count_bucket': 'small'},
      );
      await telemetry.logEvent(
        TelemetryEvent.betaFeedbackSent,
        parameters: <String, Object?>{'screen_name': 'home'},
      );

      expect(telemetry.records, hasLength(2));
      expect(telemetry.records.first.name, 'beta_feedback_sent');
    });
  });

  group('initializeTelemetry', () {
    test('falls back to local telemetry when forced', () async {
      final setup = await initializeTelemetry(forceLocal: true);

      expect(setup.mode, TelemetryMode.local);
      expect(setup.telemetry, isA<LocalTelemetry>());
      expect(setup.isFirebase, isFalse);
    });
  });

  group('DeploymentHomePage', () {
    Future<RecordingTelemetry> pumpHome(WidgetTester tester) async {
      final telemetry = RecordingTelemetry();
      final setup = TelemetrySetup(
        telemetry: telemetry,
        mode: TelemetryMode.local,
        detail: 'test',
      );
      await tester.pumpWidget(DeploymentLabApp(setup: setup));
      await tester.pumpAndSettle();
      return telemetry;
    }

    testWidgets('shows the release identity and monitoring mode',
        (tester) async {
      await pumpHome(tester);

      expect(find.text('Week 14 Beta'), findsOneWidget);
      expect(
        find.text('Release candidate v1.0.0+3 · internal-beta'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('telemetry-mode')), findsOneWidget);
    });

    testWidgets('sends one allow-listed event on beta feedback',
        (tester) async {
      final telemetry = await pumpHome(tester);

      await tester.tap(find.byKey(const Key('send-beta-feedback')));
      await tester.pumpAndSettle();

      expect(telemetry.events, <String>['beta_feedback_sent']);
      expect(telemetry.parameters.first, <String, Object>{
        'screen_name': 'home',
      });
      expect(find.byKey(const Key('feedback-count')), findsOneWidget);
    });

    testWidgets('records a non-fatal error on the test error action',
        (tester) async {
      final telemetry = await pumpHome(tester);

      final button = find.byKey(const Key('trigger-test-error'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(telemetry.errors, hasLength(1));
      expect(telemetry.errors.first, isA<StateError>());
    });
  });
}
