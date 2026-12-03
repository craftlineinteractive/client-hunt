import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/saved/saved_query.dart';
import 'package:clienthunt/features/home/home_controller.dart';
import 'package:clienthunt/features/home/home_state.dart';
import 'package:clienthunt/features/saved/saved_controller.dart';
import 'package:clienthunt/shared/widgets/app_checkbox.dart';
import 'package:clienthunt/shared/widgets/lead_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'support/app_harness.dart';

/// On-device smoke flows: the real widgets, the real router, real taps and real
/// scrolling, with the fakes configured for speed and determinism (no latency,
/// a zero-countdown test ad, a fixed clock, fresh in-memory stores per flow).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Leaving Results can ask for an interstitial; with the test page it appears
  /// instantly. Closing it keeps the flow moving.
  Future<void> dismissAdIfShown(WidgetTester tester) async {
    final Finder close = find.text(AdsStrings.testAdClose);
    if (close.evaluate().isNotEmpty) {
      await tester.tap(close);
      await settle(tester);
    }
  }

  /// Presses the pushed screen's leading button: back, or close on Filters.
  Future<void> leavePage(WidgetTester tester) async {
    final Finder close = find.byTooltip(CommonStrings.closeTooltip);
    final Finder back = find.byTooltip('Go back');
    await tester.tap(close.evaluate().isNotEmpty ? close.last : back.last);
    await settle(tester);
    await dismissAdIfShown(tester);
  }

  /// The checkbox inside the first lead card, never the header's Select all.
  Finder firstLeadCheckbox() => find.descendant(
    of: find.byType(LeadCard).first,
    matching: find.byType(AppCheckbox),
  );

  /// Selects the first Saved lead through its checkbox, waiting out any snackbar
  /// that would swallow the press.
  Future<void> selectFirstLead(WidgetTester tester) async {
    await waitFor(
      tester,
      () => find.byType(SnackBar).evaluate().isEmpty,
      rounds: 140,
    );
    // A previous bulk action can leave its selection in place.
    if (find.byTooltip(SavedStrings.tagTooltip).evaluate().isEmpty) {
      await tester.tap(firstLeadCheckbox());
      await settle(tester);
    }
  }

  testWidgets('1. cold start and tabs keep each tab\'s state', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);

    expect(find.text(HomeStrings.question), findsOneWidget);
    expect(find.text('Search'), findsWidgets);
    expect(find.text('Saved'), findsWidgets);
    expect(find.text('Settings'), findsWidgets);

    // Type into the form, leave the tab, come back: the text is still there.
    await tester.tap(find.byKey(const Key('home-niche-field')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('home-niche-field')),
      'Dentists',
    );
    await settle(tester);

    await openTab(tester, 'Saved');
    expect(find.text(SavedStrings.title), findsWidgets);
    await openTab(tester, 'Search');

    final Iterable<String> texts = tester
        .widgetList<EditableText>(find.byType(EditableText))
        .map((EditableText field) => field.controller.text);
    expect(texts, contains('Dentists'));
  });

  testWidgets('2. free search runs the rewarded ad and spends one search', (
    WidgetTester tester,
  ) async {
    final TestHarness harness = await pumpApp(tester);
    expect(harness.remainingSearches, 3);

    await enterSearch(tester);
    await tester.tap(find.byKey(const Key('home-find-leads')));
    await settle(tester);

    // The rewarded opt-in, then the labelled test ad.
    expect(find.text(AdsStrings.rewardedTitle), findsOneWidget);
    await tester.tap(find.text(AdsStrings.rewardedWatch));
    await settle(tester);
    expect(find.text(AdsStrings.testAdLabel.toUpperCase()), findsOneWidget);
    await tester.tap(find.text(AdsStrings.testAdClose));
    await settle(tester);

    // Results: 42 leads, 31 with email, 40 with phone.
    expect(find.text(ResultsStrings.statsLeads), findsOneWidget);
    expect(find.text('42'), findsWidgets);
    expect(find.text('31'), findsWidgets);
    expect(find.text('40'), findsWidgets);

    // The completion spent one search.
    expect(harness.quota.remainingToday, 2, reason: 'the search was spent');

    // Back on Home the quota chip reports the same number.
    await leavePage(tester);
    expect(
      await waitFor(
        tester,
        () => find.textContaining('2/5 free today').evaluate().isNotEmpty,
      ),
      isTrue,
    );
  });

  testWidgets('3. Lead Detail saves the note, tag and status', (
    WidgetTester tester,
  ) async {
    final TestHarness harness = await pumpApp(tester);
    await runFreeSearch(tester);

    final Lead first = harness.data.dentistResults.first;
    await tester.tap(
      find
          .descendant(
            of: find.byKey(ValueKey<String>(first.id)),
            matching: find.text(first.name),
          )
          .first,
    );
    await settle(tester);
    expect(find.text(LeadDetailStrings.title), findsWidgets);

    await scrollTo(tester, find.byKey(const Key('lead-detail-note')));
    await tester.tap(find.byKey(const Key('lead-detail-note')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('lead-detail-note')),
      'Called on Monday',
    );
    await settle(tester);
    await dismissKeyboard(tester);

    await scrollTo(tester, find.text(LeadDetailStrings.addTag));
    await tester.tap(find.text(LeadDetailStrings.addTag));
    await settle(tester);
    await tester.enterText(
      find.byKey(const Key('lead-detail-tag-field')),
      'priority',
    );
    await settle(tester);
    // Submitting from the keyboard closes the sheet even when the field sits
    // under the software keyboard on a device.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    expect(
      await waitFor(
        tester,
        () => find.byKey(const Key('lead-detail-tag-field')).evaluate().isEmpty,
      ),
      isTrue,
      reason: 'the tag sheet closed after a valid tag',
    );

    await scrollTo(tester, find.text(LeadStatus.contacted.displayName));
    await tester.tap(find.text(LeadStatus.contacted.displayName));
    await settle(tester);

    await leavePage(tester);
    await leavePage(tester);
    await openTab(tester, 'Saved');

    final SavedSnapshot saved = await harness.leads
        .watchSaved(const SavedQuery())
        .first;
    final Lead? stored = saved.leads
        .where((Lead lead) => lead.id == first.id)
        .firstOrNull;
    expect(stored, isNotNull);
    expect(stored!.note, 'Called on Monday');
    expect(stored.status, LeadStatus.contacted);
    expect(stored.tags, contains('priority'));
    await scrollTo(tester, find.text(first.name));
    expect(find.text(first.name), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('4. Saved creates a list, tags, filters and deletes', (
    WidgetTester tester,
  ) async {
    final TestHarness harness = await pumpApp(tester, pro: true);
    await openTab(tester, 'Saved');
    final int initialSaved = harness.container
        .read(savedControllerProvider)
        .snapshot
        .totalSaved;
    expect(initialSaved, greaterThan(0));

    // A new list: the chip is the last one in a horizontal row.
    await scrollTo(tester, find.text(SavedStrings.newList));
    await tester.tap(find.text(SavedStrings.newList));
    await settle(tester);
    await tester.enterText(find.byType(EditableText).last, 'Ahmedabad clinics');
    await settle(tester);
    await dismissKeyboard(tester);
    await tester.tap(find.text(SavedStrings.createListAction));
    await settle(tester);

    // Creating a list selects it; go back to All so the seeded leads are shown.
    // The lists row draws its label and count separately, so an exact "All"
    // is that chip and never the status chip ("All 128").
    await scrollTo(tester, find.text(SavedStrings.allChip));
    await tester.tap(find.text(SavedStrings.allChip).first);
    await settle(tester);

    // Select one lead with a long press, then add it to the new list.
    await selectFirstLead(tester);
    await tester.tap(find.byTooltip(SavedStrings.addToListTooltip));
    await settle(tester);
    await tester.tap(find.text('Ahmedabad clinics').last);
    await settle(tester);
    final List<LeadList> lists = await harness.leads.watchLists().first;
    expect(
      lists.any((LeadList list) => list.name == 'Ahmedabad clinics'),
      isTrue,
    );

    // Bulk tag the same lead.
    await selectFirstLead(tester);
    await tester.tap(find.byTooltip(SavedStrings.tagTooltip));
    await settle(tester);
    await tester.enterText(find.byType(EditableText).last, 'vip');
    await settle(tester);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await settle(tester);
    final SavedSnapshot tagged = await harness.leads
        .watchSaved(const SavedQuery())
        .first;
    expect(
      tagged.leads.any((Lead lead) => lead.tags.contains('vip')),
      isTrue,
      reason: 'the bulk tag reached the store',
    );

    // Filter by status, then back to All.
    // Leave selection mode: the action bar covers the filters.
    if (find.byTooltip(SavedStrings.tagTooltip).evaluate().isNotEmpty) {
      await tester.tap(firstLeadCheckbox());
      await settle(tester);
    }
    // Filter chips carry their count ("Contacted 12"), so match that shape.
    final Finder contactedChip = find.textContaining(
      '${LeadStatus.contacted.displayName} ',
    );
    await scrollTo(tester, contactedChip);
    await tester.tap(contactedChip.first);
    await settle(tester);
    expect(
      harness.container.read(savedControllerProvider).query.status,
      LeadStatus.contacted,
    );
    final Finder allStatusChip = find.textContaining(
      '${SavedStrings.allChip} ',
    );
    await scrollTo(tester, allStatusChip);
    await tester.tap(allStatusChip.first);
    await settle(tester);

    // Delete one lead with confirmation.
    await selectFirstLead(tester);
    await tester.tap(find.byTooltip(SavedStrings.deleteTooltip));
    await settle(tester);
    await tester.tap(find.text(CommonStrings.delete));
    await settle(tester);
    final int afterDelete = harness.container
        .read(savedControllerProvider)
        .snapshot
        .totalSaved;
    expect(afterDelete, initialSaved - 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('5. Filters gate opens Pro, unlocks and re-sanitizes', (
    WidgetTester tester,
  ) async {
    final TestHarness harness = await pumpApp(tester);

    await tester.tap(find.byKey(const Key('home-filters-button')));
    await settle(tester);
    expect(find.text(FiltersStrings.noneActive), findsOneWidget);

    // 100 results is Pro-only: it opens the paywall with that reason.
    await scrollTo(tester, find.text('100'));
    await tester.tap(find.text('100').first);
    await settle(tester);
    expect(find.text(ProStrings.reasonMoreResults), findsOneWidget);

    await tester.tap(find.text(ProStrings.planYearly));
    await settle(tester);
    await scrollTo(tester, find.text(ProStrings.continueLabel));
    await tester.tap(find.text(ProStrings.continueLabel));
    await settle(tester);
    await tester.tap(find.byKey(const Key('pro-done')));
    await settle(tester);
    await dismissAdIfShown(tester);

    // Back on Filters: the cap is selectable and applies.
    await scrollTo(tester, find.text('100'));
    await tester.tap(find.text('100').first);
    await settle(tester);
    await tester.tap(find.text(FiltersStrings.applyFilters));
    await settle(tester);
    expect(harness.homeFilters.maxResults, 100);

    // Home's Pro-only social source unlocks.
    await tester.tap(find.text(LeadSource.instagram.displayName));
    await settle(tester);
    expect(
      harness.container.read(homeControllerProvider).sources,
      contains(LeadSource.instagram),
    );

    // Back to Free: the form keeps its values but re-sanitizes the plan locks.
    harness.subscriptions.setPro(false);
    await settle(tester);
    expect(harness.isPro, isFalse);
    final HomeState home = harness.container.read(homeControllerProvider);
    expect(home.sources, <LeadSource>{LeadSource.maps});
    expect(home.filters.maxResults, 50);
  });

  testWidgets('6. Export writes an Excel file and offers Share', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await runFreeSearch(tester);

    // Select one lead, then open Export from the more menu.
    await tester.tap(find.byType(AppCheckbox).first);
    await settle(tester);
    await tester.tap(find.byTooltip(CommonStrings.moreTooltip));
    await settle(tester);
    await tester.tap(find.text(ResultsStrings.export));
    await settle(tester);

    expect(find.text(ExportStrings.title), findsOneWidget);
    expect(
      find.textContaining(ExportStrings.poolLine('Dentists in Ahmedabad', 42)),
      findsOneWidget,
    );

    await scrollTo(tester, find.text(ExportFormat.xlsx.displayName));
    await tester.tap(find.text(ExportFormat.xlsx.displayName));
    await settle(tester);
    await scrollTo(tester, find.byType(EditableText).first);
    await tester.enterText(find.byType(EditableText).first, 'my-leads');
    await settle(tester);
    await tester.tap(find.text(ExportStrings.exportLabel('Excel')));
    await settle(tester);

    expect(find.textContaining('Exported'), findsOneWidget);
    expect(find.text(ExportStrings.shareAction), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('7. Settings theme, defaults, clears and stable subscription', (
    WidgetTester tester,
  ) async {
    final TestHarness harness = await pumpApp(tester);
    final bool wasPro = harness.isPro;
    final int searchesBefore = harness.quota.remainingToday;

    await openTab(tester, 'Settings');
    expect(find.text(SettingsStrings.proCardTitle), findsOneWidget);

    // Theme to Dark and back.
    await tester.tap(find.text(SettingsStrings.themeDark));
    await settle(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    await tester.tap(find.text(SettingsStrings.themeLight));
    await settle(tester);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    // A default the Free plan allows.
    await scrollTo(tester, find.text(SettingsStrings.maxResults).first);
    await tester.tap(find.text(SettingsStrings.maxResults).first);
    await settle(tester);
    await tester.tap(find.text('25').first);
    await settle(tester);
    expect(harness.settings.value.maxResults, 25);

    // Clear search history: Home's Recent block goes.
    await scrollTo(tester, find.text(SettingsStrings.clearSearchHistory));
    await tester.tap(find.text(SettingsStrings.clearSearchHistory));
    await settle(tester);
    await tester.tap(find.text(HomeStrings.clearRecentConfirm));
    await settle(tester);
    await openTab(tester, 'Search');
    expect(find.byKey(const Key('home-recent')), findsNothing);

    // Clear saved leads: Saved empties.
    await openTab(tester, 'Settings');
    await scrollTo(tester, find.text(SettingsStrings.clearSavedLeads));
    await tester.tap(find.text(SettingsStrings.clearSavedLeads));
    await settle(tester);
    await tester.tap(find.text(SettingsStrings.clearSavedConfirm));
    await settle(tester);
    await openTab(tester, 'Saved');
    expect(find.text(SavedStrings.emptyTitle), findsOneWidget);

    // The clears never touch the subscription or the quota.
    expect(harness.isPro, wasPro);
    expect(harness.quota.remainingToday, searchesBefore);
  });

  testWidgets('8. filter count: Home badge == Filters caption, Reset is zero', (
    WidgetTester tester,
  ) async {
    final TestHarness harness = await pumpApp(tester, pro: true);

    await openTab(tester, 'Settings');
    await scrollTo(tester, find.text(SettingsStrings.maxResults).first);
    await tester.tap(find.text(SettingsStrings.maxResults).first);
    await settle(tester);
    await tester.tap(find.text('100').first);
    await settle(tester);
    await scrollTo(tester, find.text(SettingsStrings.defaultSources));
    await tester.tap(find.text(SettingsStrings.defaultSources));
    await settle(tester);
    await tester.tap(find.text(LeadSource.instagram.displayName));
    await settle(tester);
    await tester.tap(find.text(CommonStrings.done));
    await settle(tester);
    await openTab(tester, 'Search');

    expect(harness.homeFilters.maxResults, 100);

    await tester.tap(find.byKey(const Key('home-filters-button')));
    await settle(tester);
    expect(find.text(FiltersStrings.noneActive), findsOneWidget);
    await leavePage(tester);

    // One quick toggle must show the same count on both surfaces.
    await tester.tap(find.text('Website').last);
    await settle(tester);
    expect(
      find.descendant(
        of: find.byKey(const Key('home-filters-button')),
        matching: find.text('1'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('home-filters-button')));
    await settle(tester);
    expect(find.text(FiltersStrings.oneActive), findsOneWidget);
    await tester.tap(find.text(FiltersStrings.resetAction));
    await settle(tester);
    expect(find.text(FiltersStrings.noneActive), findsOneWidget);
    await leavePage(tester);

    expect(tester.takeException(), isNull);
  });
}
