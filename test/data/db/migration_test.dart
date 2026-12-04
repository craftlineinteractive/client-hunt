import 'dart:io';

import 'package:clienthunt/data/db/app_database.dart';
import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// The schema and migration harness.
///
/// The procedure for adding a migration is in `app_database.dart`
/// ([DbMigration]) and mockups README section 15.4. These tests are the part
/// that must stay green for every future version:
///
/// * v1 to v1 is a no-op (the empty migration list);
/// * a v1 file survives close/open with its rows and its `user_version`;
/// * the selection rule picks exactly the steps between two versions.
void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('clienthunt_migration_');
  });

  tearDown(() async {
    if (dir.existsSync()) {
      await dir.delete(recursive: true);
    }
  });

  Future<AppDatabase> openV1() {
    final File file = File(p.join(dir.path, 'v1.sqlite'));
    return Future<AppDatabase>.value(AppDatabase.file(file));
  }

  test('v1 to v1 is an empty migration', () async {
    expect(dbMigrations, isEmpty);
    expect(<DbMigration>[
      for (final DbMigration step in dbMigrations)
        if (migrationApplies(step, from: 1, to: 1)) step,
    ], isEmpty);

    final AppDatabase db = AppDatabase.memory();
    addTearDown(db.close);
    await db.customSelect('SELECT 1').get();
    expect(db.schemaVersion, 1);
  });

  test('a v1 file reopens with its data and its user_version', () async {
    final AppDatabase db = await openV1();
    await db
        .into(db.leads)
        .insert(
          LeadsCompanion.insert(
            id: 'lead-1',
            name: 'Café Müller',
            discoveredAt: DateTime.utc(2026, 1, 2).millisecondsSinceEpoch,
            savedAt: Value<int>(
              DateTime.utc(2026, 1, 3).millisecondsSinceEpoch,
            ),
            status: const Value<int>(2),
            note: const Value<String>('call back'),
            signature: const Value<String>('phone:1234567890'),
            searchText: const Value<String>('cafe muller'),
            nameFold: const Value<String>('cafe muller'),
          ),
        );
    await db.close();

    final AppDatabase reopened = await openV1();
    addTearDown(reopened.close);

    final LeadRow row = await reopened.select(reopened.leads).getSingle();
    expect(row.id, 'lead-1');
    expect(row.name, 'Café Müller');
    expect(row.status, 2);
    expect(row.note, 'call back');

    final QueryRow version = await reopened
        .customSelect('PRAGMA user_version')
        .getSingle();
    expect(version.data.values.first, 1);

    final QueryRow keys = await reopened
        .customSelect('PRAGMA foreign_keys')
        .getSingle();
    expect(keys.data.values.first, 1);
  });

  test('the selection rule takes only the steps inside the range', () async {
    const DbMigration oneToTwo = DbMigration(
      from: 1,
      to: 2,
      describe: 'example',
      apply: _noop,
    );
    const DbMigration twoToThree = DbMigration(
      from: 2,
      to: 3,
      describe: 'example',
      apply: _noop,
    );

    expect(migrationApplies(oneToTwo, from: 1, to: 2), isTrue);
    expect(migrationApplies(twoToThree, from: 1, to: 2), isFalse);
    expect(migrationApplies(twoToThree, from: 1, to: 3), isTrue);
    expect(migrationApplies(oneToTwo, from: 2, to: 3), isFalse);
  });

  test('foreign keys cascade from a lead to its children', () async {
    final AppDatabase db = AppDatabase.memory();
    addTearDown(db.close);

    await db
        .into(db.leads)
        .insert(
          LeadsCompanion.insert(
            id: 'lead-2',
            name: 'Cascade Cafe',
            discoveredAt: 0,
          ),
        );
    await db
        .into(db.tags)
        .insert(
          TagsCompanion.insert(leadId: 'lead-2', tag: 'Hot', tagKey: 'hot'),
        );
    await db
        .into(db.contactPoints)
        .insert(
          ContactPointsCompanion.insert(
            leadId: 'lead-2',
            kind: 'phone',
            value: '+91 79 4002 1188',
          ),
        );

    await (db.delete(db.leads)..where((Leads t) => t.id.equals('lead-2'))).go();

    expect(await db.select(db.tags).get(), isEmpty);
    expect(await db.select(db.contactPoints).get(), isEmpty);
  });
}

Future<void> _noop(AppDatabase db, Migrator migrator) async {}
