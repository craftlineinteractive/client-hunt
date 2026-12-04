import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_icons.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/features/export/export_page.dart';
import 'package:clienthunt/features/lead_detail/lead_detail_page.dart';
import 'package:clienthunt/features/pro/pro_page.dart';
import 'package:clienthunt/features/saved/saved_controller.dart';
import 'package:clienthunt/features/saved/saved_page.dart';
import 'package:clienthunt/features/saved/saved_state.dart';
import 'package:clienthunt/shared/widgets/app_chip.dart';
import 'package:clienthunt/shared/widgets/app_dialog.dart';
import 'package:clienthunt/shared/widgets/app_segmented_control.dart';
import 'package:clienthunt/shared/widgets/app_top_bar.dart';
import 'package:clienthunt/shared/widgets/lead_card.dart';
import 'package:clienthunt/shared/widgets/selection_action_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Saved screen against the real router, the fake store and the fakes.
///
/// These tests drive the screen the way a user does — chips, segments, menus,
/// sheets, cards, the selection bar — and never assert pixel values (goldens do
/// that).
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);
  const FakeAdConfig instantAds = FakeAdConfig(
    loadDelay: Duration.zero,
    showDelay: Duration.zero,
    useTestAdPage: false,
  );
  late DummyDataSet data;
  late FakeLeadRepository repository;
  late FakeContactLauncher launcher;

  setUp(() {
    appRouter.go(AppRoutes.search);
    data = DummyData.build(now: now);
    repository = FakeLeadRepository(
      data: data,
      latency: Duration.zero,
      clock: () => now,
    );
    launcher = FakeContactLauncher();
  });

  Future<void> pumpSaved(
    WidgetTester tester, {
    bool isPro = false,
    int? savedPreset,
    int listPreset = 4,
    List<Lead>? saved,
    List<LeadList>? lists,
    Size size = const Size(390, 900),
    double textScale = 1,
  }) async {
    if (savedPreset != null || saved != null) {
      repository.replaceSaved(
        leads: saved ?? DummyData.savedPreset(savedPreset ?? 0),
        lists: lists ?? DummyData.listsPreset(listPreset),
      );
    }
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    // Dispose any tree left by an earlier test (and its overlays).
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leadRepositoryProvider.overrideWithValue(repository),
          contactLauncherProvider.overrideWithValue(launcher),
          adServiceProvider.overrideWithValue(
            FakeAdService(config: instantAds, navigatorKey: rootNavigatorKey),
          ),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(
              isPro ? proEntitlements : freeEntitlements,
            ),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    appRouter.go(AppRoutes.saved);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  }

  SavedState readState(WidgetTester tester) {
    return ProviderScope.containerOf(
      tester.element(find.byType(SavedPage)),
      listen: false,
    ).read(savedControllerProvider);
  }

  SavedController controllerOf(WidgetTester tester) {
    return ProviderScope.containerOf(
      tester.element(find.byType(SavedPage)),
      listen: false,
    ).read(savedControllerProvider.notifier);
  }

  testWidgets('shows the total, the list chips and the status counts', (
    WidgetTester tester,
  ) async {
    // Wide enough for the five-segment status control at the 13 px minimum.
    await pumpSaved(tester, size: const Size(430, 900));

    expect(
      find.descendant(of: find.byType(AppTopBar), matching: find.text('128')),
      findsOneWidget,
    );
    expect(find.widgetWithText(AppChip, 'Hot leads'), findsOneWidget);
    expect(find.widgetWithText(AppChip, 'All'), findsWidgets);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('38'), findsOneWidget);
    expect(find.text('19'), findsOneWidget);
    expect(find.text('29'), findsOneWidget);
    expect(find.byType(LeadCard), findsWidgets);
  });

  testWidgets('a list chip narrows the cards and keeps every chip count', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);

    await tester.tap(find.widgetWithText(AppChip, 'Hot leads'));
    await tester.pumpAndSettle();

    expect(readState(tester).query.listId, 'list-hot');
    expect(readState(tester).leads, hasLength(14));
    expect(readState(tester).snapshot.countForList('list-cafes'), 22);
    expect(readState(tester).snapshot.totalSaved, 128);
  });

  testWidgets('below 360 dp the status control falls back to scrolling pills', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester, size: const Size(320, 800));

    expect(find.byType(AppSegmentedControl<LeadStatus?>), findsNothing);
    expect(find.widgetWithText(AppChip, 'New 42'), findsOneWidget);
  });

  testWidgets('below 360 dp the select-all label stays readable', (
    WidgetTester tester,
  ) async {
    // B9 saw "Sel…"; the short label is shown instead, while the accessible
    // name stays the full "Select all".
    await pumpSaved(tester, size: const Size(320, 800));
    final Finder label = find.byKey(const Key('saved-select-all-label'));
    expect(tester.widget<Text>(label).data, SavedStrings.allChip);
    expect(find.bySemanticsLabel(SavedStrings.selectAll), findsWidgets);
  });

  testWidgets('from 360 dp the select-all label is the full one', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);
    final Finder label = find.byKey(const Key('saved-select-all-label'));
    expect(tester.widget<Text>(label).data, SavedStrings.selectAll);
  });

  testWidgets('tapping a card opens Lead Detail with its id', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);
    final Lead first = readState(tester).leads.first;

    await tester.tap(find.byType(LeadCard).first);
    await tester.pumpAndSettle();

    expect(find.byType(LeadDetailPage), findsOneWidget);
    expect(find.text(first.name), findsWidgets);
  });

  testWidgets('long-press selects and shows the selection bar', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);

    await tester.longPress(find.byType(LeadCard).first);
    await tester.pumpAndSettle();

    expect(readState(tester).selectedCount, 1);
    expect(find.byType(SelectionActionBar), findsOneWidget);
    expect(find.textContaining('1'), findsWidgets);
    expect(find.byTooltip(SavedStrings.exportSelectedTooltip), findsOneWidget);
  });

  testWidgets('select all takes only the visible leads', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester, savedPreset: 5, listPreset: 0);

    await tester.tap(find.text(SavedStrings.selectAll).first);
    await tester.pumpAndSettle();
    expect(readState(tester).selectedCount, 5);
  });

  testWidgets('sorting keeps the selection', (WidgetTester tester) async {
    await pumpSaved(tester);
    controllerOf(tester).toggleSelect(readState(tester).leads.first.id);
    await tester.pump();

    await tester.tap(find.text(SavedStrings.sortRecentlySaved));
    await tester.pumpAndSettle();
    await tester.tap(find.text(SavedStrings.sortName).last);
    await tester.pumpAndSettle();

    expect(readState(tester).query.sort.name, 'nameAZ');
    expect(readState(tester).selectedCount, 1);
  });

  testWidgets('the filter sheet applies a tag and badges the toolbar', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);

    await tester.tap(find.byTooltip(SavedStrings.filterTooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppChip, 'Hot lead').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(SavedStrings.applyAction));
    await tester.pumpAndSettle();

    expect(readState(tester).query.tags, <String>{'Hot lead'});
    expect(readState(tester).snapshot.leads, isNotEmpty);
  });

  testWidgets('compact density draws one row per card', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);
    final double comfortable = tester
        .getSize(find.byType(LeadCard).first)
        .height;

    await tester.tap(find.byTooltip(SavedStrings.densityCompact));
    await tester.pumpAndSettle();

    expect(readState(tester).density, SavedDensity.compact);
    final double compact = tester.getSize(find.byType(LeadCard).first).height;
    expect(compact, lessThan(comfortable));
  });

  testWidgets('deleting asks with the exact copy, then deletes', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);
    await tester.longPress(find.byType(LeadCard).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(SavedStrings.deleteTooltip));
    await tester.pumpAndSettle();

    expect(find.text('Delete 1 lead?'), findsOneWidget);
    expect(
      find.text("Their notes and tags are deleted too. This can't be undone."),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(
        of: find.byType(AppDialog),
        matching: find.text(CommonStrings.delete),
      ),
    );
    await tester.pumpAndSettle();

    expect(readState(tester).snapshot.totalSaved, 127);
  });

  testWidgets('a contact action reports and offers Mark for a New lead', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);

    // Narrow to New first, so the first built card is a New lead.
    controllerOf(tester).setStatus(LeadStatus.newLead);
    await tester.pumpAndSettle();
    final Finder card = find.byType(LeadCard).first;
    await tester.tap(
      find.descendant(of: card, matching: find.byTooltip('Call')),
    );
    await tester.pumpAndSettle();

    expect(launcher.lastCall, isNotNull);
    expect(find.text(SavedStrings.markContactedQuestion), findsOneWidget);
    expect(find.text(SavedStrings.markAction), findsOneWidget);

    await tester.tap(find.text(SavedStrings.markAction));
    await tester.pumpAndSettle();

    expect(find.text(SavedStrings.markedContacted), findsOneWidget);
  });

  testWidgets('export hands the selected ids to the export route', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);
    await tester.longPress(find.byType(LeadCard).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(AppIcons.exportAll));
    await tester.pumpAndSettle();

    expect(find.byType(ExportPage), findsOneWidget);
    final ExportPage page = tester.widget<ExportPage>(find.byType(ExportPage));
    expect(page.args?.title, SavedStrings.title);
    expect(page.args?.selectedIds, hasLength(1));
  });

  testWidgets('no saved leads shows the first empty state', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester, savedPreset: 0, listPreset: 0);

    expect(find.text(SavedStrings.emptyTitle), findsOneWidget);
    expect(find.text(SavedStrings.emptyAction), findsOneWidget);
  });

  testWidgets('a filter with no matches shows the empty-filter state', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);
    controllerOf(tester).setTags(<String>{'No such tag'});
    await tester.pumpAndSettle();

    expect(find.text(SavedStrings.noResultsTitle), findsOneWidget);
    expect(find.text(SavedStrings.clearFilters), findsWidgets);
  });

  testWidgets('Free sees the near-limit note at 45 and the hard note at 50', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester, savedPreset: 45, listPreset: 0);
    expect(find.text('45 of 50 saved leads used'), findsOneWidget);

    await tester.tap(find.text(SavedStrings.buyPro));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ProPage>(find.byType(ProPage)).args.reason,
      LockReason.savedLeadLimitReached,
    );

    // Let the paywall's offer load finish before replacing the tree.
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    await pumpSaved(tester, savedPreset: 50, listPreset: 0);
    expect(
      find.textContaining('Free plan limit reached (50 saved leads)'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('over the Free cap every lead is kept and the note explains it', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester, savedPreset: 128);

    expect(readState(tester).limitState.name, 'overLimit');
    expect(find.textContaining('They are all kept'), findsOneWidget);
    expect(readState(tester).snapshot.totalSaved, 128);
  });

  testWidgets('Pro sees no limit note at 1000 saved leads', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester, isPro: true, savedPreset: 1000);

    expect(readState(tester).limitState.name, 'unlimited');
    expect(find.textContaining('saved leads used'), findsNothing);
    expect(find.textContaining('Free plan limit'), findsNothing);
    expect(readState(tester).snapshot.totalSaved, 1000);
  });

  testWidgets('the new-list sheet validates and creates', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester, savedPreset: 5, listPreset: 0);

    await tester.tap(find.widgetWithText(AppChip, SavedStrings.newList));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Hot leads!');
    await tester.pump();
    expect(find.text(SavedStrings.listNameInvalid), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Callbacks');
    await tester.pump();
    await tester.tap(find.text(SavedStrings.createListAction));
    await tester.pumpAndSettle();

    expect(
      readState(tester).lists.map((LeadList list) => list.name),
      contains('Callbacks'),
    );
    expect(readState(tester).query.listId, isNotNull);
  });

  testWidgets('system back clears the selection before leaving', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester);
    await tester.longPress(find.byType(LeadCard).first);
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(readState(tester).selectedCount, 0);
    expect(find.byType(SavedPage), findsOneWidget);
  });

  testWidgets('the 1000-lead store builds only a handful of cards', (
    WidgetTester tester,
  ) async {
    await pumpSaved(tester, savedPreset: 1000);

    expect(readState(tester).leads, hasLength(1000));
    final int built = find.byType(LeadCard).evaluate().length;
    expect(built, lessThan(15));
  });

  for (final double width in <double>[320, 360, 390, 411]) {
    testWidgets('nothing overflows at ${width.toInt()} dp and 1.3 text', (
      WidgetTester tester,
    ) async {
      await pumpSaved(tester, size: Size(width, 900), textScale: 1.3);
      expect(tester.takeException(), isNull);
    });
  }
}
