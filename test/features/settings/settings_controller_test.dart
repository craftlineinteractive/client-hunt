import 'dart:async';

import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/theme/theme_mode_provider.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/contact_launcher.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:clienthunt/features/settings/settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds a container with the real fakes, zero latency and a chosen plan.
ProviderContainer _container({
  bool isPro = false,
  FakeLeadRepository? leads,
  FakeSearchHistoryRepository? history,
  FakeSettingsRepository? settings,
  bool privacyRequired = false,
}) {
  final FakeSubscriptionRepository subscription = FakeSubscriptionRepository(
    latency: Duration.zero,
    initialStatus: isPro
        ? SubscriptionStatus.pro(
            plan: ProPlan.yearly,
            renewsAt: DateTime(2027, 1, 12),
          )
        : const SubscriptionStatus.free(),
  );
  return ProviderContainer(
    overrides: [
      subscriptionRepositoryProvider.overrideWithValue(subscription),
      quotaRepositoryProvider.overrideWithValue(
        FakeQuotaRepository(remainingToday: 2, latency: Duration.zero),
      ),
      leadRepositoryProvider.overrideWithValue(
        leads ?? FakeLeadRepository(latency: Duration.zero),
      ),
      searchHistoryRepositoryProvider.overrideWithValue(
        history ?? FakeSearchHistoryRepository(latency: Duration.zero),
      ),
      settingsRepositoryProvider.overrideWithValue(
        settings ?? FakeSettingsRepository(latency: Duration.zero),
      ),
      adPrivacyServiceProvider.overrideWithValue(
        FakeAdPrivacyService(privacyOptionsRequired: privacyRequired),
      ),
    ],
  );
}

/// Lets stream emissions and provider rebuilds land.
Future<void> _settle() async {
  for (int index = 0; index < 6; index++) {
    await Future<void>.delayed(const Duration(milliseconds: 1));
  }
}

