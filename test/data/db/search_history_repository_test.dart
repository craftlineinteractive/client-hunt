import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/db_search_history_repository.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late DbSearchHistoryRepository history;

  setUp(() {
    db = AppDatabase.memory();
    history = DbSearchHistoryRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  SearchHistoryEntry entry(
    String id,
    String niche,
    DateTime at, {
    int count = 42,
  }) {
    return SearchHistoryEntry(
      id: id,
      query: SearchQuery(
        niches: <String>[niche],
        locations: const <String>['Ahmedabad'],
        radiusKm: 30,
      ),
      resultCount: count,
      searchedAt: at,
    );
  }

  test('stores an entry and reads it back with every field', () async {
    final DateTime at = DateTime(2026, 11, 26, 9);
    await history.add(entry('h1', 'Dentists', at));

    final List<SearchHistoryEntry> recent = await history.watchRecent().first;
    expect(recent, hasLength(1));
    expect(recent.first.id, 'h1');
    expect(recent.first.query.niches, <String>['Dentists']);
    expect(recent.first.query.locations, <String>['Ahmedabad']);
    expect(recent.first.query.radiusKm, 30);
    expect(recent.first.resultCount, 42);
    expect(recent.first.searchedAt, at);
  });

  test(
    're-running a query replaces its row instead of duplicating it',
    () async {
      await history.add(entry('h1', 'Dentists', DateTime(2026, 11, 20)));
      await history.add(entry('h2', 'Cafes', DateTime(2026, 11, 21)));
      await history.add(
        entry('h3', 'Dentists', DateTime(2026, 11, 25), count: 50),
      );

      final List<SearchHistoryEntry> recent = await history.watchRecent().first;
      expect(recent, hasLength(2));
      expect(recent.first.id, 'h3');
      expect(recent.first.resultCount, 50);
      expect(recent.last.id, 'h2');
    },
  );

  test('is newest first and respects the limit', () async {
    await history.add(entry('h1', 'A', DateTime(2026, 11, 20)));
    await history.add(entry('h2', 'B', DateTime(2026, 11, 21)));
    await history.add(entry('h3', 'C', DateTime(2026, 11, 22)));

    final List<SearchHistoryEntry> recent = await history
        .watchRecent(limit: 2)
        .first;
    expect(
      <String>[for (final SearchHistoryEntry e in recent) e.id],
      <String>['h3', 'h2'],
    );
  });

  test('clear empties the store', () async {
    await history.add(entry('h1', 'A', DateTime(2026, 11, 20)));
    await history.clear();
    expect(await history.watchRecent().first, isEmpty);
  });

  test('the recent stream re-emits after a write', () async {
    final Future<List<List<SearchHistoryEntry>>> emissions = history
        .watchRecent()
        .take(2)
        .toList();
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await history.add(entry('h1', 'A', DateTime(2026, 11, 20)));

    final List<List<SearchHistoryEntry>> seen = await emissions.timeout(
      const Duration(seconds: 10),
    );
    expect(seen.first, isEmpty);
    expect(seen.last, hasLength(1));
  });
}
