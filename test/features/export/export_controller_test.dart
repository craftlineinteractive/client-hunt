import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/export/export_file_name.dart';
import 'package:clienthunt/domain/export/export_planner.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/contact_launcher.dart';
import 'package:clienthunt/domain/repositories/export_service.dart';
import 'package:clienthunt/domain/repositories/lead_search_engine.dart';
import 'package:clienthunt/features/export/export_controller.dart';
import 'package:clienthunt/features/export/export_preferences.dart';
import 'package:clienthunt/features/export/export_state.dart';
import 'package:clienthunt/features/results/lead_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Export controller: scope, cleanup, columns, file name, export, share and
/// copy, all without a widget.
void main() {
  final DateTime now = DateTime(2026, 11, 29, 9);
  late DummyDataSet data;

  setUp(() {
    data = DummyData.build(now: now);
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

  ProviderContainer build({
    required ExportArgs args,
    List<Lead>? leads,
    bool isPro = false,
    FakeExportService? service,
    FakeShareService? share,
  }) {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        entitlementsProvider.overrideWith(
          (Ref ref) => Stream<Entitlements>.value(
            isPro ? proEntitlements : freeEntitlements,
          ),
        ),
        exportClockProvider.overrideWithValue(() => now),
        exportServiceProvider.overrideWithValue(
          service ?? const FakeExportService(latency: Duration.zero),
        ),
        shareServiceProvider.overrideWithValue(share ?? FakeShareService()),
        leadRepositoryProvider.overrideWithValue(
          FakeLeadRepository(
            data: data,
            latency: Duration.zero,
            clock: () => now,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final List<Lead> sessionLeads = leads ?? data.dentistResults;
    container
        .read(leadSessionProvider.notifier)
        .set(
          LeadSession(
            request: const SearchRequest(
              id: 'export-test',
              query: SearchQuery(
                niches: <String>['Dentists'],
                locations: <String>['Ahmedabad'],
              ),
            ),
            leads: sessionLeads,
            status: LeadSessionStatus.completed,
          ),
        );
    return container;
  }

  Future<(ExportController, ExportState, List<ExportUiEvent>)> open(
    ProviderContainer container,
    ExportArgs args,
  ) async {
    final provider = exportControllerProvider(args);
    container.listen<ExportState>(provider, (_, _) {});
    final List<ExportUiEvent> events = <ExportUiEvent>[];
    final sub = container.read(provider.notifier).events.listen(events.add);
    addTearDown(sub.cancel);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    return (
      container.read(provider.notifier),
      container.read(provider),
      events,
    );
  }

  test('opens on the selection when there is one', () async {
    final ExportArgs args = argsFor(
      data.dentistResults,
      selectedIds: <String>[
        for (final Lead lead in data.dentistResults.take(5)) lead.id,
      ],
    );
    final ProviderContainer container = build(args: args);
    final (ExportController controller, ExportState state, _) = await open(
      container,
      args,
    );

    expect(state.scope, ExportScope.selectedOnly);
    expect(state.selectedCount, 5);
    expect(state.poolCount, 42);
    expect(state.plan.leadCount, 5);
    expect(controller.leave(), isFalse);
  });

  test('opens on All leads without a selection', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(args: args);
    final (_, ExportState state, _) = await open(container, args);

    expect(state.scope, ExportScope.allLeads);
    expect(state.poolCount, 42);
    expect(state.plan.leadCount, 42);
    expect(state.withEmailCount, 31);
    expect(state.withPhoneCount, 40);
    expect(state.countFor(ExportScope.selectedOnly), 0);
  });

  test('missing ids resolve to the empty state', () async {
    const ExportArgs args = ExportArgs(
      title: 'Cold start',
      leadIds: <String>['missing-1', 'missing-2'],
    );
    final ProviderContainer container = build(args: args);
    final (_, ExportState state, _) = await open(container, args);

    expect(state.isResolving, isFalse);
    expect(state.poolCount, 0);
    expect(state.hasLeads, isFalse);
    expect(state.canExport, isFalse);
  });

  test('Selected only at zero is refused', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(args: args);
    final (
      ExportController controller,
      ExportState state,
      List<ExportUiEvent> events,
    ) = await open(
      container,
      args,
    );

    controller.setScope(ExportScope.selectedOnly);
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.scope, ExportScope.allLeads);
    expect(
      events.whereType<ExportMessage>().single.text,
      ExportStrings.selectedOnlyDisabled,
    );
    expect(state.plan.leadCount, 42);
  });

  test('format and columns rebuild the plan', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(args: args);
    final (ExportController controller, _, _) = await open(container, args);

    controller.setFormat(ExportFormat.vcf);
    expect(controller.state.format, ExportFormat.vcf);
    expect(controller.state.plan.columns, ExportPlanner.contactColumns);
    expect(controller.state.plan.table.headers, isEmpty);
    expect(controller.state.plan.columnCount, 5);

    controller.setFormat(ExportFormat.xlsx);
    expect(controller.state.plan.table.headers, isNotEmpty);
    expect(controller.state.plan.columnCount, 5);
  });

  test('Social links opens the paywall on Free and toggles on Pro', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer free = build(args: args);
    final (
      ExportController freeController,
      ExportState freeState,
      List<ExportUiEvent> events,
    ) = await open(
      free,
      args,
    );
    expect(freeState.columns.contains(ExportColumn.socialLinks), isFalse);

    freeController.toggleColumn(ExportColumn.socialLinks);
    await Future<void>.delayed(Duration.zero);
    expect(
      events.whereType<ExportOpenPro>().single.reason,
      LockReason.socialProfilesRequirePro,
    );
    expect(
      freeController.state.columns.contains(ExportColumn.socialLinks),
      isFalse,
    );

    final ProviderContainer pro = build(args: args, isPro: true);
    final (ExportController proController, _, _) = await open(pro, args);
    proController.toggleColumn(ExportColumn.socialLinks);
    expect(
      proController.state.columns.contains(ExportColumn.socialLinks),
      isTrue,
    );
    proController.selectAllColumns();
    expect(proController.state.columns.length, ExportColumn.values.length);
  });

  test('the last column cannot be removed', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(args: args);
    final (ExportController controller, _, List<ExportUiEvent> events) =
        await open(container, args);

    for (final ExportColumn column in <ExportColumn>[
      ExportColumn.phone,
      ExportColumn.email,
      ExportColumn.website,
      ExportColumn.address,
    ]) {
      controller.toggleColumn(column);
    }
    expect(controller.state.columns, <ExportColumn>{ExportColumn.name});

    controller.toggleColumn(ExportColumn.name);
    await Future<void>.delayed(Duration.zero);
    expect(controller.state.columns, <ExportColumn>{ExportColumn.name});
    expect(
      events.whereType<ExportMessage>().last.text,
      ExportStrings.lastColumnRequired,
    );
  });

  test('cleanup changes the plan in the documented order', () async {
    final List<Lead> leads = <Lead>[
      data.dentistResults[0],
      data.dentistResults[0].copyWith(id: 'duplicate'),
      data.dentistResults[1].copyWith(
        id: 'no-contact',
        phones: const <PhoneContact>[],
        emails: const <EmailContact>[],
      ),
    ];
    final ExportArgs args = argsFor(leads);
    final ProviderContainer container = build(args: args, leads: leads);
    final (ExportController controller, ExportState state, _) = await open(
      container,
      args,
    );
    expect(state.plan.leadCount, 2);
    expect(state.plan.skippedDuplicates, 1);

    controller.toggleSkipNoContact();
    expect(controller.state.plan.leadCount, 1);
    expect(controller.state.plan.droppedNoContact, 1);

    controller.toggleRemoveDuplicates();
    expect(controller.state.plan.leadCount, 2);
  });

  test('the header row is ignored outside CSV and Excel', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(args: args);
    final (ExportController controller, _, _) = await open(container, args);

    controller.setFormat(ExportFormat.pdf);
    expect(controller.state.headerRow, isTrue);
    controller.toggleHeaderRow();
    expect(controller.state.headerRow, isTrue);

    controller.setFormat(ExportFormat.csv);
    controller.toggleHeaderRow();
    expect(controller.state.headerRow, isFalse);
    expect(controller.state.plan.table.headers, isEmpty);
  });

  test('file name strips the extension and validates', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(args: args);
    final (ExportController controller, ExportState state, _) = await open(
      container,
      args,
    );
    expect(state.fileName, 'dentists-ahmedabad-leads-2026-11-29');

    controller.setFileName('my-list.csv');
    expect(controller.state.fileName, 'my-list');
    expect(controller.state.fileNameError, isNull);

    controller.setFileName('   ');
    expect(controller.state.fileName, '   ');
    expect(controller.state.fileNameError, ExportFileNameError.empty);
    expect(controller.state.canExport, isFalse);

    controller.setFileName('CON');
    expect(controller.state.fileNameError, ExportFileNameError.reservedName);
  });

  test('a successful export reports the file and counts the action', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(args: args);
    final (ExportController controller, _, List<ExportUiEvent> events) =
        await open(container, args);

    await controller.export();
    await Future<void>.delayed(Duration.zero);

    final ExportSucceeded event = events.whereType<ExportSucceeded>().single;
    expect(event.result.leadCount, 42);
    expect(event.result.fileName, 'dentists-ahmedabad-leads-2026-11-29.csv');
    expect(controller.state.exportCount, 1);
    expect(controller.leave(), isTrue);
    expect(controller.state.isExporting, isFalse);
  });

  test('a failed export keeps the settings and offers another try', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(
      args: args,
      service: const FakeExportService(
        latency: Duration.zero,
        failure: ExportFailureKind.diskFull,
      ),
    );
    final (
      ExportController controller,
      ExportState state,
      List<ExportUiEvent> events,
    ) = await open(
      container,
      args,
    );

    await controller.export();
    await Future<void>.delayed(Duration.zero);

    final ExportFailed event = events.whereType<ExportFailed>().single;
    expect(event.error.kind, ExportFailureKind.diskFull);
    expect(controller.state.exportCount, 0);
    expect(controller.leave(), isFalse);
    expect(controller.state.canExport, isTrue);
    expect(controller.state.format, state.format);
    expect(controller.state.fileName, state.fileName);
  });

  test('the export button reports progress while it runs', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(
      args: args,
      service: const FakeExportService(latency: Duration(milliseconds: 60)),
    );
    final (ExportController controller, _, _) = await open(container, args);

    final Future<void> run = controller.export();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(controller.state.isExporting, isTrue);
    expect(controller.state.canExport, isFalse);

    await run;
    expect(controller.state.isExporting, isFalse);
  });

  test(
    'sharing writes the file and opens the sheet with the right type',
    () async {
      final ExportArgs args = argsFor(data.dentistResults);
      final FakeShareService share = FakeShareService();
      final ProviderContainer container = build(args: args, share: share);
      final (ExportController controller, _, List<ExportUiEvent> events) =
          await open(container, args);

      await controller.share();

      expect(share.lastSharedFile?.path, contains('dentists-ahmedabad-leads'));
      expect(share.lastSharedFile?.mimeType, 'text/csv');
      expect(events.whereType<ExportFailed>(), isEmpty);
      expect(controller.state.exportCount, 1);
    },
  );

  test('an unavailable share sheet asks for nothing and explains', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final FakeShareService share = FakeShareService(
      result: ContactLaunchResult.unavailable,
    );
    final ProviderContainer container = build(args: args, share: share);
    final (ExportController controller, _, List<ExportUiEvent> events) =
        await open(container, args);

    await controller.share();
    await Future<void>.delayed(Duration.zero);

    expect(
      events.whereType<ExportMessage>().single.text,
      ExportStrings.shareUnavailable,
    );
  });

  test('quick copy emits one deduplicated line per contact', () async {
    final List<Lead> leads = <Lead>[
      data.dentistResults[0].copyWith(
        phones: const <PhoneContact>[PhoneContact(value: '+91 79 4000 1234')],
        emails: const <EmailContact>[EmailContact(value: 'Hello@Acme.example')],
      ),
      data.dentistResults[1].copyWith(
        phones: const <PhoneContact>[PhoneContact(value: '+91 79 4000 5678')],
        emails: const <EmailContact>[
          EmailContact(value: 'hello@acme.example'),
          EmailContact(value: 'sales@acme.example'),
        ],
      ),
    ];
    final ExportArgs args = argsFor(leads);
    final ProviderContainer container = build(args: args, leads: leads);
    final (ExportController controller, _, List<ExportUiEvent> events) =
        await open(container, args);

    controller.copyEmails();
    await Future<void>.delayed(Duration.zero);
    final ExportCopied emails = events.whereType<ExportCopied>().last;
    expect(emails.kind, ExportCopyKind.emails);
    expect(emails.count, 2);
    expect(emails.text, 'Hello@Acme.example\nsales@acme.example');

    controller.copyPhones();
    await Future<void>.delayed(Duration.zero);
    final ExportCopied phones = events.whereType<ExportCopied>().last;
    expect(phones.count, 2);
    expect(phones.text, '+91 79 4000 1234\n+91 79 4000 5678');
  });

  test('session preferences seed the next visit', () async {
    final ExportArgs args = argsFor(data.dentistResults);
    final ProviderContainer container = build(args: args);
    container
        .read(exportPreferencesProvider.notifier)
        .save(format: ExportFormat.pdf, headerRow: false);
    final (_, ExportState state, _) = await open(container, args);

    expect(state.format, ExportFormat.pdf);
    expect(state.headerRow, isFalse);
  });
}
