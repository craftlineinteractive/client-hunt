import 'package:flutter/foundation.dart';

/// The app's own identity, as the Settings screen shows it.
///
/// Kept as a plain value so tests can pin a version and no screen hardcodes one.
/// A platform package supplies it later; prompt D's `package_info_plus` swap
/// implements [AppInfoService] without touching the UI.
@immutable
class AppInfo {
  const AppInfo({
    required this.name,
    required this.versionName,
    required this.buildNumber,
  });

  /// Display name ("ClientHunt").
  final String name;

  /// Marketing version ("1.0.0").
  final String versionName;

  /// Store build number ("1").
  final String buildNumber;

  /// "1.0.0 (1)" — the row value and the licenses page version.
  String get displayVersion => '$versionName ($buildNumber)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppInfo &&
          other.name == name &&
          other.versionName == versionName &&
          other.buildNumber == buildNumber;

  @override
  int get hashCode => Object.hash(name, versionName, buildNumber);

  @override
  String toString() => 'AppInfo($name $displayVersion)';
}
