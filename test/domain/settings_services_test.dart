import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/contact_launcher.dart';
import 'package:clienthunt/domain/saved/saved_query.dart';
import 'package:clienthunt/domain/settings/app_info.dart';
import 'package:clienthunt/domain/settings/data_maintenance.dart';
import 'package:clienthunt/domain/settings/storage_estimator.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppSettings', () {
    test('defaults is the reset target', () {
      expect(AppSettings.defaults.themeMode, ThemeMode.system);
      expect(AppSettings.defaults.maxResults, 50);
      expect(AppSettings.defaults.defaultSources, <LeadSource>{
        LeadSource.maps,
      });
      expect(AppSettings.defaults.dedupe, isTrue);
      expect(AppSettings.defaults.skipSaved, isTrue);
      expect(AppSettings.defaults.adPersonalization, isTrue);
    });
  });

  group('SettingsRepository.reset', () {
    test('writes the defaults and emits them', () async {
      final FakeSettingsRepository repository = FakeSettingsRepository(
        initial: const AppSettings(
          themeMode: ThemeMode.dark,
          maxResults: 200,
          dedupe: false,
        ),
        latency: Duration.zero,
      );
      expect((await repository.watch().first).themeMode, ThemeMode.dark);

      await repository.reset();

      expect(repository.value, AppSettings.defaults);
      expect(await repository.watch().first, AppSettings.defaults);
    });
  });

  group('LeadRepository.deleteAllSaved', () {
    test('deletes every lead, keeps lists and empties their counts', () async {
      final FakeLeadRepository repository = FakeLeadRepository(
        latency: Duration.zero,
      );
      final SavedSnapshot before = await repository
          .watchSaved(const SavedQuery())
          .first;
      final List<LeadList> listsBefore = await repository.watchLists().first;
      expect(before.totalSaved, greaterThan(0));
      expect(listsBefore, isNotEmpty);

      final int deleted = await repository.deleteAllSaved();

      expect(deleted, before.totalSaved);
      final SavedSnapshot after = await repository
          .watchSaved(const SavedQuery())
          .first;
      expect(after.totalSaved, 0);
      final List<LeadList> listsAfter = await repository.watchLists().first;
      expect(listsAfter.length, listsBefore.length);
      expect(listsAfter.every((LeadList list) => list.count == 0), isTrue);
    });
  });

  group('DataMaintenance', () {
    test('clearHistory removes only history', () async {
      final FakeLeadRepository leads = FakeLeadRepository(
        latency: Duration.zero,
      );
      final FakeSearchHistoryRepository history = FakeSearchHistoryRepository(
        latency: Duration.zero,
      );
      final FakeSettingsRepository settings = FakeSettingsRepository(
        initial: const AppSettings(themeMode: ThemeMode.dark),
        latency: Duration.zero,
      );
      final DataMaintenance maintenance = DataMaintenance(
        leads: leads,
        history: history,
        settings: settings,
      );
      final int savedBefore = await leads.savedCount();

      final DataMaintenanceResult result = await maintenance.clearHistory();

      expect(result.clearedHistory, isTrue);
      expect(await history.watchRecent().first, isEmpty);
      expect(await leads.savedCount(), savedBefore);
      expect(settings.value.themeMode, ThemeMode.dark);
    });

    test(
      'clearSavedLeads reports the count and keeps history and settings',
      () async {
        final FakeLeadRepository leads = FakeLeadRepository(
          latency: Duration.zero,
        );
        final FakeSearchHistoryRepository history = FakeSearchHistoryRepository(
          latency: Duration.zero,
        );
        final FakeSettingsRepository settings = FakeSettingsRepository(
          initial: const AppSettings(themeMode: ThemeMode.dark),
          latency: Duration.zero,
        );
        final DataMaintenance maintenance = DataMaintenance(
          leads: leads,
          history: history,
          settings: settings,
        );
        final int historyBefore =
            (await history.watchRecent(limit: 1000).first).length;

        final DataMaintenanceResult result = await maintenance
            .clearSavedLeads();

        expect(result.deletedSavedLeads, 128);
        expect(await leads.savedCount(), 0);
        expect(
          (await history.watchRecent(limit: 1000).first).length,
          historyBefore,
        );
        expect(settings.value.themeMode, ThemeMode.dark);
      },
    );

    test('resetSettings changes only AppSettings', () async {
      final FakeLeadRepository leads = FakeLeadRepository(
        latency: Duration.zero,
      );
      final FakeSearchHistoryRepository history = FakeSearchHistoryRepository(
        latency: Duration.zero,
      );
      final FakeSettingsRepository settings = FakeSettingsRepository(
        initial: const AppSettings(themeMode: ThemeMode.dark, maxResults: 200),
        latency: Duration.zero,
      );
      final DataMaintenance maintenance = DataMaintenance(
        leads: leads,
        history: history,
        settings: settings,
      );
      final int savedBefore = await leads.savedCount();
      final int historyBefore =
          (await history.watchRecent(limit: 1000).first).length;

      final DataMaintenanceResult result = await maintenance.resetSettings();

      expect(result.didResetSettings, isTrue);
      expect(settings.value, AppSettings.defaults);
      expect(await leads.savedCount(), savedBefore);
      expect(
        (await history.watchRecent(limit: 1000).first).length,
        historyBefore,
      );
    });

    test('never changes subscription or quota', () async {
      final FakeLeadRepository leads = FakeLeadRepository(
        latency: Duration.zero,
      );
      final FakeSearchHistoryRepository history = FakeSearchHistoryRepository(
        latency: Duration.zero,
      );
      final FakeSettingsRepository settings = FakeSettingsRepository(
        latency: Duration.zero,
      );
      final FakeSubscriptionRepository subscription =
          FakeSubscriptionRepository(
            latency: Duration.zero,
            initialStatus: const SubscriptionStatus.pro(plan: ProPlan.yearly),
          );
      final FakeQuotaRepository quota = FakeQuotaRepository(
        latency: Duration.zero,
      );
      final SubscriptionStatus statusBefore = subscription.status;
      final int remainingBefore = await quota.watchRemainingToday().first;

      final DataMaintenance maintenance = DataMaintenance(
        leads: leads,
        history: history,
        settings: settings,
      );
      await maintenance.clearHistory();
      await maintenance.clearSavedLeads();
      await maintenance.resetSettings();

      expect(subscription.status, statusBefore);
      expect(await quota.watchRemainingToday().first, remainingBefore);
    });
  });

  group('StorageEstimator', () {
    test('formats small values as under 1 KB', () {
      expect(StorageEstimator.formatBytes(0), 'under 1 KB');
      expect(StorageEstimator.formatBytes(1023), 'under 1 KB');
    });

    test('formats kilobytes honestly, rounding up', () {
      expect(StorageEstimator.formatBytes(1024), 'about 1 KB');
      expect(StorageEstimator.formatBytes(1536), 'about 2 KB');
      expect(StorageEstimator.formatBytes(8300), 'about 9 KB');
    });

    test('growth is monotonic in every count', () {
      final StorageEstimate base = StorageEstimator.estimate(
        savedLeadCount: 0,
        listCount: 0,
        historyCount: 0,
      );
      final StorageEstimate moreLeads = StorageEstimator.estimate(
        savedLeadCount: 1,
        listCount: 0,
        historyCount: 0,
      );
      final StorageEstimate moreLists = StorageEstimator.estimate(
        savedLeadCount: 1,
        listCount: 1,
        historyCount: 0,
      );
      final StorageEstimate moreHistory = StorageEstimator.estimate(
        savedLeadCount: 1,
        listCount: 1,
        historyCount: 1,
      );
      expect(moreLeads.bytes, greaterThan(base.bytes));
      expect(moreLists.bytes, greaterThan(moreLeads.bytes));
      expect(moreHistory.bytes, greaterThan(moreLists.bytes));
    });

    test('a bigger settings source set adds its per-source bytes', () {
      final StorageEstimate one = StorageEstimator.estimate(
        savedLeadCount: 0,
        listCount: 0,
        historyCount: 0,
      );
      final StorageEstimate three = StorageEstimator.estimate(
        savedLeadCount: 0,
        listCount: 0,
        historyCount: 0,
        settings: const AppSettings(
          defaultSources: <LeadSource>{
            LeadSource.maps,
            LeadSource.instagram,
            LeadSource.linkedin,
          },
        ),
      );
      expect(
        three.bytes - one.bytes,
        StorageEstimator.bytesPerDefaultSource * 2,
      );
    });
  });

  group('AppInfoService, StoreActions and AdPrivacyService fakes', () {
    test('app info returns the pubspec identity', () async {
      final AppInfo info = await FakeAppInfoService().load();
      expect(info.name, 'ClientHunt');
      expect(info.versionName, '1.0.0');
      expect(info.buildNumber, '1');
      expect(info.displayVersion, '1.0.0 (1)');
    });

    test(
      'store actions record each call and return the configured result',
      () async {
        final FakeStoreActions actions = FakeStoreActions(
          result: ContactLaunchResult.failed,
        );
        expect(await actions.rateApp(), ContactLaunchResult.failed);
        expect(
          await actions.openAdvertisingSettings(),
          ContactLaunchResult.failed,
        );
        expect(actions.rateCalls, 1);
        expect(actions.adSettingsCalls, 1);
      },
    );

    test(
      'ad privacy follows its requirement flag and records the form',
      () async {
        final FakeAdPrivacyService required = FakeAdPrivacyService(
          privacyOptionsRequired: true,
        );
        expect(required.privacyOptionsRequired, isTrue);
        expect(
          await required.showPrivacyOptions(),
          ContactLaunchResult.launched,
        );
        expect(required.showCalls, 1);
        expect(FakeAdPrivacyService().privacyOptionsRequired, isFalse);
      },
    );
  });
}
