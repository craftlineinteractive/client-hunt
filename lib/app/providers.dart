import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/router/app_router.dart';
import '../data/db/app_database.dart';
import '../data/db/db_lead_repository.dart';
import '../data/db/db_search_history_repository.dart';
import '../data/fake/fake.dart';
import '../data/platform/method_channel_app_night_mode.dart';
import '../data/prefs/caching_subscription_repository.dart';
import '../data/prefs/key_value_store.dart';
import '../data/prefs/persistent_quota_repository.dart';
import '../data/prefs/persistent_settings_repository.dart';
import '../data/prefs/subscription_cache_codec.dart';
import '../data/reminders/local_reminder_scheduler.dart';
import '../domain/ads/ad_coordinator.dart';
import '../domain/ads/ad_policy.dart';
import '../domain/entitlements/entitlements.dart';
import '../domain/entitlements/feature_gate.dart';
import '../domain/models/models.dart';
import '../domain/platform/app_night_mode.dart';
import '../domain/reminders/reminder_scheduler.dart';
import '../domain/repositories/ad_service.dart';
import '../domain/repositories/location_service.dart';
import '../domain/repositories/repositories.dart';
import '../domain/saved/saved_query.dart';
import '../domain/settings/ad_privacy_service.dart';
import '../domain/settings/app_info_service.dart';
import '../domain/settings/store_actions.dart';
import '../domain/subscription/subscription_status.dart';
import 'app_environment.dart';

/// **The provider graph — the seam between UI and data.**
///
/// One provider per domain interface, each returning the fake by default:
///
/// | Provider | Interface | Development source |
/// |---|---|---|
/// | `leadSearchEngineProvider` | `LeadSearchEngine` | `FakeLeadSearchEngine` |
/// | `leadRepositoryProvider` | `LeadRepository` | `FakeLeadRepository` |
/// | `searchHistoryRepositoryProvider` | `SearchHistoryRepository` | fake |
/// | `settingsRepositoryProvider` | `SettingsRepository` | fake |
/// | `quotaRepositoryProvider` | `QuotaRepository` | fake |
/// | `subscriptionRepositoryProvider` | `SubscriptionRepository` | fake |
/// | `exportServiceProvider` | `ExportService` | fake |
///
/// Screens must depend on the *interfaces*: watch a provider, call its methods,
/// and never import `data/fake`. Prompts C and D replace the implementations here
/// — no screen or widget changes. Tests override any provider with
/// `overrideWithValue(...)`.
///
/// The whole graph reads from one [dummyDataSetProvider] so the saved store, the
/// search results and the history agree about the same 42 and 128 leads.

/// The single demo data snapshot every fake is built from.
final Provider<DummyDataSet> dummyDataSetProvider = Provider<DummyDataSet>(
  (Ref ref) => DummyData.build(),
);

/// Runs searches. Rebuilt when the debug scenario changes, so the *next* search
/// uses the new scenario without disturbing existing state.
final Provider<LeadSearchEngine> leadSearchEngineProvider =
    Provider<LeadSearchEngine>((Ref ref) {
      return FakeLeadSearchEngine(
        scenario: ref.watch(fakeScenarioProvider),
        data: ref.watch(dummyDataSetProvider),
      );
    });

/// Which store this build uses. The only place the choice is made.
final Provider<AppEnvironment> appEnvironmentProvider =
    Provider<AppEnvironment>((Ref ref) => AppEnvironment.forBuild());

