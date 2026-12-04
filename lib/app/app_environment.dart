import 'dart:io';

import 'package:flutter/foundation.dart';

/// Which implementation of the storage interfaces the app uses.
enum StoreBackend {
  /// The on-device SQLite database.
  database,

  /// The in-memory fake, seeded with the demo store.
  fake,
}

/// **The one place the fake and the real store are chosen between.**
///
/// * release builds always use the database;
/// * debug builds use the database too, so the thing being tested is the thing
///   that ships;
/// * tests get the fake by default — `flutter test` sets `FLUTTER_TEST` — and a
///   test that wants the database overrides `appDatabaseProvider` or the
///   repository provider explicitly.
///
/// Nothing else in the app asks which backend is in use: screens depend on the
/// interfaces, and `AppEnvironment` is only read by `providers.dart`.
@immutable
class AppEnvironment {
  const AppEnvironment({required this.backend});

  /// The fake store, for tests.
  const AppEnvironment.fake() : backend = StoreBackend.fake;

  /// The database, whatever the build.
  const AppEnvironment.database() : backend = StoreBackend.database;

  /// The backend this build should use.
  factory AppEnvironment.forBuild() {
    if (kReleaseMode) {
      return const AppEnvironment.database();
    }
    final bool isTest = Platform.environment['FLUTTER_TEST'] == 'true';
    return isTest
        ? const AppEnvironment.fake()
        : const AppEnvironment.database();
  }

  /// The chosen backend.
  final StoreBackend backend;

  /// True when the real store should be used.
  bool get usesDatabase => backend == StoreBackend.database;

  @override
  String toString() => 'AppEnvironment(${backend.name})';
}
