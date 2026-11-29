import 'dart:async';

import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/filters/filter_rules.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/features/filters/filters_args.dart';
import 'package:clienthunt/features/filters/filters_controller.dart';
import 'package:clienthunt/features/filters/filters_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const FiltersArgs defaultsArgs = FiltersArgs(
    initial: SearchFilters.defaults,
    sources: <LeadSource>{LeadSource.maps},
  );

  Future<(ProviderContainer, FiltersController, List<FiltersUiEvent>)> open({
    bool isPro = false,
    FiltersArgs args = defaultsArgs,
    AppSettings settings = const AppSettings(),
    Stream<Entitlements>? entitlements,
  }) async {
    final ProviderContainer container = ProviderContainer(
      overrides: [
        entitlementsProvider.overrideWith(
          (Ref ref) =>
              entitlements ??
              Stream<Entitlements>.value(
                isPro ? proEntitlements : freeEntitlements,
              ),
        ),
        settingsProvider.overrideWith(
          (Ref ref) => Stream<AppSettings>.value(settings),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(entitlementsProvider, (_, _) {});
    container.listen(settingsProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 10));
    // Keep one controller instance: with no listener an auto-dispose provider
    // is thrown away between reads.
    container.listen(filtersControllerProvider(args), (_, _) {});
    final FiltersController controller = container.read(
      filtersControllerProvider(args).notifier,
    );
    final List<FiltersUiEvent> events = <FiltersUiEvent>[];
    controller.events.listen(events.add);
    return (container, controller, events);
  }

  FiltersState stateOf(ProviderContainer container, FiltersArgs args) =>
      container.read(filtersControllerProvider(args));

  group('open and draft', () {
    test('starts from the initial filters unchanged on Free', () async {
      final (ProviderContainer container, FiltersController controller, _) =
          await open();
      final FiltersState state = container.read(
        filtersControllerProvider(defaultsArgs),
      );
      expect(state.initial, SearchFilters.defaults);
      expect(state.draft, SearchFilters.defaults);
      expect(state.hasChanges, isFalse);
      expect(state.activeCount, 0);
      expect(controller.events, isNotNull);
    });

    test('sanitizes a lapsed Pro draft but keeps the initial', () async {
      const FiltersArgs args = FiltersArgs(
        initial: SearchFilters(
          maxResults: 200,
          depth: SearchDepth.deep,
          noWebsite: true,
        ),
        sources: <LeadSource>{LeadSource.maps},
      );
      final (ProviderContainer container, _, _) = await open(args: args);
      final FiltersState state = stateOf(container, args);
      expect(state.initial.maxResults, 200);
      expect(state.initial.depth, SearchDepth.deep);
      expect(state.initial.noWebsite, isTrue);
      expect(state.draft.maxResults, 50);
      expect(state.draft.depth, SearchDepth.fast);
      expect(state.draft.noWebsite, isFalse);
      expect(state.hasChanges, isTrue);
    });

    test('keeps everything on Pro', () async {
      const FiltersArgs args = FiltersArgs(
        initial: SearchFilters(maxResults: 200, depth: SearchDepth.deep),
        sources: <LeadSource>{LeadSource.maps},
      );
      final (ProviderContainer container, _, _) = await open(
        isPro: true,
        args: args,
      );
      expect(stateOf(container, args).draft.maxResults, 200);
      expect(stateOf(container, args).draft.depth, SearchDepth.deep);
      expect(stateOf(container, args).hasChanges, isFalse);
    });

    test('defaults come from settings, like Home', () async {
      final (ProviderContainer container, _, _) = await open(
        settings: const AppSettings(maxResults: 25),
      );
      expect(stateOf(container, defaultsArgs).defaults.maxResults, 25);
    });
  });

  group('edits', () {
    test('toggling a contact flips only that field', () async {
      final (ProviderContainer container, FiltersController controller, _) =
          await open();
      controller.toggleContact(FiltersContactField.hasWebsite);
      final FiltersState state = stateOf(container, defaultsArgs);
      expect(state.draft.hasWebsite, isTrue);
      expect(state.draft.hasEmail, isTrue);
      expect(state.hasChanges, isTrue);
      expect(state.activeCount, 1);
    });

    test('reset returns to defaults and reports isDefault', () async {
      final (ProviderContainer container, FiltersController controller, _) =
          await open();
      controller
        ..toggleContact(FiltersContactField.hasSocial)
        ..setMinRating(4.5);
      controller.reset();
      final FiltersState state = stateOf(container, defaultsArgs);
      expect(state.draft, state.defaults);
      expect(state.isDefault, isTrue);
      expect(state.activeCount, 0);
    });

    test('rating and review nulls clear', () async {
      final (ProviderContainer container, FiltersController controller, _) =
          await open();
      controller
        ..setMinRating(4)
        ..setMinReviews(50)
        ..setMinRating(null)
        ..setMinReviews(null);
      final FiltersState state = stateOf(container, defaultsArgs);
      expect(state.draft.minRating, isNull);
      expect(state.draft.minReviews, isNull);
    });

    test('radius is clamped to the supported range', () async {
      final (ProviderContainer container, FiltersController controller, _) =
          await open();
      controller.setRadius(500);
      expect(stateOf(container, defaultsArgs).draft.radiusKm, kMaxRadiusKm);
      controller.setRadius(-4);
      expect(stateOf(container, defaultsArgs).draft.radiusKm, kMinRadiusKm);
    });

    test('country is a no-op while the list has one entry', () async {
      final (ProviderContainer container, FiltersController controller, _) =
          await open();
      controller.setCountry('India');
      expect(stateOf(container, defaultsArgs).draft.country, isNull);
    });
  });

  group('keywords', () {
    test('adds a normalized keyword', () async {
      final (ProviderContainer container, FiltersController controller, _) =
          await open();
      controller.addKeyword(KeywordTarget.include, '  dental   clinic ');
      final FiltersState state = stateOf(container, defaultsArgs);
      expect(state.draft.mustInclude, <String>['dental clinic']);
      expect(state.includeError, isNull);
    });

    test('reports an error without changing the list', () async {
      final (ProviderContainer container, FiltersController controller, _) =
          await open();
      controller.addKeyword(KeywordTarget.include, 'a');
      final FiltersState state = stateOf(container, defaultsArgs);
      expect(state.includeError, KeywordError.tooShort);
      expect(state.draft.mustInclude, isEmpty);
    });

    test('rejects a keyword in the other list and removes cleanly', () async {
      final (ProviderContainer container, FiltersController controller, _) =
          await open();
      controller
        ..addKeyword(KeywordTarget.include, 'dental')
        ..addKeyword(KeywordTarget.exclude, 'Dental');
      expect(
        stateOf(container, defaultsArgs).excludeError,
        KeywordError.inOtherList,
      );
      controller.removeKeyword(KeywordTarget.include, 'dental');
      expect(stateOf(container, defaultsArgs).draft.mustInclude, isEmpty);
    });
  });

  group('locks', () {
    test('a locked result cap opens Pro and changes nothing', () async {
      final (
        ProviderContainer container,
        FiltersController controller,
        List<FiltersUiEvent> events,
      ) = await open();
      controller.setMaxResults(200);
      await Future<void>.delayed(Duration.zero);
      expect(stateOf(container, defaultsArgs).draft.maxResults, 50);
      expect(
        events.whereType<FiltersOpenPro>().single.reason,
        LockReason.maxResultsRequiresPro,
      );
    });

    test('locked depth and no website open Pro with their reasons', () async {
      final (
        ProviderContainer container,
        FiltersController controller,
        List<FiltersUiEvent> events,
      ) = await open();
      controller
        ..setDepth(SearchDepth.deep)
        ..toggleContact(FiltersContactField.noWebsite);
      await Future<void>.delayed(Duration.zero);
      final List<LockReason> reasons = events
          .whereType<FiltersOpenPro>()
          .map((FiltersOpenPro event) => event.reason)
          .toList();
      expect(reasons, <LockReason>[
        LockReason.deepSearchRequiresPro,
        LockReason.noWebsiteFilterRequiresPro,
      ]);
      final FiltersState state = stateOf(container, defaultsArgs);
      expect(state.draft.depth, SearchDepth.fast);
      expect(state.draft.noWebsite, isFalse);
      expect(state.hasChanges, isFalse);
    });

    test('locks update live when the plan changes', () async {
      final StreamController<Entitlements> plans =
          StreamController<Entitlements>.broadcast();
      addTearDown(plans.close);
      plans.add(freeEntitlements);
      final (ProviderContainer container, FiltersController controller, _) =
          await open(entitlements: plans.stream);
      expect(
        stateOf(container, defaultsArgs).deepLockReason,
        LockReason.deepSearchRequiresPro,
      );

      plans.add(proEntitlements);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(stateOf(container, defaultsArgs).deepLockReason, isNull);

      controller.setMaxResults(200);
      expect(stateOf(container, defaultsArgs).draft.maxResults, 200);
    });
  });

  group('apply and close', () {
    test('apply emits the draft', () async {
      final (
        ProviderContainer _,
        FiltersController controller,
        List<FiltersUiEvent> events,
      ) = await open();
      controller
        ..toggleContact(FiltersContactField.hasWhatsApp)
        ..apply();
      await Future<void>.delayed(Duration.zero);
      final FiltersPop pop = events.whereType<FiltersPop>().single;
      expect(pop.result, isNotNull);
      expect(pop.result!.hasWhatsApp, isTrue);
    });

    test('closing with changes asks first', () async {
      final (
        ProviderContainer _,
        FiltersController controller,
        List<FiltersUiEvent> events,
      ) = await open();
      controller
        ..toggleContact(FiltersContactField.hasWebsite)
        ..requestClose();
      await Future<void>.delayed(Duration.zero);
      expect(events.whereType<FiltersConfirmDiscard>(), isNotEmpty);
      expect(events.whereType<FiltersPop>(), isEmpty);

      controller.discard();
      await Future<void>.delayed(Duration.zero);
      expect(events.whereType<FiltersPop>().single.result, isNull);
    });

    test('closing without changes pops with null immediately', () async {
      final (
        ProviderContainer _,
        FiltersController controller,
        List<FiltersUiEvent> events,
      ) = await open();
      controller.requestClose();
      await Future<void>.delayed(Duration.zero);
      expect(events.whereType<FiltersConfirmDiscard>(), isEmpty);
      expect(events.whereType<FiltersPop>().single.result, isNull);
    });
  });

  group('maps-only note', () {
    test('is hidden for Maps-only sources', () async {
      final (ProviderContainer container, _, _) = await open();
      expect(stateOf(container, defaultsArgs).showMapsOnlyNote, isFalse);
    });

    test('shows when any non-Maps source is included', () async {
      const FiltersArgs args = FiltersArgs(
        initial: SearchFilters.defaults,
        sources: <LeadSource>{LeadSource.maps, LeadSource.linkedin},
      );
      final (ProviderContainer container, _, _) = await open(args: args);
      expect(stateOf(container, args).showMapsOnlyNote, isTrue);
    });
  });
}
