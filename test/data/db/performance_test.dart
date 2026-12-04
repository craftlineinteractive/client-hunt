import 'dart:async';
import 'dart:io';

import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/database_seeder.dart';
import 'package:clienthunt/data/db/db_lead_repository.dart';
import 'package:clienthunt/data/fake/dummy_data.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/repositories.dart';
import 'package:clienthunt/domain/saved/saved.dart';
import 'package:drift/drift.dart' show QueryRow, driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

/// Host measurements for prompt C1 task 8.
///
/// Skipped in the normal suite because seeding 10,000 leads takes a while; run it
/// with the define below and the numbers print as a table:
///
/// ```sh
/// flutter test --dart-define=PERF_TEST=true test/data/db/performance_test.dart
/// ```
const bool _runPerf = bool.fromEnvironment('PERF_TEST');

void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);

  group(
    'saved query performance',
    () {
      test(
        '1000 leads: first and re-emission',
        () async {
          await _measure(leads: 1000, clock: now);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );

      test(
        '10000 leads: first and re-emission',
        () async {
          await _measure(leads: 10000, clock: now);
        },
        timeout: const Timeout(Duration(minutes: 10)),
      );

      test(
        '10000 leads: query plans for the slowest reads',
        () async {
          await _plans(clock: now);
        },
        timeout: const Timeout(Duration(minutes: 5)),
      );

      test(
        '10000 leads: bulk tags, delete all and file size',
        () async {
          await _measureWrites(clock: now);
        },
        timeout: const Timeout(Duration(minutes: 10)),
      );
    },
    skip: _runPerf ? false : 'Run with --dart-define=PERF_TEST=true',
  );
}

Future<void> _measure({required int leads, required DateTime clock}) async {
  final AppDatabase db = AppDatabase.memory();
  final List<Lead> saved = DummyData.largeSaved(now: clock, count: leads);
  final Stopwatch seed = Stopwatch()..start();
  await DatabaseSeeder(
    db,
    clock: () => clock,
  ).replaceAll(leads: saved, lists: DummyData.largeSavedLists());
  seed.stop();
  final DbLeadRepository repository = DbLeadRepository(db, clock: () => clock);

  final Map<String, SavedQuery> queries = <String, SavedQuery>{
    'no filter': const SavedQuery(),
    'text': const SavedQuery(text: 'dental'),
    'tag': const SavedQuery(tags: <String>{'Hot lead'}),
    'list + status': const SavedQuery(
      listId: 'list-dentists',
      status: LeadStatus.contacted,
    ),
  };

  final List<String> lines = <String>[
    'leads=$leads seed=${seed.elapsedMilliseconds}ms',
  ];
  // ignore: avoid_print
  print('[perf] seeded $leads leads in ${seed.elapsedMilliseconds}ms');
  for (final MapEntry<String, SavedQuery> entry in queries.entries) {
    final Stopwatch first = Stopwatch()..start();
    final SavedSnapshot firstSnapshot = await repository
        .watchSaved(entry.value)
        .first;
    first.stop();
    // A lead that is visible under this query, so the write really changes the
    // snapshot (a note edit on a hidden lead is correctly deduplicated).
    final String targetId = firstSnapshot.leads.first.id;

    // Subscribe, wait for the first snapshot, then time the write until the
    // snapshot that reflects it.
    final List<SavedSnapshot> seen = <SavedSnapshot>[];
    final StreamSubscription<SavedSnapshot> subscription = repository
        .watchSaved(entry.value)
        .listen(seen.add, onError: (Object _) {});
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final Stopwatch re = Stopwatch()..start();
    await repository.updateLead(
      targetId,
      LeadUpdate(note: 'perf ${DateTime.now().microsecondsSinceEpoch}'),
    );
    while (seen.length < 2 && re.elapsedMilliseconds < 5000) {
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    re.stop();
    final bool emitted = seen.length >= 2;
    if (!emitted) {
      lines.add('  ${entry.key.padRight(14)} NO RE-EMISSION in 5s');
      continue;
    }

    // The subscription is left open: cancelling a stream mid-read is what the
    // widget test harness flags, and the database closes at the end anyway.
    unawaited(subscription.cancel());
    lines.add(
      '  ${entry.key.padRight(14)} first=${first.elapsedMilliseconds}ms '
      're=${re.elapsedMilliseconds}ms',
    );
  }

  // ignore: avoid_print
  print('\n[perf] ${lines.join('\n')}');
  await db.close();
}

/// The three slowest reads at 10,000 leads, as SQLite plans them.
Future<void> _plans({required DateTime clock}) async {
  final AppDatabase db = AppDatabase.memory();
  await DatabaseSeeder(db, clock: () => clock).replaceAll(
    leads: DummyData.largeSaved(now: clock, count: 10000),
    lists: DummyData.largeSavedLists(),
  );

  const String recent =
      'ORDER BY leads.saved_at IS NULL, leads.saved_at DESC, '
      'leads.name_fold ASC, leads.id ASC';
  const List<String> statements = <String>[
    'SELECT leads.id FROM leads WHERE 1 = 1 $recent',
    "SELECT leads.id FROM leads WHERE (leads.search_text LIKE '%dental%' "
        "ESCAPE '\\') $recent",
    'SELECT leads.id FROM leads WHERE EXISTS (SELECT 1 FROM tags g '
        'WHERE g.lead_id = leads.id AND g.tag_key IN (\'hot lead\')) $recent',
  ];
  for (final String sql in statements) {
    final List<QueryRow> rows = await db
        .customSelect('EXPLAIN QUERY PLAN $sql')
        .get();
    final String plan = rows
        .map((QueryRow row) => row.read<String>('detail'))
        .join(' | ');
    // ignore: avoid_print
    print('[plan] $plan');
  }
  await db.close();
}

Future<void> _measureWrites({required DateTime clock}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final Directory dir = await Directory.systemTemp.createTemp(
    'clienthunt_perf',
  );
  final File file = File('${dir.path}/clienthunt.sqlite');
  final AppDatabase db = AppDatabase.file(file);
  final List<Lead> saved = DummyData.largeSaved(now: clock, count: 10000);
  await DatabaseSeeder(
    db,
    clock: () => clock,
  ).replaceAll(leads: saved, lists: DummyData.largeSavedLists());
  final DbLeadRepository repository = DbLeadRepository(db, clock: () => clock);

  final List<String> ids = <String>[
    for (final Lead lead in saved.take(500)) lead.id,
  ];
  final Stopwatch tags = Stopwatch()..start();
  final BulkResult result = await repository.addTags(ids, <String>['Perf tag']);
  tags.stop();

  final Stopwatch delete = Stopwatch()..start();
  final int deleted = await repository.deleteAllSaved();
  delete.stop();

  await db.close();
  final int bytes = await file.length();

  // ignore: avoid_print
  print(
    '\n[perf] 10000 leads: addTags(500)=${tags.elapsedMilliseconds}ms '
    'changed=${result.changed} deleted=$deleted '
    'deleteAllSaved=${delete.elapsedMilliseconds}ms '
    'file=${(bytes / (1024 * 1024)).toStringAsFixed(2)}MB',
  );
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = false;
  await dir.delete(recursive: true);
}
