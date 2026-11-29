import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/repositories.dart';
import 'package:clienthunt/domain/saved/saved.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fake is what every screen is developed against, so its saved reads,
/// list management and bulk tags have to follow `SavedQueryEngine` and
/// `CrmRules` exactly — prompt C's SQLite repository is judged by the same
/// tests.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);
  late DummyDataSet data;
  late FakeLeadRepository leads;

  setUp(() {
    data = DummyData.build(now: now);
    leads = FakeLeadRepository(
      data: data,
      latency: Duration.zero,
      clock: () => now,
    );
  });

  tearDown(() => leads.dispose());

  Future<SavedSnapshot> read([SavedQuery query = const SavedQuery()]) =>
      leads.watchSaved(query).first;

  group('watchSaved', () {
    test('emits the engine snapshot for the query', () async {
      expect((await read()).totalSaved, 128);
      expect(
        (await read(const SavedQuery(listId: 'list-hot'))).leads,
        hasLength(14),
      );
      expect(
        (await read(
          const SavedQuery(listId: 'list-hot'),
        )).countForList('list-hot'),
        14,
      );
      expect((await read()).allStatusCount, 128);
    });

    test('a write is visible to the next read', () async {
      expect((await read()).totalSaved, 128);
      await leads.saveLead(data.dentistResults[2]);
      expect((await read()).totalSaved, 129);
    });

    test('a deleted list falls out of the counts', () async {
      await leads.deleteList('list-hot');
      final SavedSnapshot snapshot = await read();
      expect(snapshot.countForList('list-hot'), 0);
      expect(snapshot.totalSaved, 128);
    });
  });

  group('list management', () {
    test(
      'createList is idempotent and renameList keeps the id and count',
      () async {
        final LeadList list = await leads.createList('Ahmedabad clinics');
        final LeadList? renamed = await leads.renameList(list.id, 'Clinics');
        expect(renamed?.id, list.id);
        expect(renamed?.name, 'Clinics');
        expect(await leads.renameList('missing', 'Nope'), isNull);
      },
    );

    test('deleteList removes membership but never the leads', () async {
      final SavedSnapshot before = await read();
      final int hot = before.countForList('list-hot');
      expect(hot, greaterThan(0));

      await leads.deleteList('list-hot');

      final SavedSnapshot after = await read();
      expect(after.totalSaved, before.totalSaved);
      expect(after.leads, hasLength(before.totalSaved));
      expect(after.countForList('list-hot'), 0);
      for (final Lead lead in after.leads) {
        expect(lead.listIds, isNot(contains('list-hot')));
      }
    });

    test('removeFromList keeps the lead saved and counts skipped', () async {
      final Lead inList = (await read(
        const SavedQuery(listId: 'list-hot'),
      )).leads.first;
      final BulkResult result = await leads.removeFromList('list-hot', <String>[
        inList.id,
      ]);
      expect(result, const BulkResult(changed: 1, skipped: 0));

      final Lead? stored = await leads.getLead(inList.id);
      expect(stored?.isSaved, isTrue);
      expect(stored?.listIds, isNot(contains('list-hot')));

      final BulkResult again = await leads.removeFromList('list-hot', <String>[
        inList.id,
      ]);
      expect(again, const BulkResult(changed: 0, skipped: 1));
    });
  });

  group('bulk tags', () {
    test('addTags adds to every lead and skips duplicates', () async {
      final List<Lead> leadsToTag = (await read()).leads.take(3).toList();
      final BulkResult first = await leads.addTags(
        leadsToTag.map((Lead lead) => lead.id),
        <String>['Priority'],
      );
      expect(first, const BulkResult(changed: 3, skipped: 0));

      final BulkResult again = await leads.addTags(
        leadsToTag.map((Lead lead) => lead.id),
        <String>['priority'],
      );
      expect(again, const BulkResult(changed: 0, skipped: 3));

      for (final Lead lead in leadsToTag) {
        expect((await leads.getLead(lead.id))?.tags, contains('Priority'));
      }
    });

    test('a lead at ten tags is skipped, not trimmed', () async {
      final Lead target = (await read()).leads.first;
      await leads.updateLead(
        target.id,
        const LeadUpdate(
          tags: <String>[
            'T1',
            'T2',
            'T3',
            'T4',
            'T5',
            'T6',
            'T7',
            'T8',
            'T9',
            'T10',
          ],
        ),
      );
      final BulkResult result = await leads.addTags(
        <String>[target.id],
        <String>['Eleventh'],
      );
      expect(result, const BulkResult(changed: 0, skipped: 1));
      final Lead? stored = await leads.getLead(target.id);
      expect(stored?.tags, hasLength(10));
      expect(stored?.tags, isNot(contains('Eleventh')));
    });

    test('addTags fills up to the cap and stops', () async {
      final Lead target = (await read()).leads.first;
      await leads.updateLead(
        target.id,
        const LeadUpdate(
          tags: <String>['T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'T8'],
        ),
      );
      await leads.addTags(<String>[target.id], <String>['T9', 'T10', 'T11']);
      final Lead? stored = await leads.getLead(target.id);
      expect(stored?.tags, hasLength(10));
      expect(stored?.tags, isNot(contains('T11')));
    });

    test('removeTags removes case-insensitively and counts skipped', () async {
      final Lead target = (await read()).leads.first;
      await leads.updateLead(
        target.id,
        const LeadUpdate(tags: <String>['Warm lead', 'Dentist']),
      );
      final BulkResult removed = await leads.removeTags(
        <String>[target.id],
        <String>['warm LEAD'],
      );
      expect(removed, const BulkResult(changed: 1, skipped: 0));
      expect((await leads.getLead(target.id))?.tags, <String>['Dentist']);

      final BulkResult again = await leads.removeTags(
        <String>[target.id],
        <String>['Warm lead'],
      );
      expect(again, const BulkResult(changed: 0, skipped: 1));
    });
  });

  group('deleteLeads', () {
    test('removes the leads from the store and every list count', () async {
      final List<Lead> hot = (await read(
        const SavedQuery(listId: 'list-hot'),
      )).leads;
      final int before = hot.length;
      await leads.deleteLeads(<String>[hot.first.id, hot[1].id]);

      final SavedSnapshot after = await read();
      expect(after.totalSaved, 126);
      expect(after.countForList('list-hot'), before - 2);
      expect(await leads.getLead(hot.first.id), isNull);
    });
  });

  group('replaceSaved', () {
    test('replaces the store for a debug scenario', () async {
      leads.replaceSaved(
        leads: data.savedLeads.take(5),
        lists: const <LeadList>[LeadList(id: 'list-hot', name: 'Hot leads')],
      );
      final SavedSnapshot snapshot = await read();
      expect(snapshot.totalSaved, 5);
      expect(
        snapshot.countForList('list-hot'),
        data.savedLeads
            .take(5)
            .where((Lead lead) => lead.listIds.contains('list-hot'))
            .length,
      );
    });
  });
}
