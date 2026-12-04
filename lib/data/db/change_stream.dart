import 'dart:async';

import 'package:drift/drift.dart';

import 'app_database.dart';

/// A read that re-runs whenever one of [tables] changes.
///
/// Reads the value once on listen, then once per change notification, and drops
/// a result that equals the previous one — a write that matched no row still
/// notifies SQLite, and listeners should not rebuild for it.
///
/// Cancellation is immediate: the controller closes, an in-flight read is
/// discarded when it returns, and the table-update subscription is cancelled
/// without waiting for that read. That matters because the Saved screen cancels
/// and re-subscribes every time a filter changes.
Stream<T> watchTableChanges<T>(
  AppDatabase db, {
  required Set<TableInfo<Table, dynamic>> tables,
  required Future<T> Function() read,
}) {
  late StreamController<T> controller;
  StreamSubscription<Set<TableUpdate>>? changes;
  T? last;
  bool busy = false;
  bool again = false;

  Future<void> run() async {
    if (busy) {
      again = true;
      return;
    }
    busy = true;
    try {
      final T value = await read();
      if (controller.isClosed) {
        return;
      }
      if (last != null && last == value) {
        return;
      }
      last = value;
      controller.add(value);
    } catch (error) {
      if (!controller.isClosed) {
        controller.addError(error);
      }
    } finally {
      busy = false;
      if (again) {
        again = false;
        unawaited(run());
      }
    }
  }

  controller = StreamController<T>(
    onListen: () {
      changes = db
          .tableUpdates(TableUpdateQuery.onAllTables(tables))
          .listen((Set<TableUpdate> _) => unawaited(run()));
      unawaited(run());
    },
    onCancel: () {
      unawaited(changes?.cancel());
      changes = null;
    },
  );
  return controller.stream;
}
