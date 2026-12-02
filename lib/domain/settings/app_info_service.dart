import 'app_info.dart';

/// Reads the app's name and version.
///
/// A fake now; prompt D supplies the platform implementation behind this same
/// interface (`package_info_plus`), so no screen or test changes.
abstract interface class AppInfoService {
  /// Loads the app identity.
  Future<AppInfo> load();
}