/// The app database: one lazy instance for the app's lifetime.
///
/// Creating it does no I/O; the file opens on the first query, so startup never
/// waits for storage. Tests that want a real store override this with their own
/// `AppDatabase.memory()`.
final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((
  Ref ref,
) {
  final AppDatabase database = AppDatabase.lazy();
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

/// Saved leads and lists.
final Provider<LeadRepository> leadRepositoryProvider =
    Provider<LeadRepository>((Ref ref) {
      if (!ref.watch(appEnvironmentProvider).usesDatabase) {
        return FakeLeadRepository(data: ref.watch(dummyDataSetProvider));
      }
      return DbLeadRepository(ref.watch(appDatabaseProvider));
    });

/// Recent searches.
final Provider<SearchHistoryRepository> searchHistoryRepositoryProvider =
    Provider<SearchHistoryRepository>((Ref ref) {
      if (!ref.watch(appEnvironmentProvider).usesDatabase) {
        return FakeSearchHistoryRepository(
          data: ref.watch(dummyDataSetProvider),
        );
      }
      return DbSearchHistoryRepository(ref.watch(appDatabaseProvider));
    });

/// The key/value store loaded before the first frame, or null.
///
/// Null in tests and in any build that does not override it: settings then come
/// from the in-memory fake, so every existing widget test keeps its behaviour.
/// `main` overrides this with the store `AppStartup` loaded.
final Provider<KeyValueStore?> preferencesStoreProvider =
    Provider<KeyValueStore?>((Ref ref) => null);

/// Settings as known before the first frame: the stored value, or the defaults
/// when storage was slow, empty or broken. Used as the synchronous fallback for
/// the theme so the first frame is already in the right mode.
final Provider<AppSettings> startupSettingsProvider = Provider<AppSettings>(
  (Ref ref) => AppSettings.defaults,
);

/// App settings: persisted when a store exists, in-memory otherwise.
final Provider<SettingsRepository> settingsRepositoryProvider =
    Provider<SettingsRepository>((Ref ref) {
      final KeyValueStore? store = ref.watch(preferencesStoreProvider);
      if (store == null) {
        return FakeSettingsRepository();
      }
      return PersistentSettingsRepository(
        store,
        initial: ref.watch(startupSettingsProvider),
      );
    });

/// Today's free search count: persisted by local date when a store exists.
final Provider<QuotaRepository> quotaRepositoryProvider =
    Provider<QuotaRepository>((Ref ref) {
      final KeyValueStore? store = ref.watch(preferencesStoreProvider);
      if (store == null) {
        return FakeQuotaRepository();
      }
      final PersistentQuotaRepository repository = PersistentQuotaRepository(
        store,
        // The debug clock decides which local day the count belongs to.
        clock: ref.watch(debugClockProvider),
      );
      ref.onDispose(() => unawaited(repository.dispose()));
      return repository;
    });

/// The stateful development billing simulation.
///
/// A single instance for the app's lifetime, so a purchase or restore survives
/// navigation and every listener sees the same status. The gallery talks to this
/// object directly for its debug outcomes; screens only see
/// [subscriptionRepositoryProvider].
final Provider<FakeSubscriptionRepository> fakeSubscriptionRepositoryProvider =
    Provider<FakeSubscriptionRepository>((Ref ref) {
      return FakeSubscriptionRepository();
    });

/// Asks the store whether the cached subscription still holds.
///
/// The fake default confirms; the gallery can switch it to expired or
/// unreachable. Prompt E supplies the Play Billing reconciler.
final Provider<FakeSubscriptionReconciler> subscriptionReconcilerProvider =
    Provider<FakeSubscriptionReconciler>((Ref ref) {
      return FakeSubscriptionReconciler();
    });

/// The subscription status the first frame may act on, from the cached store.
///
/// Free by default; `main` overrides it with the value `AppStartup` derived. The
/// entitlement providers fall back to this, never to Free blindly, so a paying
/// user sees Pro from frame one.
final Provider<SubscriptionStatus> startupSubscriptionStatusProvider =
    Provider<SubscriptionStatus>((Ref ref) => const SubscriptionStatus.free());

/// The subscription source screens depend on.
///
/// With a preferences store this is the caching wrapper: cached status first,
/// then one reconcile with the store, with the offline grace rule in between.
/// Without one (tests) it is the fake directly.
final Provider<SubscriptionRepository> subscriptionRepositoryProvider =
    Provider<SubscriptionRepository>((Ref ref) {
      final SubscriptionRepository source = ref.watch(
        fakeSubscriptionRepositoryProvider,
      );
      final KeyValueStore? store = ref.watch(preferencesStoreProvider);
      if (store == null) {
        return source;
      }
      final CachingSubscriptionRepository repository =
          CachingSubscriptionRepository(
            source: source,
            reconciler: ref.watch(subscriptionReconcilerProvider),
            store: store,
            initial: SubscriptionCacheCodec.read(store),
            // The debug clock decides whether the grace window has lapsed.
            clock: ref.watch(debugClockProvider),
          );
      ref.onDispose(() => unawaited(repository.dispose()));
      return repository;
    });

/// The live status: Free or Pro, plan and renewal date.
final StreamProvider<SubscriptionStatus> subscriptionStatusProvider =
    StreamProvider<SubscriptionStatus>((Ref ref) {
      return ref.watch(subscriptionRepositoryProvider).watchStatus();
    });

/// Export file writing and clipboard helpers.
///
/// The debug switches are watched, so toggling "slow" or "fails" in the gallery
/// rebuilds the fake for the next export without disturbing the screen.
final Provider<ExportService> exportServiceProvider = Provider<ExportService>((
  Ref ref,
) {
  final FakeExportConfig config = ref.watch(fakeExportConfigProvider);
  return FakeExportService(
    latency: config.isSlow
        ? const Duration(milliseconds: 2500)
        : const Duration(milliseconds: 250),
    failure: config.fails ? ExportFailureKind.diskFull : null,
  );
});

/// The clock the export screen uses to date its suggested file name.
///
/// A provider so tests can pin the date. The screen never remembers the name.
final Provider<DateTime Function()> exportClockProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);

/// Schedules follow-up reminders.
///
/// Real notifications whenever the app has its preferences store (a real launch,
/// debug or release). Tests and any headless build get the recording fake, which
/// is also what the widget tests override explicitly.
final Provider<ReminderScheduler> reminderSchedulerProvider =
    Provider<ReminderScheduler>((Ref ref) {
      if (ref.watch(preferencesStoreProvider) == null) {
        final FakeReminderScheduler fake = FakeReminderScheduler();
        ref.onDispose(() => unawaited(fake.dispose()));
        return fake;
      }
      final LocalReminderScheduler scheduler = LocalReminderScheduler();
      ref.onDispose(() => unawaited(scheduler.dispose()));
      return scheduler;
    });

/// The reminder API the screens see; identical to [reminderSchedulerProvider],
/// named for readability at the call sites that only schedule and cancel.
final Provider<ReminderScheduler> schedulingProvider =
    reminderSchedulerProvider;

/// Opens the dialler, WhatsApp, the mail composer and the browser.
///
/// A fake that records attempts in B2; prompt D supplies the platform-intent
/// implementation behind the same interface. Copy actions do **not** use this:
/// they go to Flutter's own `Clipboard`.
final Provider<ContactLauncher> contactLauncherProvider =
    Provider<ContactLauncher>((Ref ref) => FakeContactLauncher());

/// Opens the platform share sheet with a plain-text block.
///
/// A recorder in B3; prompt D supplies the real implementation behind the same
/// interface (no `share_plus` dependency yet).
final Provider<ShareService> shareServiceProvider = Provider<ShareService>((
  Ref ref,
) {
  final FakeExportConfig config = ref.watch(fakeExportConfigProvider);
  return FakeShareService(
    result: config.shareUnavailable
        ? ContactLaunchResult.unavailable
        : ContactLaunchResult.launched,
  );
});

/// Live entitlements derived from [subscriptionStatusProvider].
///
/// This is the only bridge from a tier to limits. While the stream has not
/// emitted yet, or if it errors, callers fall back to the status loaded from the
/// cache before the first frame ([startupSubscriptionStatusProvider]) — never to
/// Pro unconditionally, and never to Free when the cache says otherwise.
final StreamProvider<Entitlements> entitlementsProvider =
    StreamProvider<Entitlements>((Ref ref) {
      return ref
          .watch(subscriptionRepositoryProvider)
          .watchStatus()
          .map((SubscriptionStatus status) => status.entitlements);
    });

/// The entitlements every read path should use.
///
/// The live value once the subscription stream has emitted; before that, the
/// status derived from the cache at startup. A paying user therefore has Pro from
/// the first frame, and a Free user never gets a frame of Pro.
final Provider<Entitlements> currentEntitlementsProvider =
    Provider<Entitlements>((Ref ref) {
      return ref.watch(entitlementsProvider).value ??
          ref.watch(startupSubscriptionStatusProvider).entitlements;
    });

/// The gate screens use: `ref.watch(featureGateProvider).canUseSource(...)`.
///
/// Falls back to Free until entitlements arrive, so a cold start can never grant
/// a Pro feature for a frame.
final Provider<FeatureGate> featureGateProvider = Provider<FeatureGate>((
  Ref ref,
) {
  final Entitlements entitlements =
      ref.watch(entitlementsProvider).value ??
      ref.watch(startupSubscriptionStatusProvider).entitlements;
  return FeatureGate(entitlements);
});

/// The user's settings, streamed. Home reads its defaults from here.
final StreamProvider<AppSettings> settingsProvider =
    StreamProvider<AppSettings>(
      (Ref ref) => ref.watch(settingsRepositoryProvider).watch(),
    );

/// **The effective search defaults: settings, clamped to the current plan.**
///
/// The single value Home starts from, Filters resets to, and both the Home badge
/// and the Filters caption count deviations against. A change to a default or to
/// the plan updates every one of them at once.
final Provider<SearchFilters> effectiveDefaultFiltersProvider =
    Provider<SearchFilters>((Ref ref) {
      final AppSettings settings =
          ref.watch(settingsProvider).value ?? AppSettings.defaults;
      final Entitlements entitlements = ref.watch(currentEntitlementsProvider);
      return SearchFilters.fromSettings(
        settings,
        maxResultsCap: entitlements.maxResultsPerSearch,
      );
    });

/// The effective default sources: the saved setting restricted to the plan.
///
/// A Free user whose saved default includes a social source falls back to the
/// allowed subset, and then to Maps, so the form never starts on a locked source.
final Provider<Set<LeadSource>> effectiveDefaultSourcesProvider =
    Provider<Set<LeadSource>>((Ref ref) {
      final AppSettings settings =
          ref.watch(settingsProvider).value ?? AppSettings.defaults;
      final Entitlements entitlements = ref.watch(currentEntitlementsProvider);
      final Set<LeadSource> allowed = <LeadSource>{
        for (final LeadSource source in settings.defaultSources)
          if (source != LeadSource.web &&
              entitlements.allowedSources.contains(source))
            source,
      };
      return Set<LeadSource>.unmodifiable(
        allowed.isEmpty ? <LeadSource>{LeadSource.maps} : allowed,
      );
    });

/// Live saved-lead count for Settings' storage estimate and clear dialog.
final StreamProvider<int> savedLeadCountProvider = StreamProvider<int>((
  Ref ref,
) {
  return ref
      .watch(leadRepositoryProvider)
      .watchSaved(const SavedQuery())
      .map((SavedSnapshot snapshot) => snapshot.totalSaved);
});

/// Live list count (lists survive clearing saved leads).
final StreamProvider<int> savedListCountProvider = StreamProvider<int>((
  Ref ref,
) {
  return ref
      .watch(leadRepositoryProvider)
      .watchLists()
      .map((List<LeadList> lists) => lists.length);
});

/// Live search-history count.
final StreamProvider<int> searchHistoryCountProvider = StreamProvider<int>((
  Ref ref,
) {
  return ref
      .watch(searchHistoryRepositoryProvider)
      .watchRecent(limit: 1000)
      .map((List<SearchHistoryEntry> entries) => entries.length);
});

/// Reads the app name and version. Fake until prompt D.
final Provider<AppInfoService> appInfoServiceProvider =
    Provider<AppInfoService>((Ref ref) => FakeAppInfoService());

/// Play's rating flow and the advertising-ID settings screen. Recorder until
/// prompt E.
final Provider<StoreActions> storeActionsProvider = Provider<StoreActions>(
  (Ref ref) => FakeStoreActions(),
);

/// The ad SDK's privacy options. Rebuilt when the debug requirement switch
/// changes, so the Settings row appears and disappears live.
final Provider<AdPrivacyService> adPrivacyServiceProvider =
    Provider<AdPrivacyService>((Ref ref) {
      return FakeAdPrivacyService(
        privacyOptionsRequired: ref.watch(fakeAdPrivacyRequiredProvider),
      );
    });

/// Applies the chosen theme to Android's per-app night mode.
final Provider<AppNightMode> appNightModeProvider = Provider<AppNightMode>(
  (Ref ref) => const MethodChannelAppNightMode(),
);

/// Whether the debug-only Developer tools group may render.
///
/// An injectable provider rather than a direct `kDebugMode` read, so a widget
/// test can prove the group is absent in a release configuration.
final Provider<bool> debugToolsEnabledProvider = Provider<bool>(
  (Ref ref) => kDebugMode,
);

/// Days the debug clock is moved forward.
///
/// Debug builds only, and 0 everywhere else: the gallery moves it to exercise
/// the local-midnight quota reset and the 48 hour offline grace window without
/// changing the device clock.
class ClockOffsetController extends Notifier<int> {
  @override
  int build() => 0;

  /// Moves the debug clock [days] forward (0 is the real clock).
  void setDays(int days) => state = days;
}

/// The debug clock offset in days; always 0 in release.
final NotifierProvider<ClockOffsetController, int> clockOffsetDaysProvider =
    NotifierProvider<ClockOffsetController, int>(ClockOffsetController.new);

/// Now, as the quota and the subscription trust rule see it.
///
/// A plain `DateTime.now` unless a debug build moved the clock, so the release
/// behaviour is untouched.
final Provider<DateTime Function()> debugClockProvider =
    Provider<DateTime Function()>((Ref ref) {
      final int days = kDebugMode ? ref.watch(clockOffsetDaysProvider) : 0;
      if (days == 0) {
        return DateTime.now;
      }
      return () => DateTime.now().add(Duration(days: days));
    });

/// Searches left today, streamed. `null` until the first value arrives.
final StreamProvider<int> remainingSearchesProvider = StreamProvider<int>(
  (Ref ref) => ref.watch(quotaRepositoryProvider).watchRemainingToday(),
);

/// The most recent searches, newest first.
///
/// Two rows, matching the mockup's Recent block; the repo supports any limit.
final StreamProvider<List<SearchHistoryEntry>> recentSearchesProvider =
    StreamProvider<List<SearchHistoryEntry>>(
      (Ref ref) =>
          ref.watch(searchHistoryRepositoryProvider).watchRecent(limit: 2),
    );

/// Resolves the current city. Fake by default; prompt E supplies the platform
/// implementation behind the same interface.
final Provider<LocationService> locationServiceProvider =
    Provider<LocationService>((Ref ref) {
      return FakeLocationService(
        outcome: ref.watch(fakeLocationOutcomeProvider),
      );
    });

/// Rewarded and interstitial ads.
///
/// Rebuilt when the debug panel changes the fake outcomes, so the next ad picks
/// them up. The test-ad page is pushed on [rootNavigatorKey].
final Provider<AdService> adServiceProvider = Provider<AdService>((Ref ref) {
  return FakeAdService(
    config: ref.watch(fakeAdConfigProvider),
    navigatorKey: rootNavigatorKey,
  );
});

/// The single interstitial frequency policy for the session.
///
/// A plain provider, so its counters survive tab switches and screen pushes.
final Provider<AdPolicy> adPolicyProvider = Provider<AdPolicy>(
  (Ref ref) => AdPolicy(),
);

/// The only object screens may use to run an ad.
final Provider<AdCoordinator> adCoordinatorProvider = Provider<AdCoordinator>((
  Ref ref,
) {
  final Entitlements entitlements = ref.watch(currentEntitlementsProvider);
  return AdCoordinator(
    adService: ref.watch(adServiceProvider),
    policy: ref.watch(adPolicyProvider),
    entitlements: entitlements,
    isInterstitialForced: () => ref.read(forcedInterstitialProvider),
  );
});
