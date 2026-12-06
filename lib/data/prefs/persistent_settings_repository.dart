import 'dart:async';

import '../../domain/models/models.dart';
import '../../domain/repositories/settings_repository.dart';
import 'key_value_store.dart';
import 'settings_codec.dart';

/// [SettingsRepository] over a [KeyValueStore].
///
/// The first value is available synchronously ([current]), which is what lets
/// the theme and the search defaults be right on the first frame: startup reads
/// the store once, the repository is built from it, and only then does `runApp`
/// happen. If the platform read was slow, [refreshWhenReady] re-reads when it
/// completes and emits, so the screen corrects itself instead of waiting.
class PersistentSettingsRepository implements SettingsRepository {
  PersistentSettingsRepository(this._store, {AppSettings? initial})
    : _value = initial ?? SettingsCodec.decode(_store);

  final KeyValueStore _store;
  final StreamController<AppSettings> _changes =
      StreamController<AppSettings>.broadcast();

  AppSettings _value;

  /// The value available without awaiting anything.
  AppSettings get current => _value;

  /// Re-reads the store when [ready] completes, in case startup timed out.
  ///
  /// Emits only when the value actually changed, so a fast load never causes a
  /// second rebuild.
  void refreshWhenReady(Future<void> ready) {
    unawaited(
      ready.then((_) {
        final AppSettings fresh = SettingsCodec.decode(_store);
        if (fresh != _value) {
          _value = fresh;
          if (!_changes.isClosed) {
            _changes.add(fresh);
          }
        }
      }),
    );
  }

  @override
  Stream<AppSettings> watch() async* {
    yield _value;
    await for (final AppSettings settings in _changes.stream) {
      yield settings;
    }
  }

  @override
  Future<void> update(AppSettings settings) async {
    _value = settings;
    await SettingsCodec.encode(_store, settings);
    if (!_changes.isClosed) {
      _changes.add(settings);
    }
  }

  /// Returns to defaults **and removes the stored keys**, so a later change to
  /// [AppSettings.defaults] is picked up instead of a stale copy.
  ///
  /// The defaults are not written back: an empty store already means "defaults",
  /// and leaving it empty keeps that meaning for future versions.
  @override
  Future<void> reset() async {
    await SettingsCodec.clear(_store);
    _value = AppSettings.defaults;
    if (!_changes.isClosed) {
      _changes.add(_value);
    }
  }

  /// Releases the change stream.
  Future<void> dispose() => _changes.close();
}
