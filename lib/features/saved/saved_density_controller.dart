import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/prefs/key_value_store.dart';
import 'saved_state.dart';

/// Remembers the Saved list's card density across restarts.
///
/// A plain preference, so it lives in key-value storage next to the other
/// settings rather than in the database. Unknown or missing values read as
/// [SavedDensity.comfortable].
class SavedDensityController extends Notifier<SavedDensity> {
  /// The storage key; part of the persisted surface, do not rename casually.
  static const String key = 'saved.density';

  @override
  SavedDensity build() {
    final KeyValueStore? store = ref.watch(preferencesStoreProvider);
    return _decode(store?.getString(key));
  }

  /// Applies [density] and stores it.
  void set(SavedDensity density) {
    if (state == density) {
      return;
    }
    state = density;
    final KeyValueStore? store = ref.read(preferencesStoreProvider);
    if (store != null) {
      unawaited(store.setString(key, density.name));
    }
  }

  static SavedDensity _decode(String? raw) => raw == SavedDensity.compact.name
      ? SavedDensity.compact
      : SavedDensity.comfortable;
}

/// The live density, and the only writer of the stored value.
final NotifierProvider<SavedDensityController, SavedDensity>
savedDensityProvider = NotifierProvider<SavedDensityController, SavedDensity>(
  SavedDensityController.new,
);
