import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/models.dart';
import '../../domain/saved/saved_query_engine.dart';
import 'app_database.dart';
import 'db_lead_repository.dart';

/// **Debug only.** Replaces the whole database with a scenario, in one
/// transaction.
///
/// The design gallery's saved presets (0, 5, 45, 50, 128, 1000 leads and the
/// list presets) go through this, so every Free/Pro limit state is one tap away
/// against the real store. Ids are kept exactly as the generators produce them,
/// which matters: a lead's `listIds` are real foreign keys.
///
/// The gallery is registered only when `kDebugMode` is true, and
/// `debugToolsEnabledProvider` gates the controls, so a release build has no way
/// to reach this class.
class DatabaseSeeder {
  DatabaseSeeder(this.db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      _repository = DbLeadRepository(db, clock: clock);

  final AppDatabase db;
  final DateTime Function() _clock;
  final DbLeadRepository _repository;

  /// Wipes saved leads, lists and history, then writes [leads] and [lists].
  Future<void> replaceAll({
    required Iterable<Lead> leads,
    required Iterable<LeadList> lists,
    Iterable<SearchHistoryEntry> history = const <SearchHistoryEntry>[],
  }) async {
    await db.transaction<void>(() async {
      await _deleteEverything();
      final int base = _clock().millisecondsSinceEpoch;
      final List<ListRow> rows = <ListRow>[
        for (final (int index, LeadList list) in lists.indexed)
          ListRow(
            id: list.id,
            name: list.name,
            nameKey: SavedQueryEngine.foldText(list.name),
            createdAt: base + index,
          ),
      ];
      if (rows.isNotEmpty) {
        await db.batch((Batch batch) {
          batch.insertAll(db.lists, rows);
        });
      }
      await _repository.writeWithinTransaction(leads);
      if (history.isNotEmpty) {
        await db.batch((Batch batch) {
          for (final SearchHistoryEntry entry in history) {
            batch.insert(
              db.searchHistory,
              SearchHistoryCompanion.insert(
                id: entry.id,
                niches: jsonEncode(entry.query.niches),
                locations: jsonEncode(entry.query.locations),
                leadCount: Value<int>(entry.resultCount),
                createdAt: entry.searchedAt.millisecondsSinceEpoch,
              ),
            );
          }
        });
      }
    });
  }

  /// Empties the database without filling it (the 0-lead preset).
  Future<void> clear() async {
    await db.transaction<void>(() async {
      await _deleteEverything();
    });
  }

  Future<void> _deleteEverything() async {
    await db.delete(db.listMembers).go();
    await db.delete(db.tags).go();
    await db.delete(db.contactPoints).go();
    await db.delete(db.leadSources).go();
    await db.delete(db.socialLinks).go();
    await db.delete(db.leads).go();
    await db.delete(db.lists).go();
    await db.delete(db.searchHistory).go();
  }
}
