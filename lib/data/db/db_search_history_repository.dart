import 'dart:convert';

import 'package:drift/drift.dart';

import '../../domain/models/models.dart';
import '../../domain/repositories/repository_exception.dart';
import '../../domain/repositories/search_history_repository.dart';
import 'app_database.dart';

/// The SQLite implementation of [SearchHistoryRepository].
///
/// Re-running the same query does not add a duplicate row: the existing entries
/// with the same display title are replaced, exactly like the fake, so "Recent"
/// keeps one row per search and its newest timestamp.
class DbSearchHistoryRepository implements SearchHistoryRepository {
  DbSearchHistoryRepository(this._db);

  final AppDatabase _db;

  @override
  Stream<List<SearchHistoryEntry>> watchRecent({int limit = 10}) {
    return _db
        .customSelect(
          'SELECT 1 AS one',
          readsFrom: <ResultSetImplementation<dynamic, dynamic>>{
            _db.searchHistory,
          },
        )
        .watch()
        .asyncMap<List<SearchHistoryEntry>>(
          (List<QueryRow> _) => _recent(limit),
        );
  }

  @override
  Future<SearchHistoryEntry> add(SearchHistoryEntry entry) async {
    try {
      return await _db.transaction<SearchHistoryEntry>(() async {
        final List<SearchHistoryRow> existing = await _db
            .select(_db.searchHistory)
            .get();
        final List<String> duplicates = <String>[
          for (final SearchHistoryRow row in existing)
            if (_toEntry(row).query.displayTitle == entry.query.displayTitle)
              row.id,
        ];
        if (duplicates.isNotEmpty) {
          await (_db.delete(
            _db.searchHistory,
          )..where((SearchHistory t) => t.id.isIn(duplicates))).go();
        }
        await _db
            .into(_db.searchHistory)
            .insert(
              SearchHistoryCompanion.insert(
                id: entry.id,
                niches: jsonEncode(entry.query.niches),
                locations: jsonEncode(entry.query.locations),
                sources: Value<String>(
                  jsonEncode(<String>[
                    for (final LeadSource source in entry.query.sources)
                      source.name,
                  ]),
                ),
                radiusKm: Value<double>(entry.query.radiusKm),
                country: Value<String>(entry.query.country),
                leadCount: Value<int>(entry.resultCount),
                createdAt: entry.searchedAt.millisecondsSinceEpoch,
              ),
            );
        return entry;
      });
    } catch (error) {
      throw RepositoryException(RepositoryException.writeMessage, cause: error);
    }
  }

  @override
  Future<void> clear() async {
    try {
      await _db.delete(_db.searchHistory).go();
    } catch (error) {
      throw RepositoryException(RepositoryException.writeMessage, cause: error);
    }
  }

  Future<List<SearchHistoryEntry>> _recent(int limit) async {
    try {
      final List<SearchHistoryRow> rows =
          await (_db.select(_db.searchHistory)
                ..orderBy(<OrderClauseGenerator<$SearchHistoryTable>>[
                  (SearchHistory t) => OrderingTerm.desc(t.createdAt),
                ]))
              .get();
      return List<SearchHistoryEntry>.unmodifiable(
        rows.take(limit).map(_toEntry),
      );
    } catch (error) {
      throw RepositoryException(RepositoryException.readMessage, cause: error);
    }
  }

  SearchHistoryEntry _toEntry(SearchHistoryRow row) {
    return SearchHistoryEntry(
      id: row.id,
      query: SearchQuery(
        niches: _strings(row.niches),
        locations: _strings(row.locations),
        sources: <LeadSource>{
          for (final String name in _strings(row.sources))
            LeadSource.values.firstWhere(
              (LeadSource source) => source.name == name,
              orElse: () => LeadSource.maps,
            ),
        },
        radiusKm: row.radiusKm,
        country: row.country,
      ),
      resultCount: row.leadCount,
      searchedAt: DateTime.fromMillisecondsSinceEpoch(row.createdAt),
    );
  }

  static List<String> _strings(String encoded) {
    if (encoded.isEmpty) {
      return const <String>[];
    }
    final Object? decoded = jsonDecode(encoded);
    if (decoded is! List<Object?>) {
      return const <String>[];
    }
    return <String>[
      for (final Object? value in decoded)
        if (value is String) value,
    ];
  }
}
