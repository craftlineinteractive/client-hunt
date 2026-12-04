import 'dart:io';

import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/db_lead_repository.dart';
import 'package:clienthunt/data/db/db_search_history_repository.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/saved/saved.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Flow 9: everything a CRM edit writes survives a restart.
///
/// A file database stands in for the device's private storage: write, close,
/// reopen the same file, pump a fresh app instance and read the screens. The
/// on-device run of this flow is `integration_test/app_smoke_test.dart` plus the
/// manual force-stop check in the C1 report.
void main() {
  final DateTime now = DateTime(2026, 12, 4, 10);

  testWidgets('saved leads, notes, tags, lists and history survive a reopen', (
    WidgetTester tester,
  ) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    final Directory dir = await Directory.systemTemp.createTemp(
      'clienthunt_db',
    );
    final File file = File('${dir.path}/${AppDatabase.fileName}');
    final DummyDataSet data = DummyData.build(now: now);

    // ---- First run: the user saves a lead and edits it. -------------------
    final AppDatabase first = AppDatabase.file(file);
    final DbLeadRepository leads = DbLeadRepository(first, clock: () => now);
    final DbSearchHistoryRepository history = DbSearchHistoryRepository(first);

    final Lead source = data.dentistResults[1];
    await leads.saveLead(
      source.copyWith(
        note: 'Met at the expo',
        tags: const <String>['Hot lead'],
        status: LeadStatus.contacted,
        reminderAt: DateTime(2026, 12, 9, 9),
      ),
    );
    final LeadList list = await leads.createList('Event leads');
    await leads.addToList(<String>[source.id], list.id);
    await history.add(
      SearchHistoryEntry(
        id: 'history-1',
        query: const SearchQuery(
          niches: <String>['Dentists'],
          locations: <String>['Ahmedabad'],
        ),
        resultCount: 42,
        searchedAt: now,
      ),
    );
    await first.close();

    // ---- Restart: new handles on the same file. ---------------------------
    final AppDatabase second = AppDatabase.file(file);
    final DbLeadRepository reopened = DbLeadRepository(
      second,
      clock: () => now,
    );
    final DbSearchHistoryRepository reopenedHistory = DbSearchHistoryRepository(
      second,
    );

    final Lead? stored = await reopened.getLead(source.id);
    expect(stored, isNotNull);
    expect(stored!.note, 'Met at the expo');
    expect(stored.tags, <String>['Hot lead']);
    expect(stored.status, LeadStatus.contacted);
    expect(stored.reminderAt, DateTime(2026, 12, 9, 9));
    expect(stored.listIds, <String>[list.id]);

    final SavedSnapshot snapshot = await reopened
        .watchSaved(const SavedQuery())
        .first;
    expect(snapshot.totalSaved, 1);
    expect(snapshot.countForList(list.id), 1);

    final List<LeadList> lists = await reopened.watchLists().first;
    expect(lists.map((LeadList l) => l.name), <String>['Event leads']);

    final List<SearchHistoryEntry> recent = await reopenedHistory
        .watchRecent()
        .first;
    expect(recent, hasLength(1));

    // ---- The screens read the reopened store. -----------------------------
    appRouter.go(AppRoutes.search);
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leadRepositoryProvider.overrideWithValue(reopened),
          searchHistoryRepositoryProvider.overrideWithValue(reopenedHistory),
          adServiceProvider.overrideWithValue(
            FakeAdService(
              config: const FakeAdConfig(
                loadDelay: Duration.zero,
                showDelay: Duration.zero,
                useTestAdPage: false,
              ),
              navigatorKey: rootNavigatorKey,
            ),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    appRouter.go(AppRoutes.saved);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));

    expect(find.text(source.name), findsWidgets);
    expect(find.text('Event leads'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
    await second.close();
    await dir.delete(recursive: true);
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = false;
  });
}
