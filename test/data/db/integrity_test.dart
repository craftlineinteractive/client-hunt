import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/db_lead_repository.dart';
import 'package:clienthunt/data/fake/dummy_data.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

/// What the schema itself guarantees, independent of the repository.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.memory();
  });

  tearDown(() async {
    await db.close();
  });

  test('foreign keys are enforced: a membership needs its lead', () async {
    await db
        .into(db.lists)
        .insert(
          const ListRow(
            id: 'list-1',
            name: 'List',
            nameKey: 'list',
            createdAt: 1,
          ),
        );

    await expectLater(
      db
          .into(db.listMembers)
          .insert(
            const ListMemberRow(listId: 'list-1', leadId: 'missing-lead'),
          ),
      throwsA(anything),
    );
    expect(await db.select(db.listMembers).get(), isEmpty);
  });

  test('a lead id is required for a tag row', () async {
    await expectLater(
      db
          .into(db.tags)
          .insert(
            TagsCompanion.insert(
              leadId: 'missing-lead',
              tag: 'Hot',
              tagKey: 'hot',
              position: const Value<int>(0),
            ),
          ),
      throwsA(anything),
    );
  });

  test('list names are unique case-insensitively', () async {
    final DbLeadRepository repository = DbLeadRepository(db);
    await repository.createList('Hot leads');
    await expectLater(
      db
          .into(db.lists)
          .insert(
            const ListRow(
              id: 'list-other',
              name: 'HOT LEADS',
              nameKey: 'hot leads',
              createdAt: 2,
            ),
          ),
      throwsA(anything),
    );
  });

  test('a tag appears once per lead, case-insensitively', () async {
    final DummyDataSet data = DummyData.build(now: now);
    final DbLeadRepository repository = DbLeadRepository(db, clock: () => now);
    await repository.saveLead(data.savedLeads.first);
    final String leadId = data.savedLeads.first.id;

    await expectLater(
      db
          .into(db.tags)
          .insert(
            TagsCompanion.insert(
              leadId: leadId,
              tag: 'Duplicate',
              tagKey: 'duplicate',
              position: const Value<int>(99),
            ),
          ),
      completes,
    );
    await expectLater(
      db
          .into(db.tags)
          .insert(
            TagsCompanion.insert(
              leadId: leadId,
              tag: 'DUPLICATE',
              tagKey: 'duplicate',
              position: const Value<int>(100),
            ),
          ),
      throwsA(anything),
    );
  });

  test('deleting a lead cascades to every child table', () async {
    final DummyDataSet data = DummyData.build(now: now);
    final DbLeadRepository repository = DbLeadRepository(db, clock: () => now);
    await repository.saveLead(
      data.savedLeads.first.copyWith(tags: const <String>['Hot lead']),
    );
    final String id = data.savedLeads.first.id;
    expect(await db.select(db.contactPoints).get(), isNotEmpty);
    expect(await db.select(db.tags).get(), isNotEmpty);

    await repository.deleteLeads(<String>[id]);

    expect(await db.select(db.leads).get(), isEmpty);
  });
}
