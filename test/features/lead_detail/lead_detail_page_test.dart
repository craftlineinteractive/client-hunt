import 'dart:async';

import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_icons.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/repositories.dart';
import 'package:clienthunt/features/lead_detail/lead_detail_page.dart';
import 'package:clienthunt/features/pro/pro_page.dart';
import 'package:clienthunt/features/results/lead_session.dart';
import 'package:clienthunt/shared/widgets/app_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The Lead Detail screen as the user meets it: sections, the Free/Pro profile
/// gate, the note and tag editors, the confirmations, the fakes behind the
/// actions, the not-found state and layout at the four target widths.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);
  final DummyDataSet data = DummyData.build(now: now);

  Lead sample(String id) =>
      data.sampleLeads.firstWhere((Lead lead) => lead.id == id);

  const FakeAdConfig instantAds = FakeAdConfig(
    loadDelay: Duration.zero,
    showDelay: Duration.zero,
    useTestAdPage: false,
  );

  /// Advances until [finder] matches, so the fake streams can finish.
  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (int index = 0; index < 200; index++) {
      if (finder.evaluate().isNotEmpty) {
        return;
      }
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  late FakeContactLauncher launcher;
  late FakeShareService share;
  late FakeLeadRepository repository;

  Lead savedFull() => sample(DummyData.sampleFullLeadId);

  /// Mounts the app and opens `/lead/:id`, the way Results or Saved would.
  Future<void> pumpLead(
    WidgetTester tester,
    String id, {
    List<Lead> saved = const <Lead>[],
    Lead? sessionLead,
    bool isPro = false,
    Size size = const Size(390, 2600),
    double textScale = 1,
    bool settle = true,
  }) async {
    appRouter.go(AppRoutes.search);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    launcher = FakeContactLauncher();
    share = FakeShareService();
    repository = FakeLeadRepository(
      data: DummyDataSet(
        dentistResults: data.dentistResults,
        savedLeads: saved,
        lists: const <LeadList>[],
        recentSearches: data.recentSearches,
        searchesRemainingToday: 3,
        sampleLeads: data.sampleLeads,
      ),
      latency: Duration.zero,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leadRepositoryProvider.overrideWithValue(repository),
          contactLauncherProvider.overrideWithValue(launcher),
          shareServiceProvider.overrideWithValue(share),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(
              isPro ? proEntitlements : freeEntitlements,
            ),
          ),
          adServiceProvider.overrideWithValue(
            FakeAdService(config: instantAds, navigatorKey: rootNavigatorKey),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
      listen: false,
    );
    if (sessionLead != null) {
      container
          .read(leadSessionProvider.notifier)
          .set(
            LeadSession(
              request: const SearchRequest(
                id: 'search-widget',
                query: SearchQuery(
                  niches: <String>['Dentists'],
                  locations: <String>['Ahmedabad'],
                ),
              ),
              leads: <Lead>[sessionLead],
              status: LeadSessionStatus.completed,
            ),
          );
    }

    final BuildContext tabContext = tester.element(find.byType(AppBottomNav));
    unawaited(AppNavigator.goToLead(tabContext, id));
    if (settle) {
      await pumpUntil(tester, find.byType(LeadDetailPage));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('shows the sections in order with the real copy', (
    WidgetTester tester,
  ) async {
    await pumpLead(
      tester,
      DummyData.sampleFullLeadId,
      saved: <Lead>[savedFull()],
    );

    expect(find.text(LeadDetailStrings.publicContactDetails), findsOneWidget);
    expect(find.text(LeadDetailStrings.notVerifiedNote), findsOneWidget);
    expect(find.text(LeadDetailStrings.profiles), findsOneWidget);
    expect(find.text(LeadDetailStrings.businessDetails), findsOneWidget);
    expect(find.text(LeadDetailStrings.myNotes), findsOneWidget);
    expect(find.text(LeadDetailStrings.onlyOnDevice), findsOneWidget);
    expect(find.text('Direct & Verified'), findsNothing);

    final List<String> visible = <String>[
      LeadDetailStrings.publicContactDetails,
      LeadDetailStrings.profiles,
      LeadDetailStrings.businessDetails,
      LeadDetailStrings.myNotes,
    ];
    double previous = -1;
    for (final String title in visible) {
      final double y = tester.getTopLeft(find.text(title)).dy;
      expect(y, greaterThan(previous), reason: '$title is out of order');
      previous = y;
    }
  });

  testWidgets('a Free user sees Found and the lock, and tapping opens Pro', (
    WidgetTester tester,
  ) async {
    await pumpLead(tester, DummyData.sampleSocialLeadId);

    expect(find.text(LeadDetailStrings.profileFound), findsWidgets);
    expect(find.byIcon(AppIcons.lock), findsWidgets);

    await tester.tap(find.text(LeadDetailStrings.profileFound).first);
    await tester.pumpAndSettle();

    expect(find.text('ClientHunt Pro'), findsWidgets);
    expect(
      tester.widget<ProPage>(find.byType(ProPage)).args.reason,
      LockReason.socialProfilesRequirePro,
    );
    expect(launcher.calls, isEmpty);
  });

  testWidgets('a Pro user opens a profile through the launcher', (
    WidgetTester tester,
  ) async {
    await pumpLead(tester, DummyData.sampleSocialLeadId, isPro: true);

    expect(find.text(LeadDetailStrings.profileFound), findsNothing);
    expect(find.textContaining('@studiopamplemousse'), findsOneWidget);

    await tester.tap(find.textContaining('@studiopamplemousse'));
    await tester.pumpAndSettle();

    expect(launcher.calls.single.channel, ContactChannel.url);
    expect(
      launcher.calls.single.value,
      sample(DummyData.sampleSocialLeadId).socialLinks[LeadSource.instagram],
    );
  });

  testWidgets('an unsaved lead has no Remove lead button', (
    WidgetTester tester,
  ) async {
    await pumpLead(
      tester,
      DummyData.sampleNoEmailLeadId,
      sessionLead: sample(DummyData.sampleNoEmailLeadId),
    );

    expect(find.text(LeadDetailStrings.removeLead), findsNothing);
  });

  testWidgets('a saved lead offers Remove lead', (WidgetTester tester) async {
    await pumpLead(
      tester,
      DummyData.sampleFullLeadId,
      saved: <Lead>[savedFull()],
    );

    expect(find.text(LeadDetailStrings.removeLead), findsOneWidget);
  });

  testWidgets('editing the note then going back saves it', (
    WidgetTester tester,
  ) async {
    final Lead lead = sample(DummyData.sampleNoEmailLeadId);
    await pumpLead(tester, lead.id, sessionLead: lead);

    await tester.enterText(
      find.byKey(const Key('lead-detail-note')),
      'Called at 4',
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Go back'));
    await tester.pumpAndSettle();

    expect((await repository.getLead(lead.id))!.note, 'Called at 4');
  });

  testWidgets('the tag sheet reports each validation error', (
    WidgetTester tester,
  ) async {
    final Lead lead = sample(DummyData.sampleNoWebsiteLeadId);
    await pumpLead(tester, lead.id, sessionLead: lead);

    Future<void> openSheet() async {
      await tester.tap(find.text(LeadDetailStrings.addTag));
      await tester.pumpAndSettle();
    }

    await openSheet();
    await tester.tap(find.text(LeadDetailStrings.addTagAction));
    await tester.pumpAndSettle();
    expect(find.text(LeadDetailStrings.tagErrorEmpty), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('lead-detail-tag-field')),
      'a' * 25,
    );
    await tester.tap(find.text(LeadDetailStrings.addTagAction));
    await tester.pumpAndSettle();
    expect(find.text(LeadDetailStrings.tagErrorTooLong), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('lead-detail-tag-field')),
      'Great lead',
    );
    await tester.tap(find.text(LeadDetailStrings.addTagAction));
    await tester.pumpAndSettle();

    expect(find.text('Great lead'), findsOneWidget);
    expect((await repository.getLead(lead.id))!.tags, contains('Great lead'));
  });

  testWidgets('a status change is stored', (WidgetTester tester) async {
    final Lead lead = sample(DummyData.sampleNoWebsiteLeadId);
    await pumpLead(tester, lead.id, sessionLead: lead);

    await tester.tap(find.text(LeadStatus.contacted.displayName));
    await tester.pumpAndSettle();

    expect((await repository.getLead(lead.id))!.status, LeadStatus.contacted);
  });

  testWidgets('the follow-up flow stores a date and time', (
    WidgetTester tester,
  ) async {
    // No existing follow-up, so the row opens the pickers directly.
    final Lead lead = savedFull().withoutReminder();
    await pumpLead(tester, lead.id, saved: <Lead>[lead]);

    await tester.ensureVisible(find.byKey(const Key('lead-detail-follow-up')));
    await tester.tap(find.byKey(const Key('lead-detail-follow-up')));
    await tester.pumpAndSettle();

    // Date picker, then time picker: accept both defaults.
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final Lead stored = (await repository.getLead(lead.id))!;
    expect(stored.reminderAt, isNotNull);
    expect(find.textContaining('·'), findsWidgets);
  });

  testWidgets('unsaving a lead with CRM data asks first', (
    WidgetTester tester,
  ) async {
    final Lead lead = savedFull();
    await pumpLead(tester, lead.id, saved: <Lead>[lead]);

    await tester.tap(find.byTooltip(LeadDetailStrings.unsaveTooltip));
    await tester.pumpAndSettle();

    expect(find.text(LeadDetailStrings.unsaveBody), findsOneWidget);

    await tester.tap(find.text(CommonStrings.cancel));
    await tester.pumpAndSettle();

    expect((await repository.getLead(lead.id))!.isSaved, isTrue);
  });

  testWidgets('removing a lead confirms, then deletes and pops', (
    WidgetTester tester,
  ) async {
    final Lead lead = savedFull();
    await pumpLead(tester, lead.id, saved: <Lead>[lead]);

    await tester.ensureVisible(find.text(LeadDetailStrings.removeLead));
    await tester.tap(find.text(LeadDetailStrings.removeLead));
    await tester.pumpAndSettle();
    expect(find.text(LeadDetailStrings.removeBody), findsOneWidget);

    await tester.tap(find.text(LeadDetailStrings.removeConfirm));
    await tester.pumpAndSettle();

    expect(await repository.getLead(lead.id), isNull);
    expect(find.byType(LeadDetailPage), findsNothing);
    expect(find.text(LeadDetailStrings.removedToast), findsOneWidget);
  });

  testWidgets('copying a value uses the clipboard and says Copied', (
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

    final Lead lead = savedFull();
    await pumpLead(tester, lead.id, saved: <Lead>[lead]);

    await tester.tap(find.byTooltip(LeadDetailStrings.copyValueTooltip).first);
    await tester.pumpAndSettle();

    expect(clipboard, lead.phones.first.value);
    expect(find.text(LeadDetailStrings.copiedToast), findsOneWidget);
  });

  testWidgets('the actions call the fakes', (WidgetTester tester) async {
    final Lead lead = savedFull();
    await pumpLead(tester, lead.id, saved: <Lead>[lead]);

    await tester.tap(find.byTooltip(LeadDetailStrings.callTooltip));
    await tester.pumpAndSettle();
    expect(launcher.calls.last.channel, ContactChannel.phone);

    await tester.tap(find.byTooltip(LeadDetailStrings.whatsAppTooltip));
    await tester.pumpAndSettle();
    expect(launcher.calls.last.channel, ContactChannel.whatsApp);

    await tester.tap(find.byTooltip(LeadDetailStrings.emailTooltip));
    await tester.pumpAndSettle();
    expect(launcher.calls.last.channel, ContactChannel.email);

    await tester.tap(find.text(LeadDetailStrings.saveToContacts));
    await tester.pumpAndSettle();
    expect(launcher.calls.last.channel, ContactChannel.contacts);
  });

  testWidgets('share hands the formatted block to the share fake', (
    WidgetTester tester,
  ) async {
    final Lead lead = savedFull();
    await pumpLead(tester, lead.id, saved: <Lead>[lead]);

    await tester.tap(find.byTooltip(LeadDetailStrings.shareTooltip));
    await tester.pumpAndSettle();

    expect(share.lastShared, contains(lead.name));
  });

  testWidgets('an unknown id shows the not-found state', (
    WidgetTester tester,
  ) async {
    await pumpLead(tester, 'lead-that-never-existed');

    expect(find.text(LeadDetailStrings.notFoundTitle), findsOneWidget);
    expect(find.text(LeadDetailStrings.notFoundAction), findsOneWidget);
  });

  testWidgets('the follow-up row shows the date and time at 320 dp', (
    WidgetTester tester,
  ) async {
    final Lead lead = sample(
      DummyData.sampleMapsLongLeadId,
    ).copyWith(reminderAt: DateTime(2026, 12, 30, 10, 30));
    await pumpLead(
      tester,
      lead.id,
      saved: <Lead>[lead],
      size: const Size(320, 900),
      textScale: 1.3,
      settle: false,
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('lead-detail-follow-up')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    final MaterialLocalizations l10n = MaterialLocalizations.of(
      tester.element(find.byType(LeadDetailPage)),
    );
    final String expected =
        '${l10n.formatMediumDate(lead.reminderAt!)} · '
        '${l10n.formatTimeOfDay(TimeOfDay.fromDateTime(lead.reminderAt!))}';

    // C2: with notifications allowed the row announces the reminder itself.
    expect(find.text('Reminder set for $expected'), findsOneWidget);
    expect(find.text('Remind me'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final double width in <double>[320, 360, 390, 411]) {
    testWidgets('nothing overflows at ${width.toInt()} dp and 1.3 text', (
      WidgetTester tester,
    ) async {
      await pumpLead(
        tester,
        DummyData.sampleMapsLongLeadId,
        saved: <Lead>[sample(DummyData.sampleMapsLongLeadId)],
        size: Size(width, 900),
        textScale: 1.3,
      );

      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the loading skeleton is up before the lead resolves', (
    WidgetTester tester,
  ) async {
    await pumpLead(
      tester,
      DummyData.sampleFullLeadId,
      saved: <Lead>[savedFull()],
      settle: false,
    );

    expect(find.byType(LeadDetailPage), findsOneWidget);
    expect(find.text(LeadDetailStrings.publicContactDetails), findsNothing);
  });

  testWidgets('leaving without any action shows no ad', (
    WidgetTester tester,
  ) async {
    final _SpyAdService ads = _SpyAdService(
      config: instantAds,
      navigatorKey: rootNavigatorKey,
    );
    appRouter.go(AppRoutes.search);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          leadRepositoryProvider.overrideWithValue(
            FakeLeadRepository(
              data: DummyDataSet(
                dentistResults: data.dentistResults,
                savedLeads: <Lead>[savedFull()],
                lists: const <LeadList>[],
                recentSearches: data.recentSearches,
                searchesRemainingToday: 3,
                sampleLeads: data.sampleLeads,
              ),
              latency: Duration.zero,
            ),
          ),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(freeEntitlements),
          ),
          adServiceProvider.overrideWithValue(ads),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    unawaited(
      AppNavigator.goToLead(
        tester.element(find.byType(AppBottomNav)),
        DummyData.sampleFullLeadId,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Go back'));
    await tester.pumpAndSettle();

    expect(ads.interstitials, 0);
  });
}

class _SpyAdService extends FakeAdService {
  _SpyAdService({super.config, super.navigatorKey});

  int interstitials = 0;

  @override
  Future<bool> showInterstitial() async {
    interstitials++;
    return true;
  }
}
