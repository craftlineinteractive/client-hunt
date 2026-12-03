import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/models/models.dart';

import 'package:clienthunt/features/home/home_controller.dart';
import 'package:clienthunt/shared/widgets/app_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fixed instant every fake uses, so a date in the UI is stable.
final DateTime kTestNow = DateTime(2026, 12, 3, 10, 30);

/// Ads run through the labelled test page, but instantly: no load delay, no
/// show delay and a zero rewarded countdown, so Close is live at once.
const FakeAdConfig kInstantAds = FakeAdConfig(
  loadDelay: Duration.zero,
  showDelay: Duration.zero,

  rewardedCountdown: Duration.zero,
);

/// Everything a flow needs to read or drive besides the widgets.
class TestHarness {
  TestHarness({
    required this.container,
    required this.data,
    required this.leads,
    required this.history,
    required this.settings,
    required this.subscriptions,
    required this.quota,
    required this.launcher,
    required this.share,
    required this.stores,
    required this.engine,
  });

  final ProviderContainer container;
  final DummyDataSet data;
  final FakeLeadRepository leads;
  final FakeSearchHistoryRepository history;
  final FakeSettingsRepository settings;
  final FakeSubscriptionRepository subscriptions;
  final FakeQuotaRepository quota;
  final FakeContactLauncher launcher;
  final FakeShareService share;
  final FakeStoreActions stores;
  final FakeLeadSearchEngine engine;

  /// Searches left today, or null before the first value.
  int? get remainingSearches => container.read(remainingSearchesProvider).value;

  /// The live entitlements.
  Entitlements get entitlements =>
      container.read(entitlementsProvider).value ?? freeEntitlements;

  bool get isPro => entitlements.isPro;

  /// The filters the Home form is holding.
  SearchFilters get homeFilters =>
      container.read(homeControllerProvider).filters;
}

/// Pumps the real app with fast, deterministic fakes and returns their handles.
///
/// Each call replaces every in-memory store, so flows are independent: no saved
/// lead, list, note, setting, quota or subscription survives from the one before.
Future<TestHarness> pumpApp(
  WidgetTester tester, {
  bool pro = false,
  int remainingSearches = 3,
  FakeScenario scenario = FakeScenario.normal,
}) async {
  final DummyDataSet data = DummyData.build(now: kTestNow);
  final FakeLeadRepository leads = FakeLeadRepository(
    data: data,
    latency: Duration.zero,
    clock: () => kTestNow,
  );
  final FakeSearchHistoryRepository history = FakeSearchHistoryRepository(
    data: data,
    latency: Duration.zero,
  );
  final FakeSettingsRepository settings = FakeSettingsRepository(
    latency: Duration.zero,
  );
  final FakeQuotaRepository quota = FakeQuotaRepository(
    remainingToday: remainingSearches,
    latency: Duration.zero,
  );
  final FakeSubscriptionRepository subscriptions = FakeSubscriptionRepository(
    latency: Duration.zero,
    slowLatency: Duration.zero,
    clock: () => kTestNow,
  )..setPro(pro);
  final FakeContactLauncher launcher = FakeContactLauncher();
  final FakeShareService share = FakeShareService();
  final FakeStoreActions stores = FakeStoreActions();
  final FakeLeadSearchEngine engine = FakeLeadSearchEngine(
    scenario: scenario,
    searchLatency: Duration.zero,
    data: data,
  );

  appRouter.go(AppRoutes.search);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dummyDataSetProvider.overrideWithValue(data),
        leadRepositoryProvider.overrideWithValue(leads),
        searchHistoryRepositoryProvider.overrideWithValue(history),
        settingsRepositoryProvider.overrideWithValue(settings),
        quotaRepositoryProvider.overrideWithValue(quota),
        fakeSubscriptionRepositoryProvider.overrideWithValue(subscriptions),
        leadSearchEngineProvider.overrideWithValue(engine),
        contactLauncherProvider.overrideWithValue(launcher),
        shareServiceProvider.overrideWithValue(share),
        storeActionsProvider.overrideWithValue(stores),
        adServiceProvider.overrideWithValue(
          FakeAdService(config: kInstantAds, navigatorKey: rootNavigatorKey),
        ),
        exportClockProvider.overrideWithValue(() => kTestNow),
        debugToolsEnabledProvider.overrideWithValue(true),
      ],
      child: const ClientHuntApp(),
    ),
  );
  await settle(tester);
  final ProviderContainer container = ProviderScope.containerOf(
    tester.element(find.byType(ClientHuntApp)),
    listen: false,
  );
  return TestHarness(
    container: container,
    data: data,
    leads: leads,
    history: history,
    settings: settings,
    subscriptions: subscriptions,
    quota: quota,
    launcher: launcher,
    share: share,
    stores: stores,
    engine: engine,
  );
}

/// Pumps frames until the tree is idle. Fails loudly instead of hanging.
Future<void> settle(WidgetTester tester, {int rounds = 12}) async {
  for (int i = 0; i < rounds; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pumpAndSettle();
}

/// Scrolls [finder] into view in its scrollable, building it if it is lazy.
///
/// Settings and Filters are long lists and the Saved list chips are a horizontal
/// row: a widget can exist in the tree yet sit outside the viewport, where a tap
/// would miss it.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      240,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await tester.ensureVisible(finder.first);
  }
  await settle(tester);
}

/// Pumps until [predicate] holds, or returns false after [rounds] frames.
///
/// Streams (quota, saved counts) land a beat after the widget that reports them.
Future<bool> waitFor(
  WidgetTester tester,
  bool Function() predicate, {
  int rounds = 60,
}) async {
  for (int i = 0; i < rounds; i++) {
    if (predicate()) {
      return true;
    }
    await tester.pump(const Duration(milliseconds: 50));
  }
  return predicate();
}

/// Closes the software keyboard so a button under it can be tapped.
Future<void> dismissKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await settle(tester);
}

/// Switches the bottom-navigation tab by its label.
Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(AppBottomNav), matching: find.text(label)),
  );
  await settle(tester);
}

/// Fills both fields through their typeahead suggestions.
Future<void> enterSearch(
  WidgetTester tester, {
  String niche = 'Dentists',
  String city = 'Ahmedabad',
}) async {
  await tester.tap(find.byKey(const Key('home-niche-field')));
  await tester.pump();
  await tester.enterText(find.byKey(const Key('home-niche-field')), niche);
  await settle(tester);
  await tester.tap(
    find.byKey(ValueKey<String>('home-niche-suggestion-$niche')),
  );
  await settle(tester);

  await tester.tap(find.byKey(const Key('home-location-field')));
  await tester.pump();
  await tester.enterText(find.byKey(const Key('home-location-field')), city);
  await settle(tester);
  await tester.tap(find.byKey(ValueKey<String>('home-city-suggestion-$city')));
  await settle(tester);
}

/// Runs one Free search end to end: type, tap Find Leads, watch the test ad,
/// land on Results.
Future<void> runFreeSearch(
  WidgetTester tester, {
  String niche = 'Dentists',
  String city = 'Ahmedabad',
}) async {
  await enterSearch(tester, niche: niche, city: city);
  await tester.tap(find.byKey(const Key('home-find-leads')));
  await settle(tester);
  await tester.tap(find.text(AdsStrings.rewardedWatch));
  await settle(tester);
  await tester.tap(find.text(AdsStrings.testAdClose));
  await settle(tester);
}
