import 'dart:async';

import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/export_service.dart';
import 'package:clienthunt/domain/repositories/lead_search_engine.dart';
import 'package:clienthunt/features/export/export_controller.dart';
import 'package:clienthunt/features/export/export_page.dart';
import 'package:clienthunt/features/export/export_state.dart';
import 'package:clienthunt/features/pro/pro_page.dart';
import 'package:clienthunt/features/results/lead_session.dart';
import 'package:clienthunt/shared/widgets/app_bottom_nav.dart';
import 'package:clienthunt/shared/widgets/app_button.dart';
import 'package:clienthunt/shared/widgets/bottom_action_bar.dart';
import 'package:clienthunt/shared/widgets/empty_state.dart';
import 'package:clienthunt/shared/widgets/toggle_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Export screen against the real router and the fakes.
void main() {
  const FakeAdConfig instantAds = FakeAdConfig(
    loadDelay: Duration.zero,
    showDelay: Duration.zero,
    useTestAdPage: false,
  );

  late DummyDataSet data;
  late FakeLeadRepository repository;
  final DateTime now = DateTime(2026, 11, 29, 9);

  setUp(() {
    appRouter.go(AppRoutes.search);
    data = DummyData.build(now: now);
    repository = FakeLeadRepository(
      data: data,
      latency: Duration.zero,
      clock: () => now,
    );
  });

  ExportArgs argsFor(
    List<Lead> leads, {
    List<String> selectedIds = const <String>[],
    String title = 'Dentists in Ahmedabad',
  }) {
    return ExportArgs(
      title: title,
      leadIds: <String>[for (final Lead lead in leads) lead.id],
      selectedIds: selectedIds,
      resultCount: leads.length,
      withEmail: leads.where((Lead lead) => lead.hasEmail).length,
      withPhone: leads.where((Lead lead) => lead.hasPhone).length,
    );
  }

  Future<ExportArgs> open(
    WidgetTester tester, {
    List<Lead>? leads,
    List<String> selectedIds = const <String>[],
    bool isPro = false,
    FakeExportService? service,
    Size size = const Size(390, 900),
    double textScale = 1,
    ExportArgs? args,
    String? title,
  }) async {
    appRouter.go(AppRoutes.search);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final List<Lead> pool = leads ?? data.dentistResults;
    final ExportArgs resolvedArgs =
        args ??
        argsFor(
          pool,
          selectedIds: selectedIds,
          title: title ?? 'Dentists in Ahmedabad',
        );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(
              isPro ? proEntitlements : freeEntitlements,
            ),
          ),
          leadRepositoryProvider.overrideWithValue(repository),
          exportServiceProvider.overrideWithValue(
            service ?? const FakeExportService(latency: Duration.zero),
          ),
          exportClockProvider.overrideWithValue(() => now),
          contactLauncherProvider.overrideWithValue(FakeContactLauncher()),
          adServiceProvider.overrideWithValue(
            FakeAdService(config: instantAds, navigatorKey: rootNavigatorKey),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pumpAndSettle();

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(AppBottomNav)),
      listen: false,
    );
    container
        .read(leadSessionProvider.notifier)
        .set(
          LeadSession(
            request: const SearchRequest(
              id: 'export-page-test',
              query: SearchQuery(
                niches: <String>['Dentists'],
                locations: <String>['Ahmedabad'],
              ),
            ),
            leads: pool,
            status: LeadSessionStatus.completed,
          ),
        );

    unawaited(
      AppNavigator.openExport(
        tester.element(find.byType(AppBottomNav)),
        args: resolvedArgs,
      ),
    );
    await tester.pumpAndSettle();
    return resolvedArgs;
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      240,
      scrollable: find.byType(Scrollable).first,
    );
    await Scrollable.ensureVisible(finder.evaluate().first, alignment: 0.5);
    await tester.pumpAndSettle();
  }

  ExportState stateOf(WidgetTester tester) {
    final ExportPage page = tester.widget<ExportPage>(find.byType(ExportPage));
    return ProviderScope.containerOf(
      tester.element(find.byType(ExportPage)),
      listen: false,
    ).read(exportControllerProvider(page.args ?? ExportPage.emptyArgs));
  }

  testWidgets('renders the scope counts and the CSV defaults', (
    WidgetTester tester,
  ) async {
    await open(tester);

    expect(find.text('42'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    expect(find.text('40'), findsOneWidget);
    expect(find.text('CSV'), findsOneWidget);
    expect(find.text('Excel'), findsOneWidget);
    expect(find.text('PDF'), findsOneWidget);
    expect(find.text('VCF'), findsOneWidget);
    expect(find.text(ExportStrings.exportLabel('CSV')), findsOneWidget);
    await reveal(tester, find.text(ExportStrings.legal));
    expect(find.textContaining('42 leads ·'), findsOneWidget);
    expect(find.textContaining('5 columns'), findsOneWidget);
    expect(find.text(ExportStrings.legal), findsOneWidget);
  });

  testWidgets('choosing a scope changes the summary', (
    WidgetTester tester,
  ) async {
    await open(tester);

    await tester.tap(find.text(ExportScope.onlyWithEmail.displayName));
    await tester.pumpAndSettle();

    expect(stateOf(tester).scope, ExportScope.onlyWithEmail);
    await reveal(tester, find.text(ExportStrings.legal));
    expect(find.textContaining('31 leads ·'), findsOneWidget);
  });

  testWidgets('Selected only is disabled with no selection', (
    WidgetTester tester,
  ) async {
    await open(tester);

    await tester.tap(find.text(ExportScope.selectedOnly.displayName));
    await tester.pumpAndSettle();

    expect(stateOf(tester).scope, ExportScope.allLeads);
  });

  testWidgets('selected visits open on Selected only', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      selectedIds: <String>[
        for (final Lead lead in data.dentistResults.take(5)) lead.id,
      ],
    );

    expect(stateOf(tester).scope, ExportScope.selectedOnly);
    await reveal(tester, find.text(ExportStrings.legal));
    expect(find.textContaining('5 leads ·'), findsOneWidget);
  });

  testWidgets('a column chip adds a column and the count follows', (
    WidgetTester tester,
  ) async {
    await open(tester);

    await reveal(tester, find.text(ExportColumn.category.displayName));
    await tester.tap(find.text(ExportColumn.category.displayName));
    await tester.pumpAndSettle();

    expect(stateOf(tester).columns.contains(ExportColumn.category), isTrue);
    await reveal(tester, find.text(ExportStrings.legal));
    expect(find.textContaining('6 columns'), findsOneWidget);
  });

  testWidgets('the Social links chip opens Pro on Free without changing it', (
    WidgetTester tester,
  ) async {
    await open(tester);

    await reveal(tester, find.text(ExportColumn.socialLinks.displayName));
    await tester.tap(find.text(ExportColumn.socialLinks.displayName));
    await tester.pumpAndSettle();

    expect(find.text(ProStrings.title), findsWidgets);
    expect(
      tester.widget<ProPage>(find.byType(ProPage)).args.reason,
      LockReason.socialProfilesRequirePro,
    );
    appRouter.pop();
    await tester.pumpAndSettle();
    expect(stateOf(tester).columns.contains(ExportColumn.socialLinks), isFalse);
  });

  testWidgets('file names strip the matching extension', (
    WidgetTester tester,
  ) async {
    await open(tester);

    final Finder field = find.byType(TextField);
    await reveal(tester, field);
    await tester.enterText(field, 'my-list.csv');
    await tester.pump();

    expect(stateOf(tester).fileName, 'my-list');
    expect(find.text('.csv'), findsWidgets);
  });

  testWidgets('invalid file names disable Export and show plain copy', (
    WidgetTester tester,
  ) async {
    await open(tester);

    final Finder field = find.byType(TextField);
    await reveal(tester, field);
    await tester.enterText(field, 'bad/name');
    await tester.pumpAndSettle();

    expect(find.text(ExportStrings.fileNameInvalid), findsOneWidget);
    final AppButton button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, ExportStrings.exportLabel('CSV')),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('VCF writes contacts, explains itself and omits the count', (
    WidgetTester tester,
  ) async {
    await open(tester);

    await tester.tap(find.text('VCF'));
    await tester.pumpAndSettle();

    expect(stateOf(tester).format, ExportFormat.vcf);
    expect(find.text(ExportStrings.contactsInfo), findsOneWidget);
    await reveal(tester, find.text(ExportStrings.legal));
    expect(find.textContaining('42 leads ·'), findsOneWidget);
    expect(find.textContaining('VCF'), findsWidgets);
    expect(find.textContaining('columns'), findsNothing);

    final ToggleRow headerRow = tester.widget<ToggleRow>(
      find.widgetWithText(ToggleRow, ExportStrings.headerRow),
    );
    expect(headerRow.isEnabled, isFalse);
  });

  testWidgets('quick copy writes unique contacts and confirms', (
    WidgetTester tester,
  ) async {
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (MethodCall call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard =
              (call.arguments as Map<Object?, Object?>)['text'] as String?;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await open(tester);
    final int emails = stateOf(tester).emailCopyCount;
    final Finder button = find.text(ExportStrings.copyEmailsCount(emails));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(clipboard, isNotNull);
    expect(clipboard!.split('\n'), hasLength(emails));
    expect(find.text(ExportStrings.copiedToast), findsOneWidget);
  });

  testWidgets('a successful export shows the file with a Share action', (
    WidgetTester tester,
  ) async {
    await open(tester);

    await tester.tap(find.text(ExportStrings.exportLabel('CSV')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Exported 42 leads as dentists-ahmedabad-leads-'),
      findsOneWidget,
    );
    expect(find.text(ExportStrings.shareAction), findsOneWidget);
  });

  testWidgets('the run shows progress and blocks the buttons', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      service: const FakeExportService(latency: Duration(milliseconds: 300)),
    );

    await tester.tap(find.text(ExportStrings.exportLabel('CSV')));
    await tester.pump(const Duration(milliseconds: 40));

    final AppButton button = tester.widget<AppButton>(
      find.widgetWithText(AppButton, ExportStrings.exportLabel('CSV')),
    );
    expect(button.isLoading, isTrue);
    expect(button.onPressed, isNull);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.textContaining('Exported 42 leads'), findsOneWidget);
  });

  testWidgets('a failure keeps the screen and offers Retry', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      service: const FakeExportService(
        latency: Duration.zero,
        failure: ExportFailureKind.diskFull,
      ),
    );

    await tester.tap(find.text(ExportStrings.exportLabel('CSV')));
    await tester.pumpAndSettle();

    expect(find.text(ExportStrings.exportFailedBody), findsOneWidget);
    expect(find.text(CommonStrings.retry), findsOneWidget);
    expect(find.byType(ExportPage), findsOneWidget);
  });

  testWidgets('an unresolved pool shows the empty state and no bar', (
    WidgetTester tester,
  ) async {
    await open(
      tester,
      args: const ExportArgs(
        title: 'Cold start',
        leadIds: <String>['missing-1', 'missing-2'],
      ),
    );

    expect(find.text(ExportStrings.emptyTitle), findsOneWidget);
    expect(find.byType(EmptyState), findsOneWidget);
    expect(find.byType(BottomActionBar), findsNothing);
  });

  testWidgets('1000 leads open without listing them', (
    WidgetTester tester,
  ) async {
    final List<Lead> leads = DummyData.largeSaved();
    await open(tester, leads: leads, title: 'Large saved list');
    await reveal(tester, find.text(ExportStrings.legal));

    expect(find.textContaining('1000 leads ·'), findsOneWidget);
    expect(find.byType(ExportPage), findsOneWidget);
  });

  for (final Size size in <Size>[
    const Size(320, 720),
    const Size(360, 800),
    const Size(390, 844),
    const Size(411, 866),
  ]) {
    testWidgets('nothing overflows at ${size.width.toInt()} dp and 1.3 text', (
      WidgetTester tester,
    ) async {
      await open(tester, size: size, textScale: 1.3);
      await reveal(tester, find.text(ExportStrings.copyCaption));

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the file-name field keeps the keyboard usable', (
    WidgetTester tester,
  ) async {
    await open(tester, size: const Size(360, 720), textScale: 1.3);

    final Finder field = find.byType(TextField);
    await reveal(tester, field);
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.enterText(field, 'clinics');
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(stateOf(tester).fileName, 'clinics');
  });

  testWidgets('closing after an export is allowed', (
    WidgetTester tester,
  ) async {
    await open(tester);
    await tester.tap(find.text(ExportStrings.exportLabel('CSV')));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip(CommonStrings.closeTooltip));
    await tester.pumpAndSettle();

    expect(find.byType(ExportPage), findsNothing);
    expect(find.byType(AppBottomNav), findsOneWidget);
  });

  testWidgets('the app bar keeps its title and shows the pool as a subtitle', (
    WidgetTester tester,
  ) async {
    final ExportArgs args = await open(tester);

    expect(find.text(ExportStrings.title), findsOneWidget);
    expect(
      find.text(ExportStrings.poolLine(args.title, args.leadIds.length)),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
