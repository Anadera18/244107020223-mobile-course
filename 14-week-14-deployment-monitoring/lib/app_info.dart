/// Release identity of this build.
///
/// Kept in one place so the README, the release notes, and the monitoring
/// dashboard all talk about the same version. `pubspec.yaml` is the source of
/// truth; these constants must match it.
library;

/// Application version from `pubspec.yaml` (`version: 1.0.0+3`).
const String appVersion = '1.0.0';

/// Build number from `pubspec.yaml`.
const String appBuildNumber = '3';

/// Human readable version and build, e.g. `1.0.0+3`.
const String appVersionWithBuild = '$appVersion+$appBuildNumber';

/// Release channel this build belongs to.
const String releaseChannel = 'internal-beta';
