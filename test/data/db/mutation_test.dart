import 'dart:async';

import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/database_seeder.dart';
import 'package:clienthunt/data/db/db_lead_repository.dart';
import 'package:clienthunt/data/db/lead_mapper.dart';
import 'package:clienthunt/data/fake/dummy_data.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/repositories.dart';
import 'package:clienthunt/domain/saved/saved.dart';
import 'package:flutter_test/flutter_test.dart';

/// Writes through the SQLite repository: the atomic cap, the derived columns
/// every read depends on, and transaction rollback.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);
  late DummyDataSet data;
  late AppDatabase db;
  late DbLeadRepository repository;

  setUp(() async {
    data = DummyData.build(now: now);
    db = AppDatabase.memory();
    await DatabaseSeeder(
      db,
      clock: () => now,
    ).replaceAll(leads: data.savedLeads, lists: data.lists);
    repository = DbLeadRepository(db, clock: () => now);
  });

  tearDown(() async {
    await db.close();
  });

  group('atomic cap', () {
    test('two saves at 49 of 50: exactly one wins', () async {
      await DatabaseSeeder(
        db,
        clock: () => now,
      ).replaceAll(leads: data.savedLeads.take(49), lists: data.lists);
      expect(await repository.savedCount(), 49);

      // Leads that are not in the store yet (the hero result is also saved).
      final Set<String> savedIds = <String>{
        for (final Lead lead in data.savedLeads.take(49)) lead.id,
      };
      final List<Lead> candidates = data.dentistResults
          .where((Lead lead) => !savedIds.contains(lead.id))
          .take(2)
          .toList();
      final List<LeadSaveResult> results =
          await Future.wait(<Future<LeadSaveResult>>[
            repository.saveIfBelowLimit(candidates[0], 50),
            repository.saveIfBelowLimit(candidates[1], 50),
          ]);

      expect(
        results.where((LeadSaveResult r) => r == LeadSaveResult.saved),
        hasLength(1),
      );
      expect(
        results.where((LeadSaveResult r) => r == LeadSaveResult.limitReached),
        hasLength(1),
      );
      expect(await repository.savedCount(), 50);
    });

    test(
      're-saving a saved lead reports alreadySaved, not a new slot',
      () async {
        final Lead saved = data.savedLeads.first;
        expect(
          await repository.saveIfBelowLimit(saved, 128),
          LeadSaveResult.alreadySaved,
        );
        expect(await repository.savedCount(), 128);
      },
    );

    test('a refused save writes nothing at all', () async {
      final Set<String> savedIds = <String>{
        for (final Lead lead in data.savedLeads) lead.id,
      };
      final Lead candidate = data.dentistResults.firstWhere(
        (Lead lead) => !savedIds.contains(lead.id),
      );
      expect(
        await repository.saveIfBelowLimit(candidate, 0),
        LeadSaveResult.limitReached,
      );
      expect(await repository.getLead(candidate.id), isNull);
      expect(await repository.savedCount(), 128);
    });
  });

  group('derived columns', () {
    test(
      'every write path keeps search_text, digits, name_fold and signature',
      () async {
        final Lead lead = data.dentistResults[7];

        await repository.saveLead(lead);
        await _expectDerived(db, (await repository.getLead(lead.id))!);

        await repository.updateLead(
          lead.id,
          const LeadUpdate(
            note: 'Caf\u00e9 100% done',
            tags: <String>['Hot  lead'],
          ),
        );
        await _expectDerived(db, (await repository.getLead(lead.id))!);

        await repository.addTags(<String>[lead.id], <String>['Follow_up']);
        await _expectDerived(db, (await repository.getLead(lead.id))!);

        await repository.removeTags(<String>[lead.id], <String>['Follow_up']);
        await _expectDerived(db, (await repository.getLead(lead.id))!);
      },
    );
  });

  group('transactions', () {
    test('a failure midway leaves no partial rows', () async {
      final int before = await repository.savedCount();
      final Set<String> savedIds = <String>{
        for (final Lead lead in data.savedLeads) lead.id,
      };
      final List<Lead> extra = data.dentistResults
          .where((Lead lead) => !savedIds.contains(lead.id))
          .take(3)
          .toList();

      await expectLater(
        db.transaction<void>(() async {
          await repository.writeWithinTransaction(extra);
          throw StateError('injected');
        }),
        throwsA(isA<StateError>()),
      );

      expect(await repository.savedCount(), before);
      expect(await repository.getLead(extra.first.id), isNull);
    });
  });

  group('streams', () {
    test('a new subscription after a cancel still receives changes', () async {
      // The Saved screen cancels its stream and subscribes again on every filter
      // change; the second subscription must see later writes.
      final StreamSubscription<SavedSnapshot> first = repository
          .watchSaved(const SavedQuery())
          .listen((SavedSnapshot _) {});
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await first.cancel();

      final List<SavedSnapshot> seen = <SavedSnapshot>[];
      final StreamSubscription<SavedSnapshot> second = repository
          .watchSaved(const SavedQuery(sort: SavedSort.nameAZ))
          .listen(seen.add, onError: (Object _) {});
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(seen, hasLength(1));

      await repository.saveLead(
        data.savedLeads.first.copyWith(note: 'after resubscribe'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(seen.length, greaterThan(1));
      await second.cancel();
    });

    test('a no-op write does not emit a second snapshot', () async {
      final Lead member =
          (await repository
                  .watchSaved(const SavedQuery(listId: 'list-hot'))
                  .first)
              .leads
              .first;
      final List<SavedSnapshot> seen = <SavedSnapshot>[];
      final StreamSubscription<SavedSnapshot> subscription = repository
          .watchSaved(const SavedQuery())
          .listen(seen.add, onError: (Object _) {});
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(seen, hasLength(1));

      final BulkResult result = await repository.addToList(<String>[
        member.id,
      ], 'list-hot');
      expect(result, const BulkResult(changed: 0, skipped: 1));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(
        seen,
        hasLength(1),
        reason: 'nothing changed, so nothing re-emitted',
      );
      await subscription.cancel();
    });
  });
}

Future<void> _expectDerived(AppDatabase db, Lead lead) async {
  final LeadRow row = await (db.select(
    db.leads,
  )..where((Leads t) => t.id.equals(lead.id))).getSingle();
  expect(row.searchText, LeadSearchText.of(lead));
  expect(row.searchDigits, LeadSearchText.digitsOf(lead));
  expect(row.nameFold, LeadSearchText.foldedName(lead));
  expect(row.signature, LeadSearchText.signatureOf(lead));
}
