import 'dart:async';

import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/features/filters/filters_controller.dart';
import 'package:clienthunt/features/filters/filters_page.dart';
import 'package:clienthunt/features/filters/filters_state.dart';
import 'package:clienthunt/features/pro/pro_page.dart';
import 'package:clienthunt/shared/widgets/app_bottom_nav.dart';
import 'package:clienthunt/shared/widgets/app_button.dart';
import 'package:clienthunt/shared/widgets/app_dialog.dart';
import 'package:clienthunt/shared/widgets/app_segmented_control.dart';
import 'package:clienthunt/shared/widgets/bottom_action_bar.dart';
import 'package:clienthunt/shared/widgets/option_pill.dart';
import 'package:clienthunt/shared/widgets/pro_badge.dart';
import 'package:clienthunt/shared/widgets/toggle_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Filters screen against the real router, the fake store and the fakes.
void main() {
  const FakeAdConfig instantAds = FakeAdConfig(
    loadDelay: Duration.zero,
    showDelay: Duration.zero,
    useTestAdPage: false,
  );

  late DummyDataSet data;
  late FakeLeadRepository repository;

  setUp(() {
    appRouter.go(AppRoutes.search);
    data = DummyData.build(now: DateTime(2026, 11, 26, 9));
    repository = FakeLeadRepository(
      data: data,
      latency: Duration.zero,
      clock: () => DateTime(2026, 11, 26, 9),
    );
  });

  Future<Future<SearchFilters?>> open(
    WidgetTester tester, {
    bool isPro = false,
    SearchFilters initial = SearchFilters.defaults,
    Set<LeadSource> sources = const <LeadSource>{LeadSource.maps},
    Size size = const Size(390, 900),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(
              isPro ? proEntitlements : freeEntitlements,
            ),
          ),
          leadRepositoryProvider.overrideWithValue(repository),
          contactLauncherProvider.overrideWithValue(FakeContactLauncher()),
          adServiceProvider.overrideWithValue(
            FakeAdService(config: instantAds, navigatorKey: rootNavigatorKey),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pumpAndSettle();
    final BuildContext context = tester.element(find.byType(AppBottomNav));
    final Future<SearchFilters?> result = AppNavigator.openFilters(
      context,
      initial: initial,
      sources: sources,
    );
    await tester.pumpAndSettle();
    return result;
  }

  // The page scrolls: sections below the fold must be revealed before a test
  // can look at them.
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    // scrollUntilVisible only makes the target barely visible, where the sticky
    // action bar can cover it; centre it before a tap.
    await Scrollable.ensureVisible(finder.evaluate().first, alignment: 0.5);
    await tester.pumpAndSettle();
  }

  FiltersState stateOf(WidgetTester tester) {
    final FiltersPage page = tester.widget<FiltersPage>(
      find.byType(FiltersPage),
    );
    return ProviderScope.containerOf(
      tester.element(find.byType(FiltersPage)),
      listen: false,
    ).read(filtersControllerProvider(page.args));
  }

  testWidgets('renders every section in order with an empty bar', (
    WidgetTester tester,
  ) async {
    await open(tester);

    for (final String section in <String>[
      FiltersStrings.contact,
      FiltersStrings.businessQuality,
      FiltersStrings.keywords,
      FiltersStrings.area,
      FiltersStrings.results,
      FiltersStrings.cleanup,
    ]) {
      await reveal(tester, find.text(section));
      expect(find.text(section), findsOneWidget);
    }
    expect(find.text(FiltersStrings.noneActive), findsOneWidget);
    final AppButton apply = tester.widget<AppButton>(
      find.widgetWithText(AppButton, FiltersStrings.applyFilters),
    );
    expect(apply.onPressed, isNull, reason: 'Apply is disabled at defaults');
  });

  testWidgets('contact toggles edit the draft and enable Apply', (
    WidgetTester tester,
  ) async {
    await open(tester);

    final Finder row = find.widgetWithText(
      ToggleRow,
      FiltersStrings.hasWebsite,
    );
    await tester.tap(
      find.descendant(of: row, matching: find.byType(Switch)),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();

    expect(stateOf(tester).draft.hasWebsite, isTrue);
    expect(find.text(FiltersStrings.oneActive), findsOneWidget);
    final AppButton apply = tester.widget<AppButton>(
      find.widgetWithText(AppButton, FiltersStrings.applyFilters),
    );
    expect(apply.onPressed, isNotNull);
  });

  testWidgets('rating and review pills select and clear', (
    WidgetTester tester,
  ) async {
    await open(tester);

    await reveal(tester, find.text('4.0+'));
    await tester.tap(find.text('4.0+'));
    await tester.pumpAndSettle();
    expect(stateOf(tester).draft.minRating, 4);
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(OptionPillRow<double>, '4.0+'),
        matching: find.text(FiltersStrings.any),
      ),
    );
    await tester.pumpAndSettle();
    expect(stateOf(tester).draft.minRating, isNull);

    await reveal(tester, find.text('50+'));
    await tester.tap(find.text('50+'));
    await tester.pumpAndSettle();
    expect(stateOf(tester).draft.minReviews, 50);
  });

  testWidgets('the Maps-only note shows only for non-Maps sources', (
    WidgetTester tester,
  ) async {
    await open(tester);
    expect(find.text(FiltersStrings.mapsOnlyNote), findsNothing);
    appRouter.pop();
    await tester.pumpAndSettle();

    await open(
      tester,
      sources: <LeadSource>{LeadSource.maps, LeadSource.instagram},
    );
    expect(find.text(FiltersStrings.mapsOnlyNote), findsOneWidget);
  });

  testWidgets('keyword input reports validation and counts', (
    WidgetTester tester,
  ) async {
    await open(tester);

    await reveal(tester, find.text(FiltersStrings.keywords));
    expect(find.text('0 of 10'), findsNWidgets(2));
    await tester.enterText(find.byType(TextField).first, 'a');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text(FiltersStrings.keywordTooShort), findsOneWidget);
    expect(stateOf(tester).includeError, isNotNull);

    await tester.enterText(find.byType(TextField).first, 'dental');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(stateOf(tester).draft.mustInclude, <String>['dental']);
    expect(find.text('1 of 10'), findsOneWidget);
    expect(find.text(FiltersStrings.keywordTooShort), findsNothing);
  });

  testWidgets('the radius slider updates its pill and semantics', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await reveal(tester, find.byType(Slider));
    expect(find.text('25 km'), findsOneWidget);

    final Semantics slider = tester
        .widgetList<Semantics>(find.byType(Semantics))
        .firstWhere(
          (Semantics widget) =>
              widget.properties.label == FiltersStrings.radius,
        );
    expect(slider.properties.value, '25 km');
    expect(slider.properties.increasedValue, '30 km');
    expect(slider.properties.onIncrease, isNotNull);

    slider.properties.onIncrease!();
    await tester.pumpAndSettle();
    expect(stateOf(tester).draft.radiusKm, 30);
    expect(find.text('30 km'), findsOneWidget);
  });

  testWidgets('a locked max-results pill opens Pro and keeps the draft', (
    WidgetTester tester,
  ) async {
    await open(tester);

    await reveal(tester, find.text('200'));
    final Finder row = find.byType(OptionPillRow<int>);
    await tester.tap(
      find.descendant(of: row, matching: find.text('200')).first,
    );
    await tester.pumpAndSettle();

    expect(find.text(ProStrings.title), findsWidgets);
    expect(
      tester.widget<ProPage>(find.byType(ProPage)).args.reason,
      LockReason.maxResultsRequiresPro,
    );
    appRouter.pop();
    await tester.pumpAndSettle();

    expect(stateOf(tester).draft.maxResults, 50);
    expect(stateOf(tester).hasChanges, isFalse);
  });

  testWidgets('Free shows the locked depth and no-website controls', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await reveal(tester, find.text(FiltersStrings.noWebsite));

    final Finder noWebsiteRow = find.widgetWithText(
      ToggleRow,
      FiltersStrings.noWebsite,
    );
    final Opacity dim = tester.widget<Opacity>(
      find.ancestor(of: noWebsiteRow, matching: find.byType(Opacity)).first,
    );
    expect(dim.opacity, 0.4);
    expect(stateOf(tester).noWebsiteLockReason, isNotNull);

    await tester.tap(
      find.descendant(of: noWebsiteRow, matching: find.byType(Switch)),
    );
    await tester.pumpAndSettle();
    expect(find.text(ProStrings.title), findsWidgets);
    appRouter.pop();
    await tester.pumpAndSettle();

    await reveal(tester, find.text(FiltersStrings.deep));
    await tester.tap(find.text(FiltersStrings.deep));
    await tester.pumpAndSettle();
    expect(find.text(ProStrings.title), findsWidgets);
  });

  testWidgets('Apply returns the draft and closes the route', (
    WidgetTester tester,
  ) async {
    final Future<SearchFilters?> result = await open(tester);
    await reveal(tester, find.text('3.5+'));
    await tester.tap(find.text('3.5+'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(FiltersStrings.applyFilters));
    await tester.pumpAndSettle();

    expect(await result, isNotNull);
    expect((await result)!.minRating, 3.5);
    expect(find.byType(FiltersPage), findsNothing);
  });

  testWidgets('closing with changes asks, and Discard returns null', (
    WidgetTester tester,
  ) async {
    final Future<SearchFilters?> result = await open(tester);
    await reveal(tester, find.text('3.0+'));
    await tester.tap(find.text('3.0+'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(CommonStrings.closeTooltip));
    await tester.pumpAndSettle();

    expect(find.text(FiltersStrings.discardTitle), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text(FiltersStrings.keepEditing),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(FiltersPage), findsOneWidget);

    await tester.tap(find.byTooltip(CommonStrings.closeTooltip));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text(FiltersStrings.discardAction),
      ),
    );
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });

  testWidgets('closing without changes pops straight away', (
    WidgetTester tester,
  ) async {
    final Future<SearchFilters?> result = await open(tester);
    await tester.tap(find.byTooltip(CommonStrings.closeTooltip));
    await tester.pumpAndSettle();
    expect(find.text(FiltersStrings.discardTitle), findsNothing);
    expect(await result, isNull);
  });

  testWidgets('Reset returns to defaults and disables itself', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await reveal(tester, find.text('3.0+'));
    await tester.tap(find.text('3.0+'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(FiltersStrings.resetAction));
    await tester.pumpAndSettle();

    expect(stateOf(tester).draft, stateOf(tester).defaults);
    expect(find.text(FiltersStrings.noneActive), findsOneWidget);
  });

  testWidgets('a sanitized Free draft shows the unlocked values', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      initial: const SearchFilters(maxResults: 200, depth: SearchDepth.deep),
    );

    expect(stateOf(tester).draft.maxResults, 50);
    expect(stateOf(tester).draft.depth, SearchDepth.fast);
    expect(stateOf(tester).initial.maxResults, 200);
  });

  testWidgets('Pro opens the locked values without sanitizing', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      isPro: true,
      initial: const SearchFilters(maxResults: 200, depth: SearchDepth.deep),
    );

    expect(stateOf(tester).draft.maxResults, 200);
    expect(stateOf(tester).draft.depth, SearchDepth.deep);
    expect(find.byType(ProBadge), findsNothing);
  });

  testWidgets('the status toggle switches to Open now', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await reveal(tester, find.text(FiltersStrings.openNow));
    await tester.tap(find.text(FiltersStrings.openNow));
    await tester.pumpAndSettle();
    expect(stateOf(tester).draft.openStatus, OpenStatus.openNow);
    expect(
      tester
          .widget<AppSegmentedControl<OpenStatus>>(
            find.byType(AppSegmentedControl<OpenStatus>),
          )
          .selected,
      OpenStatus.openNow,
    );
  });

  testWidgets('the sort sheet selects an ordering', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await reveal(tester, find.text(FiltersStrings.sortBy));
    await tester.tap(find.text(FiltersStrings.sortBy));
    await tester.pumpAndSettle();
    await tester.tap(find.text(FiltersStrings.sortNameAZ));
    await tester.pumpAndSettle();
    expect(stateOf(tester).draft.sortBy, SortOption.name);
  });

  testWidgets('cleanup toggles flip their switches', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await reveal(tester, find.text(FiltersStrings.groupByCity));
    await tester.tap(
      find.descendant(
        of: find.widgetWithText(ToggleRow, FiltersStrings.groupByCity),
        matching: find.byType(Switch),
      ),
    );
    await tester.pumpAndSettle();
    expect(stateOf(tester).draft.groupByCity, isTrue);
    expect(find.text(FiltersStrings.oneActive), findsOneWidget);
  });

  testWidgets('the apply bar stays on screen with the keyboard open', (
    WidgetTester tester,
  ) async {
    await open(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();

    final Rect bar = tester.getRect(find.byType(BottomActionBar));
    expect(bar.bottom, lessThanOrEqualTo(900));
    expect(find.text(FiltersStrings.applyFilters), findsOneWidget);
  });

  for (final double width in <double>[320, 360, 390, 411]) {
    testWidgets('nothing overflows at ${width.toInt()} dp and 1.3 text', (
      WidgetTester tester,
    ) async {
      await open(tester, size: Size(width, 900), textScale: 1.3);
      expect(tester.takeException(), isNull);
    });
  }
}
