// Proves whether the SQLite build the app actually links supports FTS5 and
// R*Tree, instead of assuming it. Research tool only; not shipped.
//
// Run from the repository root:
//   dart run tools/pack_research/fts_check.dart

import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

void main() {
  final Database db = sqlite3.openInMemory();

  stdout.writeln(
    'sqlite version: ${db.select('SELECT sqlite_version() AS v').first['v']}',
  );

  String check(String label, String sql) {
    try {
      db.execute(sql);
      return '$label: available';
    } catch (e) {
      return '$label: NOT available ($e)';
    }
  }

  stdout.writeln(check('FTS5', 'CREATE VIRTUAL TABLE fts_probe USING fts5(body)'));
  stdout.writeln(
    check(
      'R*Tree',
      'CREATE VIRTUAL TABLE rtree_probe USING rtree(id, min_lat, max_lat, '
          'min_lon, max_lon)',
    ),
  );
  stdout.writeln(
    check('JSON1', "SELECT json_extract('{\"a\":1}', '\$.a') AS a"),
  );

  final List<Row> options = db.select('PRAGMA compile_options');
  final List<String> wanted = <String>[
    for (final Row row in options)
      if ('${row.values.first}'.contains('FTS5') ||
          '${row.values.first}'.contains('RTREE'))
        '${row.values.first}',
  ];
  stdout.writeln(
    'compile options mentioning FTS5/RTREE: '
    '${wanted.isEmpty ? '(none reported)' : wanted.join(', ')}',
  );

  db.close();
}
