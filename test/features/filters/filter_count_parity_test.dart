import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/lead_search_engine.dart';
import 'package:clienthunt/features/filters/filters_args.dart';
import 'package:clienthunt/features/filters/filters_controller.dart';
import 'package:clienthunt/features/filters/filters_state.dart';
import 'package:clienthunt/features/home/home_controller.dart';
import 'package:clienthunt/features/home/home_state.dart';
import 'package:clienthunt/features/results/results_controller.dart';
import 'package:clienthunt/features/results/results_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// One filter-count invariant: the Home badge, the Filters caption and a direct
/// `SearchFilters.deviationCount` call always agree, because they share one
/// defaults value and one comparison.
void main() {
  /// Lets the settings, subscription and defaults streams deliver.
  Future<void> settle() async {
    for (int i = 0; i < 12; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<_Harness> setUpHarness({
    AppSettings settings = const AppSettings(),
    bool isPro = false,
  }) async {
    final FakeSettingsRepository settingsRepository = FakeSettingsRepository(
      initial: settings,
      latency: Duration.zero,
    );
    final FakeSubscriptionRepository subscriptions = FakeSubscriptionRepository(
      latency: Duration.zero,
      slowLatency: Duration.zero,
    )..setPro(isPro);
    final ProviderContainer container = ProviderContainer(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settingsRepository),
        fakeSubscriptionRepositoryProvider.overrideWithValue(subscriptions),
        leadSearchEngineProvider.overrideWithValue(
          FakeLeadSearchEngine(data: DummyData.build()),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen<AsyncValue<AppSettings>>(settingsProvider, (_, _) {});
    container.listen<AsyncValue<Entitlements>>(entitlementsProvider, (_, _) {});
    container.listen<HomeState>(homeControllerProvider, (_, _) {});
    await settle();
    return _Harness(container, settingsRepository, subscriptions);
  }

  FiltersState openFilters(
    _Harness harness, {
    required SearchFilters initial,
    required Set<LeadSource> sources,
  }) {
    final FiltersArgs args = FiltersArgs(initial: initial, sources: sources);
    harness.container.listen<FiltersState>(filtersControllerProvider(args), (
      _,
      _,
    ) {});
    return harness.container.read(filtersControllerProvider(args));
  }

  HomeState home(_Harness harness) =>
      harness.container.read(homeControllerProvider);

  SearchFilters effectiveDefaults(_Harness harness) =>
      harness.container.read(effectiveDefaultFiltersProvider);

  /// Home's badge count and the caption the Filters screen would show for the
  /// filters Home is holding.
  (int, int) counts(_Harness harness) {
    final HomeState form = home(harness);
    final FiltersState filters = openFilters(
      harness,
      initial: form.filters,
      sources: form.sources,
    );
    return (form.activeFilterCount, filters.activeCount);
  }

  ResultsController openResults(_Harness harness) {
    final HomeController homeController = harness.container.read(
      homeControllerProvider.notifier,
    );
    homeController
      ..setNiche('Dentists')
      ..setLocation('Ahmedabad');
    final SearchRequest request = homeController.buildRequest(
      id: 'parity-search',
    );
    harness.container.listen<ResultsState>(
      resultsControllerProvider(request),
      (_, _) {},
    );
    return harness.container.read(resultsControllerProvider(request).notifier);
  }

  group('a defaults change keeps one count', () {
    test('Results retry keeps the effective defaults, not a literal', () async {
      final _Harness harness = await setUpHarness(
        settings: const AppSettings(maxResults: 100),
        isPro: true,
      );
      final ResultsController results = openResults(harness);
      await settle();

      expect(results.state.defaults, effectiveDefaults(harness));

      results.retry();
      await settle();

      expect(
        results.state.defaults,
        effectiveDefaults(harness),
        reason: 'retry must not fall back to the literal SearchFilters.defaults',
      );
      expect(results.state.activeFilters, effectiveDefaults(harness));
    });

    test(
      'Filters follows a settings change while its draft is untouched',
      () async {
        final _Harness harness = await setUpHarness(
          settings: const AppSettings(maxResults: 50),
        );
        final SearchFilters defaults = effectiveDefaults(harness);
        final FiltersState before = openFilters(
          harness,
          initial: defaults,
          sources: const <LeadSource>{LeadSource.maps},
        );
        expect(before.activeCount, 0);

        await harness.settings.update(const AppSettings(maxResults: 50));
        harness.subscriptions.setPro(true);
        await settle();
        await harness.settings.update(const AppSettings(maxResults: 100));
        await settle();

        final FiltersState after = openFilters(
          harness,
          initial: defaults,
          sources: const <LeadSource>{LeadSource.maps},
        );
        expect(home(harness).activeFilterCount, 0);
        expect(
          after.defaults,
          effectiveDefaults(harness),
          reason: 'Reset must land on the live effective defaults',
        );
        expect(after.activeCount, home(harness).activeFilterCount);
      },
    );

    test(
      'Results follows a defaults change, so its Filters caption is zero',
      () async {
        final _Harness harness = await setUpHarness(
          settings: const AppSettings(maxResults: 50),
          isPro: true,
        );
        final ResultsController results = openResults(harness);
        await settle();
        expect(results.state.activeFilters, effectiveDefaults(harness));

        await harness.settings.update(const AppSettings(maxResults: 100));
        await settle();

        expect(home(harness).activeFilterCount, 0);
        expect(results.state.defaults.maxResults, 100);
        expect(results.state.activeFilters.maxResults, 100);

        final FiltersState opened = openFilters(
          harness,
          initial: results.state.activeFilters,
          sources: const <LeadSource>{LeadSource.maps},
        );
        expect(opened.activeCount, home(harness).activeFilterCount);
      },
    );
  });

  group('each quick toggle counts on both surfaces', () {
    for (final HomeQuickFilter toggle in HomeQuickFilter.values) {
      test('${toggle.name} on and off', () async {
        final _Harness harness = await setUpHarness();
        final HomeController controller = harness.container.read(
          homeControllerProvider.notifier,
        );
        expect(counts(harness), (0, 0));

        controller.toggleQuick(toggle);
        await settle();
        expect(counts(harness), (1, 1));

        controller.toggleQuick(toggle);
        await settle();
        expect(counts(harness), (0, 0));
      });
    }

    test('dedupe and skipSaved defaults changed in Settings', () async {
      final _Harness harness = await setUpHarness();
      await harness.settings.update(
        const AppSettings(dedupe: false, skipSaved: false),
      );
      await settle();
      expect(counts(harness), (0, 0));

      final FiltersState filters = openFilters(
        harness,
        initial: home(harness).filters,
        sources: home(harness).sources,
      );
      expect(filters.draft.dedupe, isFalse);
      expect(filters.draft.skipSaved, isFalse);
    });

    test('default sources changed in Settings', () async {
      final _Harness harness = await setUpHarness(isPro: true);
      await harness.settings.update(
        const AppSettings(
          defaultSources: <LeadSource>{LeadSource.maps, LeadSource.instagram},
        ),
      );
      await settle();
      expect(
        home(harness).sources,
        const <LeadSource>{LeadSource.maps, LeadSource.instagram},
      );
      expect(counts(harness), (0, 0));
    });
  });

  group('Pro to Free while Home is untouched and customized', () {
    test('untouched form follows the downgrade and stays at zero', () async {
      final _Harness harness = await setUpHarness(
        settings: const AppSettings(maxResults: 200),
        isPro: true,
      );
      expect(home(harness).filters.maxResults, 200);

      harness.subscriptions.setPro(false);
      await settle();

      expect(home(harness).filters.maxResults, 50);
      expect(counts(harness), (0, 0));
    });

    test('customized form is sanitized and counted on both surfaces', () async {
      final _Harness harness = await setUpHarness(
        settings: const AppSettings(maxResults: 200),
        isPro: true,
      );
      harness.container
          .read(homeControllerProvider.notifier)
          .toggleQuick(HomeQuickFilter.website);
      await settle();
      expect(counts(harness), (1, 1));

      harness.subscriptions.setPro(false);
      await settle();

      expect(home(harness).filters.hasWebsite, isTrue);
      expect(home(harness).filters.maxResults, 50);
      expect(counts(harness), (1, 1));
    });
  });

  group('invariant: badge == caption == deviationCount', () {
    final List<AppSettings> settingsTable = <AppSettings>[
      const AppSettings(),
      const AppSettings(maxResults: 25),
      const AppSettings(maxResults: 100),
      const AppSettings(maxResults: 200),
      const AppSettings(dedupe: false),
      const AppSettings(skipSaved: false),
      const AppSettings(dedupe: false, skipSaved: false),
      const AppSettings(maxResults: 100, dedupe: false, skipSaved: false),
    ];

    int caseIndex = 0;
    for (final AppSettings settings in settingsTable) {
      for (final bool isPro in <bool>[false, true]) {
        for (final int edit in <int>[0, 1, 2]) {
          caseIndex++;
          test(
            'case $caseIndex: ${settings.maxResults} results, '
            'pro=$isPro, edit=$edit',
            () async {
              final _Harness harness = await setUpHarness(
                settings: settings,
                isPro: isPro,
              );
              final HomeController controller = harness.container.read(
                homeControllerProvider.notifier,
              );
              switch (edit) {
                case 0:
                  break;
                case 1:
                  controller.toggleQuick(HomeQuickFilter.website);
                case 2:
                  controller.applyFilters(
                    home(harness).filters.copyWith(radiusKm: 60, minRating: 4),
                  );
              }
              await settle();

              final HomeState form = home(harness);
              final SearchFilters defaults = effectiveDefaults(harness);
              final FiltersArgs args = FiltersArgs(
                initial: form.filters,
                sources: form.sources,
              );
              harness.container.listen<FiltersState>(
                filtersControllerProvider(args),
                (_, _) {},
              );
              final FiltersController filtersController = harness.container
                  .read(filtersControllerProvider(args).notifier);
              FiltersState filters = harness.container.read(
                filtersControllerProvider(args),
              );
              final int direct = form.filters.deviationCount(defaults);

              expect(form.activeFilterCount, direct);
              expect(filters.activeCount, direct);
              expect(filters.defaults, defaults);

              filtersController.reset();
              filters = harness.container.read(
                filtersControllerProvider(args),
              );
              expect(filters.activeCount, 0);
              expect(filters.draft, defaults);
              expect(filters.isDefault, isTrue);
            },
          );
        }
      }
    }
  });
}

/// The container plus the two fakes a test drives.
class _Harness {
  _Harness(this.container, this.settings, this.subscriptions);

  final ProviderContainer container;
  final FakeSettingsRepository settings;
  final FakeSubscriptionRepository subscriptions;
}
