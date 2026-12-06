/// A tiny key/value store with synchronous reads and asynchronous writes.
///
/// The app needs three small, independent pieces of state before the first
/// frame (settings, the subscription cache and the daily quota). They are not
/// relational and must not open the database, so they live in platform
/// preferences behind this interface. Reads are synchronous because they come
/// from a mirror loaded once at startup; writes go to the platform and are
/// reflected in the mirror immediately.
///
/// `MemoryKeyValueStore` is the test double; `PreferencesStore` is the real one.
abstract interface class KeyValueStore {
  /// Every key currently stored.
  Set<String> get keys;

  /// The string at [key], or null.
  String? getString(String key);

  /// The int at [key], or null when absent or stored as another type.
  int? getInt(String key);

  /// The bool at [key], or null when absent or stored as another type.
  bool? getBool(String key);

  /// Writes [value] and mirrors it.
  Future<void> setString(String key, String value);

  /// Writes [value] and mirrors it.
  Future<void> setInt(String key, int value);

  /// Writes [value] and mirrors it.
  Future<void> setBool(String key, bool value);

  /// Removes [key] if present.
  Future<void> remove(String key);
}

/// Convenience for removing a set of keys (a reset).
extension KeyValueStoreBatch on KeyValueStore {
  /// Removes every key in [keys], in order.
  Future<void> removeAll(Iterable<String> keys) async {
    for (final String key in keys) {
      await remove(key);
    }
  }
}

/// A store held entirely in memory.
///
/// Used by tests and by any build where the platform store cannot be created.
/// It behaves like the real store for the app's purposes: same synchronous
/// reads, same immediate mirror of writes.
class MemoryKeyValueStore implements KeyValueStore {
  MemoryKeyValueStore([Map<String, Object>? initial])
    : _values = <String, Object>{...?initial};

  final Map<String, Object> _values;

  /// Every write, in order, so a test can assert what was persisted.
  final List<String> writes = <String>[];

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
    writes.add(key);
  }

  @override
  Future<void> setInt(String key, int value) async {
    _values[key] = value;
    writes.add(key);
  }

  @override
  Future<void> setBool(String key, bool value) async {
    _values[key] = value;
    writes.add(key);
  }

  @override
  Future<void> remove(String key) async {
    _values.remove(key);
    writes.add(key);
  }

  /// The raw value at [key], for corrupt-value tests.
  Object? raw(String key) => _values[key];
}
