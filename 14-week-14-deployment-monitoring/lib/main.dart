import 'package:flutter/material.dart';

import 'app_info.dart';
import 'monitoring/telemetry.dart';
import 'monitoring/telemetry_bootstrap.dart';
import 'performance_lab_page.dart';
import 'task_page.dart';
import 'task_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Monitoring is initialised before the first frame so a crash during
  // startup is already covered by the error handlers.
  final setup = await initializeTelemetry();

  runApp(DeploymentLabApp(setup: setup));
}

/// Week 14 deployment and monitoring lab.
///
/// The Week 13 feature set (task feature + performance lab) with a beta
/// release layer on top: build identity, a monitoring backend, a feedback
/// action that logs one allow-listed event, and a deliberately triggerable
/// non-fatal error so error reporting can be verified on a test build.
class DeploymentLabApp extends StatelessWidget {
  const DeploymentLabApp({super.key, required this.setup});

  final TelemetrySetup setup;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Week 14 Beta',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B4D8F)),
        useMaterial3: true,
      ),
      home: DeploymentHomePage(setup: setup),
    );
  }
}

class DeploymentHomePage extends StatefulWidget {
  const DeploymentHomePage({super.key, required this.setup});

  final TelemetrySetup setup;

  @override
  State<DeploymentHomePage> createState() => _DeploymentHomePageState();
}

class _DeploymentHomePageState extends State<DeploymentHomePage> {
  int _feedbackSent = 0;
  String? _lastAction;

  Telemetry get _telemetry => widget.setup.telemetry;

  Future<void> _sendBetaFeedback() async {
    await _telemetry.logEvent(
      TelemetryEvent.betaFeedbackSent,
      parameters: <String, Object?>{'screen_name': 'home'},
    );
    if (!mounted) return;
    setState(() {
      _feedbackSent++;
      _lastAction = 'beta_feedback_sent sent';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        key: Key('feedback-snackbar'),
        content: Text('Beta feedback event recorded. Thank you!'),
      ),
    );
  }

  Future<void> _triggerTestError() async {
    // A controlled, non-sensitive error. No user data is attached, and it is
    // recorded as non-fatal so it shows up as an issue rather than a crash.
    final error = StateError('Synthetic beta test error');
    await _telemetry.recordError(
      error,
      StackTrace.current,
      reason: 'manual beta verification',
    );
    if (!mounted) return;
    setState(() {
      _lastAction = 'synthetic non-fatal error recorded';
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        key: Key('error-snackbar'),
        content: Text('Synthetic non-fatal error recorded.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Week 14 Beta'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _ReleaseHeader(),
          const SizedBox(height: 12),
          _TelemetryModeCard(setup: widget.setup),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              key: const Key('open-task-feature'),
              leading: const CircleAvatar(child: Icon(Icons.checklist_rounded)),
              title: const Text('Task feature'),
              subtitle: const Text('Add tasks, validation, fake repository'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TaskPage(
                    repository: InMemoryTaskRepository(),
                    telemetry: _telemetry,
                  ),
                ),
              ),
            ),
          ),
          Card(
            child: ListTile(
              key: const Key('open-performance-lab'),
              leading: const CircleAvatar(child: Icon(Icons.speed_rounded)),
              title: const Text('Performance lab'),
              subtitle: const Text('Carried over from Week 11'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PerformanceLabPage(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Beta feedback',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Sends one allow-listed event: beta_feedback_sent '
                    'with screen_name = home. No form content, email, or '
                    'identifier is attached.',
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          key: const Key('send-beta-feedback'),
                          onPressed: _sendBetaFeedback,
                          icon: const Icon(Icons.feedback_outlined),
                          label: const Text('Send beta feedback'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    key: const Key('trigger-test-error'),
                    onPressed: _triggerTestError,
                    icon: const Icon(Icons.bug_report_outlined),
                    label: const Text('Trigger test error (non-fatal)'),
                  ),
                  if (_lastAction != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      _lastAction!,
                      key: const Key('last-action'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (_feedbackSent > 0)
                    Text(
                      'Feedback events this session: $_feedbackSent',
                      key: const Key('feedback-count'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _TelemetryActivity(telemetry: _telemetry),
        ],
      ),
    );
  }
}

class _ReleaseHeader extends StatelessWidget {
  const _ReleaseHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Deployment & Monitoring',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text('Release candidate v$appVersionWithBuild · $releaseChannel'),
        ],
      ),
    );
  }
}

class _TelemetryModeCard extends StatelessWidget {
  const _TelemetryModeCard({required this.setup});

  final TelemetrySetup setup;

  @override
  Widget build(BuildContext context) {
    final isFirebase = setup.isFirebase;
    final color = isFirebase
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.tertiary;
    return Card(
      child: ListTile(
        key: const Key('telemetry-mode'),
        leading: Icon(
          isFirebase ? Icons.cloud_done_outlined : Icons.phone_android_outlined,
          color: color,
        ),
        title: Text(isFirebase ? 'Monitoring: Firebase' : 'Monitoring: local'),
        subtitle: Text(setup.detail),
      ),
    );
  }
}

/// Shows the events and errors this session has recorded.
///
/// With Firebase the same calls go to Analytics and Crashlytics; this list is
/// what makes the behaviour visible on a test device without opening a
/// dashboard.
class _TelemetryActivity extends StatelessWidget {
  const _TelemetryActivity({required this.telemetry});

  final Telemetry telemetry;

  @override
  Widget build(BuildContext context) {
    final records = telemetry is LocalTelemetry
        ? (telemetry as LocalTelemetry).records
        : const <TelemetryRecord>[];

    return Card(
      key: const Key('telemetry-activity'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Session telemetry',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '${records.length} record(s) captured on this device',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            if (records.isEmpty)
              const Text('No events yet. Send beta feedback to add one.')
            else
              ...records.take(5).map(
                    (record) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        record.isError
                            ? 'error · fatal=${record.fatal} · '
                                '${record.error.runtimeType}'
                            : '${record.name} · ${record.parameters}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
