import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/db_lead_repository.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:drift/drift.dart' show LazyDatabase;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The store's failure state, driven by an opener that always throws — the same
/// failure a locked file or a failed migration produces.
void main() {
  const FakeAdConfig instantAds = FakeAdConfig(
    loadDelay: Duration.zero,
    showDelay: Duration.zero,
    useTestAdPage: false,
  );

  setUp(() => appRouter.go(AppRoutes.search));

  testWidgets('an unopenable database shows the calm failure state', (
    WidgetTester tester,
  ) async {
    final AppDatabase broken = AppDatabase(
      LazyDatabase(() async => throw StateError('injected open failure')),
    );

    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leadRepositoryProvider.overrideWithValue(DbLeadRepository(broken)),
          searchHistoryRepositoryProvider.overrideWithValue(
            FakeSearchHistoryRepository(latency: Duration.zero),
          ),
          adServiceProvider.overrideWithValue(
            FakeAdService(config: instantAds, navigatorKey: rootNavigatorKey),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    appRouter.go(AppRoutes.saved);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text(SavedStrings.storeFailedTitle), findsOneWidget);
    expect(find.text(SavedStrings.tryAgainAction), findsOneWidget);
    expect(find.text(SavedStrings.resetSavedAction), findsOneWidget);

    // The failure is not fatal: the rest of the app still renders.
    expect(tester.takeException(), isNull);

    // Dispose the tree inside the test so drift's cancellation timer (created
    // when the query stream closes) is flushed before the invariant check.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('the failure state fits at 320 dp with large text', (
    WidgetTester tester,
  ) async {
    final AppDatabase broken = AppDatabase(
      LazyDatabase(() async => throw StateError('injected open failure')),
    );

    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leadRepositoryProvider.overrideWithValue(DbLeadRepository(broken)),
          searchHistoryRepositoryProvider.overrideWithValue(
            FakeSearchHistoryRepository(latency: Duration.zero),
          ),
          adServiceProvider.overrideWithValue(
            FakeAdService(config: instantAds, navigatorKey: rootNavigatorKey),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    appRouter.go(AppRoutes.saved);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));

    expect(find.text(SavedStrings.storeFailedTitle), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  });
}
