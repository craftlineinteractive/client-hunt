import 'package:shared_preferences/shared_preferences.dart';

import 'key_value_store.dart';

/// The real [KeyValueStore]: `SharedPreferencesAsync` plus an in-memory mirror.
///
/// `SharedPreferencesAsync` has no cache, which is what we want for writes (it
/// always writes the platform truth) but not for the synchronous reads the
/// provider graph needs before the first frame. So this class loads every value
/// once, keeps the mirror current after each write, and never reads the platform
/// synchronously.
///
/// [ready] completes even when the platform call fails: a device with a broken
/// preferences store still starts, on defaults.
class PreferencesStore implements KeyValueStore {
  PreferencesStore._(this._prefs);

  /// Creates the store and starts loading it.
  ///
  /// The load runs immediately; callers await [ready] with their own timeout and
  /// may keep going without it.
  factory PreferencesStore() => PreferencesStore._(SharedPreferencesAsync());

  final SharedPreferencesAsync _prefs;
  final Map<String, Object> _values = <String, Object>{};

  bool _loaded = false;

  /// True once [ready] has completed (successfully or not).
  bool get isLoaded => _loaded;

  /// Completes when the first read finishes, or fails silently.
  late final Future<void> ready = _load();

  Future<void> _load() async {
    try {
      final Map<String, Object?> stored = await _prefs.getAll();
      for (final MapEntry<String, Object?> entry in stored.entries) {
        final Object? value = entry.value;
        if (value != null) {
          _values[entry.key] = value;
        }
      }
    } catch (_) {
      // Defaults win; the app is usable without preferences.
    } finally {
      _loaded = true;
    }
  }

  @override
  Set<String> get keys => Set<String>.unmodifiable(_values.keys);

  @override
  String? getString(String key) {
    final Object? value = _values[key];
    return value is String ? value : null;
  }

  @override
  int? getInt(String key) {
    final Object? value = _values[key];
    return value is int ? value : null;
  }

  @override
  bool? getBool(String key) {
    final Object? value = _values[key];
    return value is bool ? value : null;
  }

  @override
  Future<void> setString(String key, String value) async {
    _values[key] = value;
    await _write(() => _prefs.setString(key, value));
  }

  @override
  Future<void> setInt(String key, int value) async {
    _values[key] = value;
    await _write(() => _prefs.setInt(key, value));
  }

  @override
  Future<void> setBool(String key, bool value) async {
    _values[key] = value;
    await _write(() => _prefs.setBool(key, value));
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
    await _write(() => _prefs.remove(key));
  }

  /// The platform write is fire-and-forget from the UI's point of view: the
  /// mirror already holds the new value, and a failed write must not throw into
  /// a settings tap.
  Future<void> _write(Future<void> Function() write) async {
    try {
      await write();
    } catch (_) {
      // Keep the in-memory value: the session stays consistent, the next launch
      // falls back to whatever the platform did store.
    }
  }
}
