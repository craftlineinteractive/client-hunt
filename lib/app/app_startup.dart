import 'dart:async';

import '../data/prefs/key_value_store.dart';
import '../data/prefs/persistent_settings_repository.dart';
import '../data/prefs/preferences_store.dart';
import '../data/prefs/settings_codec.dart';
import '../domain/models/models.dart';

/// What must be known before the first frame, loaded once in `main`.
///
/// **Cold-start rule (C2):** only three small reads happen before `runApp` —
/// settings, the subscription cache and the quota date key — each bounded by
/// [timeout]. The database is **not** opened here; it stays lazy and opens on
/// first use. A slow or broken preferences store falls back to defaults, and the
/// load keeps running in the background so the app corrects itself when it
/// finishes.
class AppStartup {
  AppStartup._(this.store, this.settings);

  /// The preferences store, or null when the platform store could not be made.
  final KeyValueStore? store;

  /// Settings as known at startup: the stored value, or the defaults.
  final AppSettings settings;

  /// Loads the startup state.
  ///
  /// Never throws: any failure is the defaults path.
  static Future<AppStartup> load({
    Duration timeout = const Duration(seconds: 2),
    KeyValueStore? storeOverride,
    bool startBackgroundLoad = true,
  }) async {
    if (storeOverride != null) {
      return AppStartup._(storeOverride, SettingsCodec.decode(storeOverride));
    }

    PreferencesStore store;
    try {
      store = PreferencesStore();
    } catch (_) {
      return AppStartup._(null, AppSettings.defaults);
    }

    // Wait only as long as the budget allows; the load itself is not cancelled.
    await waitFor(store.ready, timeout);

    if (startBackgroundLoad && !store.isLoaded) {
      unawaited(store.ready);
    }
    return AppStartup._(store, SettingsCodec.decode(store));
  }

  /// Waits for [ready], but never longer than [timeout].
  ///
  /// Returns true when it finished in time. A false answer is not an error: the
  /// caller goes on with defaults while the work continues in the background.
  static Future<bool> waitFor(Future<void> ready, Duration timeout) async {
    try {
      await ready.timeout(timeout);
      return true;
    } on TimeoutException {
      return false;
    } catch (_) {
      // A broken store is the defaults path, not a crash.
      return false;
    }
  }

  /// The settings repository the app should use, wired for a late load.
  PersistentSettingsRepository? buildSettingsRepository() {
    final KeyValueStore? keyValue = store;
    if (keyValue == null) {
      return null;
    }
    final PersistentSettingsRepository repository =
        PersistentSettingsRepository(keyValue, initial: settings);
    if (keyValue is PreferencesStore && !keyValue.isLoaded) {
      repository.refreshWhenReady(keyValue.ready);
    }
    return repository;
  }
}
