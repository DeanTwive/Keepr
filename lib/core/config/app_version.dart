/// Single Dart source of truth for the keepr app version (SemVer + build).
///
/// Kept in sync with `pubspec.yaml` (`version: 0.5.0+5`) and enforced by
/// `test/core/app_version_test.dart`.
abstract final class AppVersion {
  static const String appName = 'keepr';
  static const String version = '0.5.0';
  static const int buildNumber = 5;

  /// Matches `pubspec.yaml` `version:` format (`major.minor.patch+build`).
  static const String fullVersion = '$version+$buildNumber';

  /// Calm, human-readable version label for Settings and About views.
  static const String displayLabel = 'v$version (Build $buildNumber)';
}