void main() {
  test('builds counts, storage and app version from the live stores', () async {
    final ProviderContainer container = _container();
    addTearDown(container.dispose);
    container.listen<SettingsState>(
      settingsControllerProvider,
      (SettingsState? previous, SettingsState next) {},
    );
    await _settle();

    final SettingsState state = container.read(settingsControllerProvider);
    expect(state.savedCount, 128);
    expect(state.listCount, 4);
    expect(state.historyCount, 2);
    expect(state.storage.bytes, greaterThan(128 * 640));
    expect(state.storage.label, startsWith('about '));
    expect(state.appVersion, '1.0.0 (1)');
    expect(state.isPro, isFalse);
    expect(state.privacyOptionsRequired, isFalse);
  });

  test('setTheme writes the one settings value', () async {
    final ProviderContainer container = _container();
    addTearDown(container.dispose);
    container.listen<SettingsState>(
      settingsControllerProvider,
      (SettingsState? previous, SettingsState next) {},
    );
    await _settle();

    await container
        .read(settingsControllerProvider.notifier)
        .setTheme(ThemeMode.dark);
    await _settle();

    expect(
      container.read(settingsRepositoryProvider),
      isA<FakeSettingsRepository>(),
    );
    expect(
      (container.read(settingsRepositoryProvider) as FakeSettingsRepository)
          .value
          .themeMode,
      ThemeMode.dark,
    );
    expect(
      container.read(settingsControllerProvider).settings.themeMode,
      ThemeMode.dark,
    );
    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  group('search defaults', () {
    test('a Free user cannot make a social source the default', () async {
      final ProviderContainer container = _container();
      addTearDown(container.dispose);
      container.listen<SettingsState>(
        settingsControllerProvider,
        (SettingsState? previous, SettingsState next) {},
      );
      await _settle();
      final List<SettingsUiEvent> events = <SettingsUiEvent>[];
      final StreamSubscription<SettingsUiEvent> sub = container
          .read(settingsControllerProvider.notifier)
          .events
          .listen(events.add);
      addTearDown(sub.cancel);

      await container
          .read(settingsControllerProvider.notifier)
          .setDefaultSources(<LeadSource>{
            LeadSource.maps,
            LeadSource.instagram,
          });

      expect(events, hasLength(1));
      expect(events.single, isA<SettingsOpenPro>());
      expect(
        (events.single as SettingsOpenPro).reason,
        LockReason.sourceRequiresPro,
      );
      expect(
        (container.read(settingsRepositoryProvider) as FakeSettingsRepository)
            .value
            .defaultSources,
        <LeadSource>{LeadSource.maps},
      );
    });

    test('Pro can select several sources and the value is stored', () async {
      final ProviderContainer container = _container(isPro: true);
      addTearDown(container.dispose);
      container.listen<SettingsState>(
        settingsControllerProvider,
        (SettingsState? previous, SettingsState next) {},
      );
      await _settle();

      await container
          .read(settingsControllerProvider.notifier)
          .setDefaultSources(<LeadSource>{
            LeadSource.maps,
            LeadSource.instagram,
            LeadSource.linkedin,
          });
      await _settle();

      expect(
        (container.read(settingsRepositoryProvider) as FakeSettingsRepository)
            .value
            .defaultSources,
        <LeadSource>{
          LeadSource.maps,
          LeadSource.instagram,
          LeadSource.linkedin,
        },
      );
      expect(
        container.read(settingsControllerProvider).sourcesValue,
        'Maps, Instagram, LinkedIn',
      );
    });

    test('an empty selection is refused', () async {
      final ProviderContainer container = _container(isPro: true);
      addTearDown(container.dispose);
      await _settle();
      final List<SettingsUiEvent> events = <SettingsUiEvent>[];
      final StreamSubscription<SettingsUiEvent> sub = container
          .read(settingsControllerProvider.notifier)
          .events
          .listen(events.add);
      addTearDown(sub.cancel);

      await container
          .read(settingsControllerProvider.notifier)
          .setDefaultSources(<LeadSource>{});

      expect(events.single, isA<SettingsMessage>());
      expect(
        (events.single as SettingsMessage).text,
        SettingsStrings.lastSourceRequired,
      );
    });

    test('Free cannot pick 100 results; Pro can', () async {
      final ProviderContainer free = _container();
      addTearDown(free.dispose);
      await _settle();
      final List<SettingsUiEvent> freeEvents = <SettingsUiEvent>[];
      final StreamSubscription<SettingsUiEvent> freeSub = free
          .read(settingsControllerProvider.notifier)
          .events
          .listen(freeEvents.add);
      addTearDown(freeSub.cancel);

      await free
          .read(settingsControllerProvider.notifier)
          .setDefaultMaxResults(100);
      expect(
        (freeEvents.single as SettingsOpenPro).reason,
        LockReason.maxResultsRequiresPro,
      );

      final ProviderContainer pro = _container(isPro: true);
      addTearDown(pro.dispose);
      pro.listen<SettingsState>(
        settingsControllerProvider,
        (SettingsState? previous, SettingsState next) {},
      );
      await _settle();
      await pro
          .read(settingsControllerProvider.notifier)
          .setDefaultMaxResults(100);
      await _settle();
      expect(
        (pro.read(settingsRepositoryProvider) as FakeSettingsRepository)
            .value
            .maxResults,
        100,
      );
      expect(pro.read(settingsControllerProvider).settings.maxResults, 100);
    });

    test('the switches write their own fields only', () async {
      final ProviderContainer container = _container();
      addTearDown(container.dispose);
      await _settle();
      final SettingsController controller = container.read(
        settingsControllerProvider.notifier,
      );

      await controller.toggleDedupe(false);
      await controller.toggleSkipSaved(false);
      await controller.toggleAdPersonalization(false);
      await _settle();

      final AppSettings value =
          (container.read(settingsRepositoryProvider) as FakeSettingsRepository)
              .value;
      expect(value.dedupe, isFalse);
      expect(value.skipSaved, isFalse);
      expect(value.adPersonalization, isFalse);
      expect(value.maxResults, 50);
    });
  });

  group('data actions', () {
    test('clear history asks, then clears only history', () async {
      final FakeLeadRepository leads = FakeLeadRepository(
        latency: Duration.zero,
      );
      final FakeSearchHistoryRepository history = FakeSearchHistoryRepository(
        latency: Duration.zero,
      );
      final ProviderContainer container = _container(
        leads: leads,
        history: history,
      );
      addTearDown(container.dispose);
      container.listen<SettingsState>(
        settingsControllerProvider,
        (SettingsState? previous, SettingsState next) {},
      );
      await _settle();
      final List<SettingsUiEvent> events = <SettingsUiEvent>[];
      final StreamSubscription<SettingsUiEvent> sub = container
          .read(settingsControllerProvider.notifier)
          .events
          .listen(events.add);
      addTearDown(sub.cancel);

      container.read(settingsControllerProvider.notifier).requestClearHistory();
      await _settle();
      expect(events.last, isA<SettingsConfirmClearHistory>());

      await container
          .read(settingsControllerProvider.notifier)
          .confirmClearHistory();
      await _settle();

      expect((await history.watchRecent().first), isEmpty);
      expect(await leads.savedCount(), 128);
      expect(container.read(settingsControllerProvider).historyCount, 0);
      expect(events.last, isA<SettingsMessage>());
      expect(
        (events.last as SettingsMessage).text,
        SettingsStrings.historyClearedToast,
      );
    });

    test(
      'clear saved asks with the count, deletes and reports the number',
      () async {
        final FakeLeadRepository leads = FakeLeadRepository(
          latency: Duration.zero,
        );
        final ProviderContainer container = _container(leads: leads);
        addTearDown(container.dispose);
        container.listen<SettingsState>(
          settingsControllerProvider,
          (SettingsState? previous, SettingsState next) {},
        );
        await _settle();
        final List<SettingsUiEvent> events = <SettingsUiEvent>[];
        final StreamSubscription<SettingsUiEvent> sub = container
            .read(settingsControllerProvider.notifier)
            .events
            .listen(events.add);
        addTearDown(sub.cancel);

        container.read(settingsControllerProvider.notifier).requestClearSaved();
        await _settle();
        expect((events.single as SettingsConfirmClearSaved).count, 128);

        await container
            .read(settingsControllerProvider.notifier)
            .confirmClearSaved();
        await _settle();

        expect(await leads.savedCount(), 0);
        expect(container.read(settingsControllerProvider).savedCount, 0);
        expect(container.read(settingsControllerProvider).listCount, 4);
        expect(
          (container.read(leadRepositoryProvider) as FakeLeadRepository)
              .watchLists()
              .first,
          completion(
            everyElement(predicate<LeadList>((LeadList l) => l.count == 0)),
          ),
        );
        expect(
          (events.last as SettingsMessage).text,
          SettingsStrings.leadsClearedToast(128),
        );
      },
    );

    test('reset asks, then resets settings only', () async {
      final FakeSettingsRepository settings = FakeSettingsRepository(
        initial: const AppSettings(themeMode: ThemeMode.dark, maxResults: 200),
        latency: Duration.zero,
      );
      final FakeLeadRepository leads = FakeLeadRepository(
        latency: Duration.zero,
      );
      final ProviderContainer container = _container(
        leads: leads,
        settings: settings,
      );
      addTearDown(container.dispose);
      container.listen<SettingsState>(
        settingsControllerProvider,
        (SettingsState? previous, SettingsState next) {},
      );
      await _settle();
      final List<SettingsUiEvent> events = <SettingsUiEvent>[];
      final StreamSubscription<SettingsUiEvent> sub = container
          .read(settingsControllerProvider.notifier)
          .events
          .listen(events.add);
      addTearDown(sub.cancel);

      container.read(settingsControllerProvider.notifier).requestReset();
      await _settle();
      expect(events.single, isA<SettingsConfirmReset>());

      await container.read(settingsControllerProvider.notifier).confirmReset();
      await _settle();

      expect(settings.value, AppSettings.defaults);
      expect(await leads.savedCount(), 128);
      expect(
        (events.last as SettingsMessage).text,
        SettingsStrings.settingsResetToast,
      );
    });

    test('the controller never changes subscription or quota', () async {
      final ProviderContainer container = _container(
        isPro: true,
        leads: FakeLeadRepository(latency: Duration.zero),
        history: FakeSearchHistoryRepository(latency: Duration.zero),
      );
      addTearDown(container.dispose);
      container.listen<SettingsState>(
        settingsControllerProvider,
        (SettingsState? previous, SettingsState next) {},
      );
      await _settle();
      final SubscriptionStatus before = container
          .read(subscriptionStatusProvider)
          .value!;
      final int remaining = await container
          .read(quotaRepositoryProvider)
          .watchRemainingToday()
          .first;
      final SettingsController controller = container.read(
        settingsControllerProvider.notifier,
      );

      await controller.confirmClearHistory();
      await controller.confirmClearSaved();
      await controller.confirmReset();
      await _settle();

      expect(container.read(subscriptionStatusProvider).value, before);
      expect(
        await container
            .read(quotaRepositoryProvider)
            .watchRemainingToday()
            .first,
        remaining,
      );
    });
  });

  group('export all saved', () {
    test('opens Export with every saved lead when there are some', () async {
      final ProviderContainer container = _container();
      addTearDown(container.dispose);
      await _settle();
      final List<SettingsUiEvent> events = <SettingsUiEvent>[];
      final StreamSubscription<SettingsUiEvent> sub = container
          .read(settingsControllerProvider.notifier)
          .events
          .listen(events.add);
      addTearDown(sub.cancel);

      await container
          .read(settingsControllerProvider.notifier)
          .exportAllSaved();
      await _settle();

      final SettingsOpenExport event = events.single as SettingsOpenExport;
      expect(event.args.title, SavedStrings.title);
      expect(event.args.poolCount, 128);
      expect(event.args.resultCount, 128);
      expect(event.args.leadIds.toSet(), hasLength(128));
    });

    test('shows a snackbar when nothing is saved', () async {
      final FakeLeadRepository leads = FakeLeadRepository(
        latency: Duration.zero,
      );
      await leads.deleteAllSaved();
      final ProviderContainer container = _container(leads: leads);
      addTearDown(container.dispose);
      await _settle();
      final List<SettingsUiEvent> events = <SettingsUiEvent>[];
      final StreamSubscription<SettingsUiEvent> sub = container
          .read(settingsControllerProvider.notifier)
          .events
          .listen(events.add);
      addTearDown(sub.cancel);

      await container
          .read(settingsControllerProvider.notifier)
          .exportAllSaved();
      await _settle();

      expect(
        (events.single as SettingsMessage).text,
        SettingsStrings.noSavedLeads,
      );
    });
  });

  test('privacy options follow the ad service requirement', () async {
    final ProviderContainer required = _container(privacyRequired: true);
    addTearDown(required.dispose);
    await _settle();
    expect(
      required.read(settingsControllerProvider).privacyOptionsRequired,
      isTrue,
    );

    final ProviderContainer notRequired = _container();
    addTearDown(notRequired.dispose);
    await _settle();
    expect(
      notRequired.read(settingsControllerProvider).privacyOptionsRequired,
      isFalse,
    );
  });

  test('support and store actions record their calls', () async {
    final FakeStoreActions stores = FakeStoreActions();
    final FakeContactLauncher launcher = FakeContactLauncher();
    final FakeShareService share = FakeShareService();
    final FakeAdPrivacyService privacy = FakeAdPrivacyService(
      privacyOptionsRequired: true,
    );
    final ProviderContainer container = ProviderContainer(
      overrides: [
        storeActionsProvider.overrideWithValue(stores),
        contactLauncherProvider.overrideWithValue(launcher),
        shareServiceProvider.overrideWithValue(share),
        adPrivacyServiceProvider.overrideWithValue(privacy),
      ],
    );
    addTearDown(container.dispose);
    await _settle();
    final SettingsController controller = container.read(
      settingsControllerProvider.notifier,
    );

    await controller.rate();
    await controller.resetAdvertisingId();
    await controller.share();
    await controller.sendFeedback();
    await controller.contactSupport();
    await controller.showPrivacyOptions();

    expect(stores.rateCalls, 1);
    expect(stores.adSettingsCalls, 1);
    expect(share.shared.single, contains('play.google.com'));
    expect(launcher.calls, hasLength(2));
    expect(
      launcher.calls.every(
        (ContactLaunchRecord r) => r.channel == ContactChannel.email,
      ),
      isTrue,
    );
    expect(privacy.showCalls, 1);
  });

  test('the debug gallery event is gated by the debug flag', () async {
    final ProviderContainer off = ProviderContainer(
      overrides: [debugToolsEnabledProvider.overrideWithValue(false)],
    );
    addTearDown(off.dispose);
    await _settle();
    final List<SettingsUiEvent> offEvents = <SettingsUiEvent>[];
    final StreamSubscription<SettingsUiEvent> sub = off
        .read(settingsControllerProvider.notifier)
        .events
        .listen(offEvents.add);
    addTearDown(sub.cancel);
    off.read(settingsControllerProvider.notifier).openGallery();
    await _settle();
    expect(offEvents, isEmpty);

    final ProviderContainer on = ProviderContainer(
      overrides: [debugToolsEnabledProvider.overrideWithValue(true)],
    );
    addTearDown(on.dispose);
    await _settle();
    final List<SettingsUiEvent> onEvents = <SettingsUiEvent>[];
    final StreamSubscription<SettingsUiEvent> onSub = on
        .read(settingsControllerProvider.notifier)
        .events
        .listen(onEvents.add);
    addTearDown(onSub.cancel);
    on.read(settingsControllerProvider.notifier).openGallery();
    await _settle();
    expect(onEvents.single, isA<SettingsOpenGallery>());
  });
}
