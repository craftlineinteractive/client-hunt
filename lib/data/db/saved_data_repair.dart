import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import 'app_database.dart';

/// Recovery for a store that will not open.
///
/// Two actions, both calm and both reversible in the sense that nothing is
/// deleted without the dialog's confirmation:
///
/// * [retry] throws the database handle away and opens a new one — the fix when
///   the failure was transient (a locked file, a full disk that has since
///   cleared);
/// * [reset] closes the handle and deletes the database file, its write-ahead
///   log and its shared-memory file, then opens a fresh empty one. Saved leads
///   and recent searches go with it, which is why the caller confirms first.
class SavedDataRepair {
  const SavedDataRepair(this._ref);

  final WidgetRef _ref;

  /// Reopens the database without touching its contents.
  Future<void> retry() async {
    _closeQuietly();
    _ref.invalidate(appDatabaseProvider);
    // The invalidated provider is rebuilt by the next read, so the fresh handle
    // exists before the screen resubscribes.
    _ref.read(appDatabaseProvider);
  }

  /// Deletes the database files and opens an empty database.
  Future<void> reset() async {
    _closeQuietly();
    final String path = await appDatabasePath();
    for (final String suffix in const <String>['', '-wal', '-shm']) {
      final File file = File('$path$suffix');
      if (await file.exists()) {
        try {
          await file.delete();
        } on FileSystemException {
          // Another handle may still hold it; the reopen below reports the
          // failure through the same error state, so nothing is swallowed
          // silently.
        }
      }
    }
    _ref.invalidate(appDatabaseProvider);
    _ref.read(appDatabaseProvider);
  }

  void _closeQuietly() {
    try {
      final AppDatabase db = _ref.read(appDatabaseProvider);
      unawaited(db.close());
    } catch (_) {
      // A database that failed to open may also fail to close; the reset still
      // needs to delete the file.
    }
  }
}
