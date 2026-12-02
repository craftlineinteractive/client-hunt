import '../../domain/settings/app_info.dart';
import '../../domain/settings/app_info_service.dart';

/// The version this build reports until a platform package supplies it.
///
/// Prompt D replaces this with `package_info_plus`; the values match
/// `pubspec.yaml` (`version: 1.0.0+1`), so the Settings row is correct today.
class FakeAppInfoService implements AppInfoService {
  FakeAppInfoService({
    this.info = const AppInfo(
      name: 'ClientHunt',
      versionName: '1.0.0',
      buildNumber: '1',
    ),
    this.latency = Duration.zero,
  });

  /// What [load] returns.
  final AppInfo info;

  /// Simulated platform latency.
  final Duration latency;

  @override
  Future<AppInfo> load() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return info;
  }
}
