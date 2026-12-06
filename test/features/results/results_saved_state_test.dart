import 'dart:async';

import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/db_lead_repository.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/repositories.dart';
import 'package:clienthunt/features/results/results_page.dart';
import 'package:clienthunt/shared/widgets/app_bottom_nav.dart';
import 'package:clienthunt/shared/widgets/lead_card.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The bookmark on a Results card must say what the database says.
///
/// These run against a real in-memory drift database and the real providers, so
/// the saved set is the one the user's device uses, not a fake.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);
  final DummyDataSet data = DummyData.build(now: now);

  const SearchRequest request = SearchRequest(
    id: 'search-saved-state',
    query: SearchQuery(
      niches: <String>['Dentists'],
      locations: <String>['Ahmedabad'],
    ),
  );

  const FakeAdConfig instantAds = FakeAdConfig(
    loadDelay: Duration.zero,
    showDelay: Duration.zero,
    useTestAdPage: false,
  );

  late AppDatabase db;
  late DbLeadRepository repository;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repository = DbLeadRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  /// The ids the database calls saved, right now.
  Future<Set<String>> savedInDatabase() async {
    final List<LeadRow> rows = await db.select(db.leads).get();
    return <String>{
      for (final LeadRow row in rows)
        if (row.isSaved) row.id,
    };
  }

  Future<void> pumpResults(WidgetTester tester) async {
    appRouter.go(AppRoutes.search);
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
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
          contactLauncherProvider.overrideWithValue(FakeContactLauncher()),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(freeEntitlements),
          ),
          adServiceProvider.overrideWithValue(
            FakeAdService(config: instantAds, navigatorKey: rootNavigatorKey),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    final BuildContext context = tester.element(find.byType(AppBottomNav));
    unawaited(AppNavigator.goToResults(context, request: request));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    // The fake engine delivers its first batch almost immediately.
    for (int i = 0; i < 40; i++) {
      if (find.byType(LeadCard).evaluate().isNotEmpty) {
        break;
      }
      await tester.pump(const Duration(milliseconds: 20));
    }
    await tester.pump(const Duration(milliseconds: 50));
  }

  /// Asserts every rendered card's bookmark against the database.
  Future<void> expectCardsMatchDatabase(WidgetTester tester) async {
    final Set<String> saved = await savedInDatabase();
    await tester.pump();
    final List<LeadCard> cards = tester
        .widgetList<LeadCard>(find.byType(LeadCard))
        .toList();
    expect(cards, isNotEmpty, reason: 'the results should have rendered');
    for (final LeadCard card in cards) {
      expect(
        card.lead.isSaved,
        saved.contains(card.lead.id),
        reason:
            'card ${card.lead.id} shows isSaved=${card.lead.isSaved} but the '
            'database saved set is $saved',
      );
    }
  }

  Future<void> tapBookmark(WidgetTester tester, String label) async {
    final Finder finder = find.bySemanticsLabel(label).first;
    await tester.tap(finder);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('a lead the engine calls saved but the database does not is '
      'shown unsaved', (WidgetTester tester) async {
    await pumpResults(tester);

    final List<LeadCard> cards = tester
        .widgetList<LeadCard>(find.byType(LeadCard))
        .toList();
    // The scenario is only meaningful if the engine really marks some leads as
    // saved: that is what leaked into the bookmark before.
    expect(
      data.dentistResults.any((Lead lead) => lead.isSaved),
      isTrue,
      reason: 'the dummy data must contain a lead the engine calls saved',
    );
    expect(
      cards.any((LeadCard card) => card.lead.isSaved),
      isFalse,
      reason: 'an empty database cannot have any saved lead',
    );

    await expectCardsMatchDatabase(tester);
  });

  testWidgets('save, unsave, save two and clear all keep the cards honest', (
    WidgetTester tester,
  ) async {
    await pumpResults(tester);
    await expectCardsMatchDatabase(tester);

    // Save the first card.
    await tapBookmark(tester, ResultsStrings.saveLeadTooltip);
    await expectCardsMatchDatabase(tester);
    expect((await savedInDatabase()), hasLength(1));

    // Unsave it again.
    await tapBookmark(tester, ResultsStrings.removeSavedTooltip);
    await expectCardsMatchDatabase(tester);
    expect((await savedInDatabase()), isEmpty);

    // Two saved at once.
    await tapBookmark(tester, ResultsStrings.saveLeadTooltip);
    await tapBookmark(tester, ResultsStrings.saveLeadTooltip);
    await expectCardsMatchDatabase(tester);
    expect((await savedInDatabase()), hasLength(2));

    // Clear all saved leads, as Settings does.
    await repository.deleteAllSaved();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await expectCardsMatchDatabase(tester);
    expect((await savedInDatabase()), isEmpty);
  });
}
