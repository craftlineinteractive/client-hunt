import 'dart:math';

import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/db_lead_repository.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/lead_search_engine.dart';
import 'package:clienthunt/features/results/results_controller.dart';
import 'package:clienthunt/features/results/results_state.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The saved set the Results screen shows must equal the database, after every
/// single operation.
///
/// A fixed seed makes the 200-step sequence reproducible; a failure reports the
/// operation index and the operation itself.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);
  final DummyDataSet data = DummyData.build(now: now);

  const SearchRequest request = SearchRequest(
    id: 'search-invariant',
    query: SearchQuery(
      niches: <String>['Dentists'],
      locations: <String>['Ahmedabad'],
    ),
  );

  test(
    '200 random save, unsave and clear operations never desync the cards',
    () async {
      final AppDatabase db = AppDatabase(NativeDatabase.memory());
      final DbLeadRepository repository = DbLeadRepository(db);
      addTearDown(db.close);

      final ProviderContainer container = ProviderContainer(
        overrides: [
          leadSearchEngineProvider.overrideWithValue(
            FakeLeadSearchEngine(data: data, searchLatency: Duration.zero),
          ),
          leadRepositoryProvider.overrideWithValue(repository),
          quotaRepositoryProvider.overrideWithValue(
            FakeQuotaRepository(latency: Duration.zero),
          ),
          searchHistoryRepositoryProvider.overrideWithValue(
            FakeSearchHistoryRepository(data: data, latency: Duration.zero),
          ),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(proEntitlements),
          ),
        ],
      );
      addTearDown(container.dispose);

      // Keep the controller alive, as the screen does.
      final ProviderSubscription<ResultsState> subscription = container.listen(
        resultsControllerProvider(request),
        (ResultsState? _, ResultsState _) {},
      );
      addTearDown(subscription.close);

      final ResultsController controller = container.read(
        resultsControllerProvider(request).notifier,
      );

      // Wait for the search to produce leads.
      for (int i = 0; i < 200; i++) {
        if (container
            .read(resultsControllerProvider(request))
            .leads
            .isNotEmpty) {
          break;
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      final List<Lead> leads = container
          .read(resultsControllerProvider(request))
          .leads;
      expect(leads, isNotEmpty, reason: 'the fake engine should have answered');

      Future<Set<String>> savedInDatabase() async {
        final List<LeadRow> rows = await db.select(db.leads).get();
        return <String>{
          for (final LeadRow row in rows)
            if (row.isSaved) row.id,
        };
      }

      Future<void> check(String step) async {
        final ResultsState state = container.read(
          resultsControllerProvider(request),
        );
        final Set<String> dbSaved = await savedInDatabase();
        expect(
          state.savedIds,
          dbSaved,
          reason: 'Results savedIds diverged from the database after $step',
        );
        // And every lead the session publishes tells the same story.
        for (final Lead lead in state.leads) {
          expect(
            lead.isSaved,
            dbSaved.contains(lead.id),
            reason: 'lead ${lead.id} carries a stale isSaved after $step',
          );
        }
      }

      await check('the initial search');
      expect(await savedInDatabase(), isEmpty);

      final Random random = Random(20070215);
      for (int i = 0; i < 200; i++) {
        final Lead lead = leads[random.nextInt(leads.length)];
        final int op = random.nextInt(10);
        final ResultsState state = container.read(
          resultsControllerProvider(request),
        );
        final bool isSaved = state.savedIds.contains(lead.id);
        String step;
        if (op < 5) {
          // Toggle: save or unsave this lead, whichever the state calls for.
          step = 'toggle ${lead.id}';
          await controller.toggleSave(lead);
        } else if (op < 8) {
          // A repeated tap on the same lead, from the state the UI shows.
          step = 'repeat ${isSaved ? 'unsave' : 'save'} ${lead.id}';
          await controller.toggleSave(
            isSaved ? lead.copyWith(isSaved: true) : lead,
          );
        } else if (op == 8) {
          step = 'deleteAllSaved';
          await repository.deleteAllSaved();
          await Future<void>.delayed(const Duration(milliseconds: 5));
        } else {
          step = 'toggle another lead ${leads.first.id}';
          await controller.toggleSave(leads.first);
        }
        await Future<void>.delayed(const Duration(milliseconds: 5));
        await check('step $i ($step)');
      }
    },
  );
}
