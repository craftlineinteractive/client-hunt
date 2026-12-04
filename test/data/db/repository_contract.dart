import 'package:clienthunt/data/fake/dummy_data.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/repositories.dart';
import 'package:clienthunt/domain/saved/saved.dart';
import 'package:flutter_test/flutter_test.dart';

/// One behaviour contract, run against both implementations.
///
/// The fake and the SQLite repository are judged by the same expectations: if a
/// screen works against the fake, it works against the database. `create` must
/// return a repository already seeded with [data]: 128 saved leads and the four
/// lists, exactly as the app starts.
/// Waits for a stream, a timer and a database notification to settle.
///
/// A fixed delay rather than `pumpEventQueue`: the repository streams are real
/// asynchronous streams, not widget frames.
Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 60));

void runLeadRepositoryContract({
  required String implementation,
  required Future<LeadRepository> Function() create,
  required Future<void> Function(LeadRepository repository) dispose,
  required DummyDataSet Function() data,
}) {
  group('$implementation · LeadRepository contract', () {
    late LeadRepository repository;
    late DummyDataSet set;

    setUp(() async {
      set = data();
      repository = await create();
    });

    tearDown(() async {
      await dispose(repository);
    });

    Future<SavedSnapshot> read([SavedQuery query = const SavedQuery()]) =>
        repository.watchSaved(query).first;

    test('the first emission is the engine snapshot for the query', () async {
      final SavedSnapshot snapshot = await read();
      expect(snapshot.totalSaved, 128);
      expect(snapshot.leads, hasLength(128));
      expect(snapshot.countForList('list-hot'), 14);
      expect(snapshot.countForList('list-follow-up'), 9);
      expect(snapshot.countForList('list-dentists'), 36);
      expect(snapshot.countForList('list-cafes'), 22);
      expect(snapshot.allStatusCount, 128);
      expect(snapshot.matchedCount, 128);
    });

    test('a write is visible to the next read', () async {
      await repository.saveLead(set.dentistResults[2]);
      expect((await read()).totalSaved, 129);
    });

    test('every sort is total and missing values come last', () async {
      final SavedSnapshot snapshot = await read(
        const SavedQuery(sort: SavedSort.ratingHigh),
      );
      final List<double?> ratings = <double?>[
        for (final Lead lead in snapshot.leads) lead.rating,
      ];
      bool sawNull = false;
      double last = 5;
      for (final double? rating in ratings) {
        if (rating == null) {
          sawNull = true;
          continue;
        }
        expect(sawNull, isFalse, reason: 'a rated lead after an unrated one');
        expect(rating, lessThanOrEqualTo(last));
        last = rating;
      }
    });

    test(
      'createList is idempotent and renameList keeps the id and count',
      () async {
        final LeadList list = await repository.createList('Ahmedabad clinics');
        final LeadList again = await repository.createList('ahmedabad CLINICS');
        expect(again.id, list.id);

        await repository.addToList(<String>[set.savedLeads.first.id], list.id);
        final LeadList? renamed = await repository.renameList(
          list.id,
          'Clinics',
        );
        expect(renamed?.id, list.id);
        expect(renamed?.name, 'Clinics');
        expect(renamed?.count, 1);
        expect(await repository.renameList('missing', 'Nope'), isNull);
      },
    );

    test('deleteList removes membership but never the leads', () async {
      final SavedSnapshot before = await read();
      await repository.deleteList('list-hot');

      final SavedSnapshot after = await read();
      expect(after.totalSaved, before.totalSaved);
      expect(after.countForList('list-hot'), 0);
      for (final Lead lead in after.leads) {
        expect(lead.listIds, isNot(contains('list-hot')));
      }
    });

    test('removeFromList keeps the lead saved and counts skipped', () async {
      final Lead inList = (await read(
        const SavedQuery(listId: 'list-hot'),
      )).leads.first;
      final BulkResult result = await repository.removeFromList(
        'list-hot',
        <String>[inList.id],
      );
      expect(result, const BulkResult(changed: 1, skipped: 0));
      final Lead? stored = await repository.getLead(inList.id);
      expect(stored?.isSaved, isTrue);
      expect(stored?.listIds, isNot(contains('list-hot')));

      final BulkResult again = await repository.removeFromList(
        'list-hot',
        <String>[inList.id],
      );
      expect(again, const BulkResult(changed: 0, skipped: 1));
    });

    test('addToList counts leads already in the list as skipped', () async {
      final Lead inList = (await read(
        const SavedQuery(listId: 'list-hot'),
      )).leads.first;
      final Lead notInList = (await read(
        const SavedQuery(listId: 'list-cafes'),
      )).leads.first;
      final BulkResult result = await repository.addToList(<String>[
        inList.id,
        notInList.id,
        'missing-lead',
      ], 'list-hot');
      expect(result.changed + result.skipped, 3);
      expect(result, const BulkResult(changed: 1, skipped: 2));
    });

    test('addTags adds to every lead and skips duplicates', () async {
      final List<Lead> targets = (await read()).leads.take(3).toList();
      final BulkResult first = await repository.addTags(
        targets.map((Lead lead) => lead.id),
        <String>['Priority'],
      );
      expect(first, const BulkResult(changed: 3, skipped: 0));

      final BulkResult again = await repository.addTags(
        targets.map((Lead lead) => lead.id),
        <String>['priority'],
      );
      expect(again, const BulkResult(changed: 0, skipped: 3));
      for (final Lead lead in targets) {
        expect((await repository.getLead(lead.id))?.tags, contains('Priority'));
      }
    });

    test('a lead at ten tags is skipped, not trimmed', () async {
      final Lead target = (await read()).leads.first;
      await repository.updateLead(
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
      final BulkResult result = await repository.addTags(
        <String>[target.id],
        <String>['Eleventh'],
      );
      expect(result, const BulkResult(changed: 0, skipped: 1));
      final Lead? stored = await repository.getLead(target.id);
      expect(stored?.tags, hasLength(10));
      expect(stored?.tags, isNot(contains('Eleventh')));
    });

    test('addTags fills to the cap and stops', () async {
      final Lead target = (await read()).leads.first;
      await repository.updateLead(
        target.id,
        const LeadUpdate(
          tags: <String>['T1', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'T8'],
        ),
      );
      await repository.addTags(
        <String>[target.id],
        <String>['T9', 'T10', 'T11'],
      );
      final Lead? stored = await repository.getLead(target.id);
      expect(stored?.tags, hasLength(10));
      expect(stored?.tags, isNot(contains('T11')));
    });

    test('removeTags is case-insensitive and counts skipped', () async {
      final Lead target = (await read()).leads.first;
      await repository.updateLead(
        target.id,
        const LeadUpdate(tags: <String>['Warm lead', 'Dentist']),
      );
      final BulkResult removed = await repository.removeTags(
        <String>[target.id],
        <String>['warm LEAD'],
      );
      expect(removed, const BulkResult(changed: 1, skipped: 0));
      expect((await repository.getLead(target.id))?.tags, <String>['Dentist']);

      final BulkResult again = await repository.removeTags(
        <String>[target.id],
        <String>['Warm lead'],
      );
      expect(again, const BulkResult(changed: 0, skipped: 1));
    });

    test(
      'updateLead applies a partial CRM update and clears a reminder',
      () async {
        final Lead target = (await read()).leads.first;
        final Lead? updated = await repository.updateLead(
          target.id,
          LeadUpdate(
            status: LeadStatus.contacted,
            note: 'Called on Monday',
            reminderAt: DateTime(2026, 12, 4, 10),
          ),
        );
        expect(updated?.status, LeadStatus.contacted);
        expect(updated?.note, 'Called on Monday');
        expect(updated?.reminderAt, DateTime(2026, 12, 4, 10));
        expect(updated?.name, target.name);

        final Lead? cleared = await repository.updateLead(
          target.id,
          const LeadUpdate(clearReminder: true),
        );
        expect(cleared?.reminderAt, isNull);
        expect(
          await repository.updateLead(
            'missing',
            const LeadUpdate(status: LeadStatus.replied),
          ),
          isNull,
        );
      },
    );

    test('deleteLeads removes the leads and their list counts', () async {
      final List<Lead> hot = (await read(
        const SavedQuery(listId: 'list-hot'),
      )).leads;
      final int before = hot.length;
      await repository.deleteLeads(<String>[hot.first.id, hot[1].id]);

      final SavedSnapshot after = await read();
      expect(after.totalSaved, 126);
      expect(after.countForList('list-hot'), before - 2);
      expect(await repository.getLead(hot.first.id), isNull);
    });

    test('deleteAllSaved keeps lists and empties their counts', () async {
      expect(await repository.deleteAllSaved(), 128);
      final SavedSnapshot after = await read();
      expect(after.totalSaved, 0);
      expect(after.leads, isEmpty);
      final List<LeadList> lists = await repository.watchLists().first;
      expect(lists, hasLength(4));
      expect(lists.every((LeadList list) => list.count == 0), isTrue);
    });

    test('savedCount and existsBySignature follow the store', () async {
      expect(await repository.savedCount(), 128);
      expect(await repository.existsBySignature(set.savedLeads.first), isTrue);
      expect(
        await repository.existsBySignature(set.dentistResults[5]),
        isFalse,
      );
    });

    test('the saved stream re-emits after a write', () async {
      final Future<List<SavedSnapshot>> emissions = repository
          .watchSaved(const SavedQuery())
          .take(2)
          .toList();
      // Let the first emission arrive before writing, so the change cannot be
      // missed by a stream that has not subscribed yet.
      await _settle();
      await repository.saveLead(set.dentistResults[3]);

      final List<SavedSnapshot> seen = await emissions.timeout(
        const Duration(seconds: 10),
      );
      expect(seen, hasLength(2));
      expect(seen.first.totalSaved, 128);
      expect(seen.last.totalSaved, 129);
    });
  });
}
