import 'dart:async';

import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/repositories.dart';
import 'package:clienthunt/features/lead_detail/lead_detail_controller.dart';
import 'package:clienthunt/features/lead_detail/lead_detail_state.dart';
import 'package:clienthunt/features/results/lead_session.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The rules Lead Detail owns: resolving the lead, merging the saved copy,
/// auto-saving before a CRM edit, the Free cap, the note debounce and flush, the
/// contact gates, the profile gate, the confirmations and the ad-break flag.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);
  final DummyDataSet data = DummyData.build(now: now);

  Lead sample(String id) =>
      data.sampleLeads.firstWhere((Lead lead) => lead.id == id);

  /// A repository with exactly [saved] stored, plus every sample lead resolvable.
  FakeLeadRepository repositoryWith({List<Lead> saved = const <Lead>[]}) {
    return FakeLeadRepository(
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
  }

  ProviderContainer makeContainer({
    List<Lead> saved = const <Lead>[],
    Lead? sessionLead,
    bool isPro = false,
    FakeContactLauncher? launcher,
    FakeLeadRepository? repository,
  }) {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        leadRepositoryProvider.overrideWithValue(
          repository ?? repositoryWith(saved: saved),
        ),
        entitlementsProvider.overrideWith(
          (Ref ref) => Stream<Entitlements>.value(
            isPro ? proEntitlements : freeEntitlements,
          ),
        ),
        contactLauncherProvider.overrideWithValue(
          launcher ?? FakeContactLauncher(),
        ),
        shareServiceProvider.overrideWithValue(FakeShareService()),
      ],
    );
    addTearDown(container.dispose);
    if (sessionLead != null) {
      container
          .read(leadSessionProvider.notifier)
          .set(
            LeadSession(
              request: const SearchRequest(
                id: 'search-b3',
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
    return container;
  }

  LeadDetailController start(ProviderContainer container, String id) {
    container.listen(leadDetailControllerProvider(id), (_, _) {});
    return container.read(leadDetailControllerProvider(id).notifier);
  }

  LeadDetailState stateOf(ProviderContainer container, String id) =>
      container.read(leadDetailControllerProvider(id));

  /// Lets the async resolution and every zero-latency write finish.
  Future<void> settle([int rounds = 20]) async {
    for (int index = 0; index < rounds; index++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  /// A saved copy of [lead] with private CRM data, to prove the merge.
  Lead withCrm(Lead lead) => lead.copyWith(
    isSaved: true,
    savedAt: now,
    tags: const <String>['Warm lead'],
    note: 'Saved note',
    status: LeadStatus.contacted,
  );

  test('a session lead resolves to loaded', () async {
    final Lead lead = sample(DummyData.sampleFullLeadId);
    final ProviderContainer container = makeContainer(sessionLead: lead);
    final LeadDetailController controller = start(container, lead.id);

    expect(stateOf(container, lead.id).phase, LeadDetailPhase.loading);

    await settle();

    expect(stateOf(container, lead.id).phase, LeadDetailPhase.loaded);
    expect(controller.current.lead!.name, lead.name);
    expect(controller.current.noteDraft, lead.note);
  });

  test('an unknown id resolves to notFound', () async {
    final ProviderContainer container = makeContainer();

    start(container, 'missing-lead');
    await settle();

    expect(stateOf(container, 'missing-lead').phase, LeadDetailPhase.notFound);
  });

  test('the saved copy wins over the session copy', () async {
    final Lead session = sample(
      DummyData.sampleFullLeadId,
    ).copyWith(note: 'Stale session note');
    final Lead saved = withCrm(session);
    final ProviderContainer container = makeContainer(
      saved: <Lead>[saved],
      sessionLead: session,
    );

    final LeadDetailController controller = start(container, saved.id);
    await settle();

    expect(controller.current.isSaved, isTrue);
    expect(controller.current.noteDraft, 'Saved note');
    expect(controller.current.tags, <String>['Warm lead']);
    expect(controller.current.status, LeadStatus.contacted);
  });

  test('a CRM edit auto-saves an unsaved lead', () async {
    final Lead lead = sample(DummyData.sampleNoEmailLeadId);
    final ProviderContainer container = makeContainer(sessionLead: lead);
    final LeadDetailController controller = start(container, lead.id);
    await settle();

    await controller.setStatus(LeadStatus.replied);
    await settle();

    final FakeLeadRepository repository =
        container.read(leadRepositoryProvider) as FakeLeadRepository;
    final Lead? stored = await repository.getLead(lead.id);
    expect(stored, isNotNull);
    expect(stored!.isSaved, isTrue);
    expect(stored.status, LeadStatus.replied);
    expect(controller.current.isSaved, isTrue);
    expect(controller.hadActivity, isTrue);
  });

  test(
    'the Free cap blocks the edit, reverts it and opens the paywall',
    () async {
      final List<Lead> full = data.savedLeads.take(50).toList();
      final Lead lead = sample(DummyData.sampleNoEmailLeadId);
      final ProviderContainer container = makeContainer(
        saved: full,
        sessionLead: lead,
      );
      final LeadDetailController controller = start(container, lead.id);
      final List<LeadDetailUiEvent> events = <LeadDetailUiEvent>[];
      controller.events.listen(events.add);
      await settle();

      await controller.setStatus(LeadStatus.closed);
      await settle();

      expect(controller.current.status, LeadStatus.newLead);
      expect(controller.current.isSaved, isFalse);
      expect(
        events.whereType<LeadDetailOpenPro>().single.reason,
        LockReason.savedLeadLimitReached.name,
      );
      final FakeLeadRepository repository =
          container.read(leadRepositoryProvider) as FakeLeadRepository;
      expect(await repository.savedCount(), 50);
    },
  );

  test('the note is written once, after the debounce', () async {
    final Lead lead = sample(DummyData.sampleNoEmailLeadId);
    final ProviderContainer container = makeContainer(sessionLead: lead);
    final LeadDetailController controller = start(container, lead.id);
    await settle();
    final FakeLeadRepository repository =
        container.read(leadRepositoryProvider) as FakeLeadRepository;

    controller.setNote('First');
    controller.setNote('First draft');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(
      (await repository.getLead(lead.id))?.note ?? '',
      '',
      reason: 'nothing may be written before the debounce elapses',
    );

    await Future<void>.delayed(const Duration(milliseconds: 500));
    await settle();

    final Lead? stored = await repository.getLead(lead.id);
    expect(stored, isNotNull, reason: 'the edit auto-saved the lead');
    expect(stored!.note, 'First draft');
  });

  test('leave() flushes the note and reports activity', () async {
    final Lead lead = sample(DummyData.sampleNoEmailLeadId);
    final ProviderContainer container = makeContainer(
      sessionLead: lead,
      isPro: true,
    );
    final LeadDetailController controller = start(container, lead.id);
    await settle();

    final bool idle = await controller.leave();
    expect(idle, isFalse, reason: 'opening a screen is not an ad trigger');

    controller.setNote('Called the owner');
    final bool busy = await controller.leave();
    await settle();

    expect(busy, isTrue);
    final FakeLeadRepository repository =
        container.read(leadRepositoryProvider) as FakeLeadRepository;
    expect((await repository.getLead(lead.id))!.note, 'Called the owner');
  });

  test('disposing the controller still writes a pending note', () async {
    final Lead lead = sample(DummyData.sampleNoEmailLeadId);
    final FakeLeadRepository repository = repositoryWith();
    final ProviderContainer container = makeContainer(
      sessionLead: lead,
      repository: repository,
    );
    final LeadDetailController controller = start(container, lead.id);
    await settle();

    controller.setNote('Typed then left');
    container.dispose();
    await settle(40);

    expect((await repository.getLead(lead.id))!.note, 'Typed then left');
  });

  test('a throwing update rolls the control back', () async {
    final Lead lead = withCrm(sample(DummyData.sampleFullLeadId));
    final _FailingUpdateRepository repository = _FailingUpdateRepository(
      data: data,
    );
    final ProviderContainer container = makeContainer(
      saved: <Lead>[lead],
      repository: repository,
    );
    // The saved store must visibly hold the lead for the merge.
    await repository.saveLead(lead);
    final LeadDetailController controller = start(container, lead.id);
    final List<LeadDetailUiEvent> events = <LeadDetailUiEvent>[];
    controller.events.listen(events.add);
    await settle();

    await controller.setStatus(LeadStatus.closed);
    await settle();

    expect(controller.current.status, LeadStatus.contacted);
    expect(events.whereType<LeadDetailMessage>(), isNotEmpty);
  });

  test('a follow-up date is set and cleared', () async {
    final Lead lead = withCrm(sample(DummyData.sampleFullLeadId));
    final DateTime when = DateTime(2026, 12, 2, 15, 30);
    final FakeLeadRepository repository = repositoryWith(saved: <Lead>[lead]);
    final ProviderContainer container = makeContainer(
      saved: <Lead>[lead],
      repository: repository,
    );
    final LeadDetailController controller = start(container, lead.id);
    await settle();

    await controller.setFollowUp(when);
    await settle();
    expect((await repository.getLead(lead.id))!.reminderAt, when);

    await controller.clearFollowUp();
    await settle();
    expect((await repository.getLead(lead.id))!.reminderAt, isNull);
    expect(controller.current.followUp, isNull);
  });

  test('removing a lead deletes it and reports it', () async {
    final Lead lead = withCrm(sample(DummyData.sampleFullLeadId));
    final FakeLeadRepository repository = repositoryWith(saved: <Lead>[lead]);
    final ProviderContainer container = makeContainer(
      saved: <Lead>[lead],
      repository: repository,
    );
    final LeadDetailController controller = start(container, lead.id);
    final List<LeadDetailUiEvent> events = <LeadDetailUiEvent>[];
    controller.events.listen(events.add);
    await settle();

    controller.requestRemove();
    await settle();
    expect(events.whereType<LeadDetailConfirmRemove>(), hasLength(1));

    await controller.removeLead();
    await settle();

    expect(events.whereType<LeadDetailRemoved>(), hasLength(1));
    expect(await repository.getLead(lead.id), isNull);
  });

  test('a lead with CRM data asks before unsaving', () async {
    final Lead lead = withCrm(sample(DummyData.sampleFullLeadId));
    final FakeLeadRepository repository = repositoryWith(saved: <Lead>[lead]);
    final ProviderContainer container = makeContainer(
      saved: <Lead>[lead],
      repository: repository,
    );
    final LeadDetailController controller = start(container, lead.id);
    final List<LeadDetailUiEvent> events = <LeadDetailUiEvent>[];
    controller.events.listen(events.add);
    await settle();

    await controller.toggleSave();
    await settle();

    expect(events.whereType<LeadDetailConfirmUnsave>(), hasLength(1));
    expect(
      await repository.getLead(lead.id),
      isNotNull,
      reason: 'nothing is deleted before the user confirms',
    );
  });

  test('a plain bookmark is unsaved without a confirmation', () async {
    // No note, tag, status or follow-up date: nothing private to warn about.
    final Lead lead = sample(
      DummyData.sampleNoWebsiteLeadId,
    ).copyWith(isSaved: true, savedAt: now);
    final FakeLeadRepository repository = repositoryWith(saved: <Lead>[lead]);
    final ProviderContainer container = makeContainer(
      saved: <Lead>[lead],
      repository: repository,
    );
    final LeadDetailController controller = start(container, lead.id);
    final List<LeadDetailUiEvent> events = <LeadDetailUiEvent>[];
    controller.events.listen(events.add);
    await settle();

    await controller.toggleSave();
    await settle();

    expect(events.whereType<LeadDetailConfirmUnsave>(), isEmpty);
    expect((await repository.getLead(lead.id))?.isSaved ?? false, isFalse);
  });

  test('WhatsApp is disabled for a landline-only lead', () async {
    final FakeContactLauncher launcher = FakeContactLauncher();
    final Lead lead = sample(DummyData.sampleLandlineLeadId);
    final ProviderContainer container = makeContainer(
      sessionLead: lead,
      launcher: launcher,
    );
    final LeadDetailController controller = start(container, lead.id);
    await settle();

    expect(controller.current.canCall, isTrue);
    expect(controller.current.canWhatsApp, isFalse);

    await controller.whatsApp();
    expect(launcher.calls, isEmpty);

    await controller.call();
    expect(launcher.lastCall?.channel, ContactChannel.phone);
  });

  test(
    'directions prefers coordinates and save-to-contacts records the lead',
    () async {
      final FakeContactLauncher launcher = FakeContactLauncher();
      final Lead lead = sample(DummyData.sampleFullLeadId);
      final ProviderContainer container = makeContainer(
        sessionLead: lead,
        launcher: launcher,
      );
      final LeadDetailController controller = start(container, lead.id);
      await settle();

      await controller.directions();
      await controller.saveToContacts();

      expect(launcher.calls[0].channel, ContactChannel.maps);
      expect(launcher.calls[0].value, '${lead.latitude},${lead.longitude}');
      expect(launcher.calls[1].channel, ContactChannel.contacts);
      expect(launcher.calls[1].value, lead.id);
    },
  );

  test('social profiles are gated on Free and open on Pro', () async {
    final Lead lead = sample(DummyData.sampleSocialLeadId);

    final FakeContactLauncher freeLauncher = FakeContactLauncher();
    final ProviderContainer free = makeContainer(
      sessionLead: lead,
      launcher: freeLauncher,
    );
    final LeadDetailController freeController = start(free, lead.id);
    final List<LeadDetailUiEvent> events = <LeadDetailUiEvent>[];
    freeController.events.listen(events.add);
    await settle();

    expect(freeController.current.canViewSocial, isFalse);
    await freeController.openSocial(LeadSource.instagram);
    expect(freeLauncher.calls, isEmpty);
    expect(
      events.whereType<LeadDetailOpenPro>().single.reason,
      LockReason.socialProfilesRequirePro.name,
    );

    final FakeContactLauncher proLauncher = FakeContactLauncher();
    final ProviderContainer pro = makeContainer(
      sessionLead: lead,
      launcher: proLauncher,
      isPro: true,
    );
    final LeadDetailController proController = start(pro, lead.id);
    await settle();

    expect(proController.current.canViewSocial, isTrue);
    await proController.openSocial(LeadSource.instagram);
    expect(
      proLauncher.calls.single.value,
      lead.socialLinks[LeadSource.instagram],
    );
  });

  test('copy all and share use the formatter', () async {
    final Lead lead = sample(DummyData.sampleFullLeadId);
    final FakeShareService share = FakeShareService();
    final ProviderContainer container = ProviderContainer(
      overrides: [
        leadRepositoryProvider.overrideWithValue(repositoryWith()),
        entitlementsProvider.overrideWith(
          (Ref ref) => Stream<Entitlements>.value(freeEntitlements),
        ),
        shareServiceProvider.overrideWithValue(share),
      ],
    );
    addTearDown(container.dispose);
    container
        .read(leadSessionProvider.notifier)
        .set(
          LeadSession(
            request: const SearchRequest(
              id: 'search-b3',
              query: SearchQuery(
                niches: <String>['Dentists'],
                locations: <String>['Ahmedabad'],
              ),
            ),
            leads: <Lead>[lead],
            status: LeadSessionStatus.completed,
          ),
        );
    final LeadDetailController controller = start(container, lead.id);
    await settle();

    await controller.share();

    final String text = share.lastShared!;
    expect(text, contains(lead.name));
    expect(text, isNot(contains('Instagram')));
    expect(controller.hadActivity, isTrue);
  });

  test('the plan gate decides social visibility', () async {
    final Lead lead = sample(DummyData.sampleSocialLeadId);
    final ProviderContainer container = makeContainer(sessionLead: lead);
    final LeadDetailController controller = start(container, lead.id);
    await settle();

    expect(controller.current.canViewSocial, isFalse);
    expect(const FeatureGate(proEntitlements).canViewSocialProfiles, isTrue);
    expect(const FeatureGate(freeEntitlements).canViewSocialProfiles, isFalse);
  });
}

/// A store whose CRM writes always throw, to prove the rollback path.
class _FailingUpdateRepository extends FakeLeadRepository {
  _FailingUpdateRepository({super.data});

  @override
  Future<Lead?> updateLead(String id, LeadUpdate update) async {
    throw StateError('storage unavailable');
  }
}
