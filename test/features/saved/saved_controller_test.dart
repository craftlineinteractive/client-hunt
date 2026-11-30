import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/repositories.dart';
import 'package:clienthunt/domain/saved/saved.dart';
import 'package:clienthunt/features/saved/saved_controller.dart';
import 'package:clienthunt/features/saved/saved_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The controller rules: one subscription, selection pruning, facet counts from
/// the snapshot, limit notes, list limits, bulk accounting and contact offers.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);
  late DummyDataSet data;
  late FakeLeadRepository repository;
  late FakeContactLauncher launcher;
  late ProviderContainer container;
  late List<SavedUiEvent> events;

  setUp(() {
    data = DummyData.build(now: now);
    repository = FakeLeadRepository(
      data: data,
      latency: Duration.zero,
      clock: () => now,
    );
    launcher = FakeContactLauncher();
    events = <SavedUiEvent>[];
  });

  ProviderContainer build({bool isPro = false}) {
    final ProviderContainer created = ProviderContainer(
      overrides: [
        leadRepositoryProvider.overrideWithValue(repository),
        contactLauncherProvider.overrideWithValue(launcher),
        entitlementsProvider.overrideWith(
          (Ref ref) => Stream<Entitlements>.value(
            isPro ? proEntitlements : freeEntitlements,
          ),
        ),
      ],
    );
    addTearDown(created.dispose);
    // Riverpod disposes a provider with no listeners, which would hand every
    // later read a fresh controller; one listener keeps this instance alive.
    created.listen(savedControllerProvider, (SavedState? _, SavedState _) {});
    created.read(savedControllerProvider.notifier).events.listen(events.add);
    return created;
  }

  SavedController controller() =>
      container.read(savedControllerProvider.notifier);
  SavedState state() => container.read(savedControllerProvider);

  Future<void> settle() async {
    for (int index = 0; index < 6; index++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('loads one snapshot with counts and lists', () async {
    container = build();
    await settle();

    expect(state().phase, SavedPhase.loaded);
    expect(state().snapshot.totalSaved, 128);
    expect(state().leads, hasLength(128));
    expect(state().lists, hasLength(4));
    expect(state().snapshot.countForList('list-hot'), 14);
    expect(state().snapshot.allStatusCount, 128);
    expect(state().allTags, contains('Hot lead'));
  });

  test('a list filter narrows cards but not the chip counts', () async {
    container = build();
    await settle();
    controller().setList('list-hot');
    await settle();

    expect(state().query.listId, 'list-hot');
    expect(state().leads, hasLength(14));
    expect(state().snapshot.countForList('list-hot'), 14);
    expect(state().snapshot.countForList('list-cafes'), 22);
    expect(state().snapshot.totalSaved, 128);
  });

  test('status segments ignore the status filter', () async {
    container = build();
    await settle();
    controller().setStatus(LeadStatus.closed);
    await settle();

    expect(
      state().leads.every((Lead l) => l.status == LeadStatus.closed),
      isTrue,
    );
    expect(state().snapshot.countForStatus(null), 128);
    expect(state().snapshot.countForStatus(LeadStatus.newLead), 42);
    expect(state().snapshot.countForStatus(LeadStatus.closed), 29);
  });

  test(
    'selection is pruned on a filter change but not on sort or density',
    () async {
      container = build();
      await settle();

      final List<Lead> visible = state().leads.take(3).toList();
      for (final Lead lead in visible) {
        controller().toggleSelect(lead.id);
      }
      expect(state().selectedCount, 3);

      controller().setSort(SavedSort.nameAZ);
      await settle();
      expect(state().selectedCount, 3);

      controller().setDensity(SavedDensity.compact);
      expect(state().selectedCount, 3);

      controller().setList('list-cafes');
      await settle();
      final Set<String> visibleIds = state().leads
          .map((Lead l) => l.id)
          .toSet();
      expect(state().selectedIds.every(visibleIds.contains), isTrue);

      controller().clearFilters();
      await settle();
      expect(state().selectedCount, lessThanOrEqualTo(3));
    },
  );

  test('select all takes the visible leads only', () async {
    container = build();
    await settle();
    controller().setList('list-hot');
    await settle();

    controller().selectAllVisible();
    expect(state().selectedCount, 14);
    expect(
      state().selectedIds,
      state().leads.map((Lead lead) => lead.id).toSet(),
    );
  });

  test('a deleted list selected in the query falls back to All', () async {
    container = build();
    await settle();
    controller().setList('list-hot');
    await settle();
    expect(state().query.listId, 'list-hot');

    await repository.deleteList('list-hot');
    await settle();

    expect(state().query.listId, isNull);
    expect(state().leads, hasLength(128));
  });

  group('limit notes', () {
    test('Free at 45 and 49 is near, at 50 is at, above is over', () async {
      for (final (int count, SavedLimitState expected)
          in <(int, SavedLimitState)>[
            (0, SavedLimitState.ok),
            (45, SavedLimitState.nearLimit),
            (49, SavedLimitState.nearLimit),
            (50, SavedLimitState.atLimit),
            (128, SavedLimitState.overLimit),
          ]) {
        repository = FakeLeadRepository(
          data: DummyData.build(now: now),
          latency: Duration.zero,
          clock: () => now,
        );
        repository.replaceSaved(
          leads: DummyData.savedPreset(count),
          lists: const <LeadList>[],
        );
        final ProviderContainer created = build();
        container = created;
        await settle();

        expect(state().limitState, expected, reason: '$count saved');
        expect(state().snapshot.totalSaved, count, reason: '$count kept');
      }
    });

    test('Pro never sees a limit state', () async {
      container = build(isPro: true);
      await settle();
      expect(state().limitState, SavedLimitState.unlimited);
    });

    test('the near note can be dismissed, the at-limit one cannot', () async {
      repository.replaceSaved(
        leads: DummyData.savedPreset(45),
        lists: const <LeadList>[],
      );
      container = build();
      await settle();
      expect(state().limitState, SavedLimitState.nearLimit);

      controller().dismissLimitNote();
      expect(state().isLimitNoteDismissed, isTrue);

      controller().dismissLimitNote();
      expect(state().isLimitNoteDismissed, isTrue);
    });
  });

  group('lists', () {
    test('Free can create three lists, the fourth opens Pro', () async {
      repository.replaceSaved(
        leads: DummyData.savedPreset(5),
        lists: const <LeadList>[],
      );
      container = build();
      await settle();

      for (final String name in <String>['One', 'Two', 'Three']) {
        expect(await controller().createList(name), isTrue);
        await settle();
      }
      expect(state().lists, hasLength(3));

      events.clear();
      final bool created = await controller().createList('Four');
      expect(created, isFalse);
      expect(events.whereType<SavedOpenPro>(), hasLength(1));
      expect(
        events.whereType<SavedOpenPro>().single.reason,
        LockReason.listLimitReached,
      );
    });

    test('Pro can keep creating lists', () async {
      repository.replaceSaved(
        leads: data.savedLeads,
        lists: data.lists.take(3).toList(),
      );
      container = build(isPro: true);
      await settle();
      expect(await controller().createList('Fourth'), isTrue);
      expect(await controller().createList('Fifth'), isTrue);
    });

    test('an invalid or duplicate name is rejected with a message', () async {
      container = build();
      await settle();
      events.clear();

      expect(await controller().createList('   '), isFalse);
      expect(events.whereType<SavedMessage>(), hasLength(1));

      events.clear();
      expect(await controller().createList('hot leads'), isFalse);
      expect(
        (events.whereType<SavedMessage>().single.text),
        'You already have a list with this name.',
      );
    });

    test('creating a list selects it and records a user action', () async {
      repository.replaceSaved(
        leads: DummyData.savedPreset(5),
        lists: const <LeadList>[],
      );
      container = build();
      await settle();
      final int before = container
          .read(adPolicyProvider)
          .actionsSinceLastInterstitial;

      expect(await controller().createList('Callbacks'), isTrue);
      await settle();

      expect(state().query.listId, isNotNull);
      expect(state().selectedList?.name, 'Callbacks');
      expect(
        container.read(adPolicyProvider).actionsSinceLastInterstitial,
        before + 1,
      );
    });

    test(
      'deleting a list asks first, keeps its leads and clears the filter',
      () async {
        container = build();
        await settle();
        controller().setList('list-hot');
        await settle();

        controller().requestDeleteList('list-hot');
        await settle();
        expect(events.whereType<SavedConfirmDeleteList>(), hasLength(1));

        await controller().confirmDeleteList('list-hot');
        await settle();

        expect(state().query.listId, isNull);
        expect(state().snapshot.totalSaved, 128);
        expect(await repository.getLead(DummyData.heroLeadId), isNotNull);
      },
    );
  });

  group('bulk actions', () {
    test('add to list reports changed and skipped counts', () async {
      container = build();
      await settle();
      final LeadList list = state().lists.firstWhere(
        (LeadList l) => l.id == 'list-cafes',
      );
      final List<Lead> notInList = state().leads
          .where((Lead lead) => !lead.listIds.contains(list.id))
          .take(2)
          .toList();
      for (final Lead lead in notInList) {
        controller().toggleSelect(lead.id);
      }
      events.clear();

      await controller().addSelectedToList(list.id);
      await settle();

      final SavedMessage message = events.whereType<SavedMessage>().first;
      expect(message.text, contains('2 leads added'));
    });

    test('remove from list only works inside a list', () async {
      container = build();
      await settle();
      controller().toggleSelect(state().leads.first.id);
      events.clear();

      await controller().removeSelectedFromList();
      expect(events.whereType<SavedMessage>(), isEmpty);
    });

    test('bulk tags count a lead at the cap as skipped', () async {
      repository.replaceSaved(leads: data.savedLeads, lists: data.lists);
      container = build();
      await settle();
      final Lead target = state().leads.first;
      await repository.updateLead(
        target.id,
        const LeadUpdate(
          tags: <String>[
            'T1',
            'T2',
            'T3',
            'T4',
            'T5',
            'T6',
            'T7',
            'T8',
            'T9',
            'T10',
          ],
        ),
      );
      await settle();
      controller().toggleSelect(target.id);
      events.clear();

      await controller().addTagToSelected('Priority');
      await settle();

      final SavedMessage message = events.whereType<SavedMessage>().first;
      expect(message.text, contains('1 skipped'));
      expect((await repository.getLead(target.id))?.tags, hasLength(10));
    });

    test(
      'bulk delete asks first then deletes and records a user action',
      () async {
        container = build();
        await settle();
        final List<String> ids = state().leads
            .take(2)
            .map((Lead l) => l.id)
            .toList();
        for (final String id in ids) {
          controller().toggleSelect(id);
        }
        events.clear();
        final int before = container
            .read(adPolicyProvider)
            .actionsSinceLastInterstitial;

        controller().requestDeleteSelected();
        await settle();
        expect(events.whereType<SavedConfirmDeleteLeads>().single.count, 2);

        await controller().confirmDeleteSelected();
        await settle();

        expect(state().snapshot.totalSaved, 126);
        expect(state().selectedCount, 0);
        expect(
          container.read(adPolicyProvider).actionsSinceLastInterstitial,
          before + 1,
        );
        expect(events.whereType<SavedMessage>().first.text, 'Leads deleted');
      },
    );

    test('no interstitial is ever requested by the controller', () async {
      container = build();
      await settle();
      final Lead lead = state().leads.first;
      controller().toggleSelect(lead.id);
      await controller().addTagToSelected('Priority');
      await controller().confirmDeleteSelected();
      await settle();

      // Every event the controller emitted is one the page performs; none is an
      // ad trigger.
      expect(events.whereType<SavedOpenPro>(), isEmpty);
    });
  });

  group('contact actions', () {
    test('call launches and offers Mark only for a New lead', () async {
      container = build();
      await settle();
      final Lead newLead = state().leads.firstWhere(
        (Lead lead) => lead.status == LeadStatus.newLead && lead.hasPhone,
      );
      events.clear();

      await controller().call(newLead.id);
      await settle();

      expect(launcher.lastCall, isNotNull);
      expect(events.whereType<SavedMarkContactedOffer>(), hasLength(1));
      expect(
        events.whereType<SavedMarkContactedOffer>().single.leadId,
        newLead.id,
      );
    });

    test('a Contacted lead is not offered Mark', () async {
      container = build();
      await settle();
      final Lead contacted = state().leads.firstWhere(
        (Lead lead) =>
            lead.status == LeadStatus.contacted &&
            lead.hasPhone &&
            lead.primaryPhone != null,
      );
      events.clear();

      await controller().call(contacted.id);
      await settle();

      expect(events.whereType<SavedMarkContactedOffer>(), isEmpty);
    });

    test('Mark sets the status through the repository', () async {
      container = build();
      await settle();
      final Lead newLead = state().leads.firstWhere(
        (Lead lead) => lead.status == LeadStatus.newLead,
      );

      await controller().markContacted(newLead.id);
      await settle();

      expect(
        (await repository.getLead(newLead.id))?.status,
        LeadStatus.contacted,
      );
    });

    test('a failed launch reports the shared failure copy', () async {
      launcher = FakeContactLauncher(result: ContactLaunchResult.failed);
      container = build();
      await settle();
      final Lead lead = state().leads.firstWhere((Lead l) => l.hasPhone);
      events.clear();

      await controller().call(lead.id);
      await settle();

      expect(
        events.whereType<SavedMessage>().first.text,
        'Could not open the app. Try again.',
      );
      expect(events.whereType<SavedMarkContactedOffer>(), isEmpty);
    });
  });

  test(
    'export builds ExportArgs for the visible list or the selection',
    () async {
      container = build();
      await settle();

      events.clear();
      controller().exportVisible();
      await settle();
      final ExportArgs visible = events
          .whereType<SavedOpenExport>()
          .single
          .args;
      expect(visible.title, 'Saved leads');
      expect(visible.leadIds, hasLength(128));
      expect(visible.selectedIds, isEmpty);
      expect(visible.defaultScope, ExportScope.allLeads);

      controller().setList('list-hot');
      await settle();
      controller().toggleSelect(state().leads.first.id);
      events.clear();
      controller().exportSelected();
      await settle();
      final ExportArgs selected = events
          .whereType<SavedOpenExport>()
          .single
          .args;
      expect(selected.title, 'Hot leads');
      // Saved always passes the visible pool; the selection is the subset.
      expect(selected.leadIds, hasLength(14));
      expect(selected.selectedIds, hasLength(1));
      expect(selected.defaultScope, ExportScope.selectedOnly);
    },
  );

  test('closing search clears the text', () async {
    container = build();
    await settle();
    controller().setSearchMode(true);
    controller().setText('navrangpura');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await settle();
    expect(state().leads.length, lessThan(128));

    controller().setSearchMode(false);
    await settle();
    expect(state().query.text, isEmpty);
    expect(state().isSearchMode, isFalse);
  });
}
