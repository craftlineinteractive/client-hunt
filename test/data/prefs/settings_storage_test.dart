import 'dart:async';

import 'package:clienthunt/app/app_startup.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/theme/theme_mode_provider.dart';
import 'package:clienthunt/data/prefs/key_value_store.dart';
import 'package:clienthunt/data/prefs/persistent_settings_repository.dart';
import 'package:clienthunt/data/prefs/settings_codec.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/settings/data_maintenance.dart';
import 'package:clienthunt/features/export/export_preferences.dart';
import 'package:clienthunt/features/export/export_preferences_codec.dart';
import 'package:clienthunt/features/saved/saved_density_controller.dart';
import 'package:clienthunt/features/saved/saved_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The settings surface as one value, so a round trip compares everything.
const AppSettings _custom = AppSettings(
  themeMode: ThemeMode.dark,
  defaultCountry: 'United Arab Emirates',
  defaultSources: <LeadSource>{LeadSource.maps, LeadSource.instagram},
  maxResults: 100,
  dedupe: false,
  skipSaved: false,
  adPersonalization: false,
);

ProviderContainer _container(KeyValueStore store, {AppSettings? startup}) {
  final ProviderContainer container = ProviderContainer(
    overrides: [
      preferencesStoreProvider.overrideWithValue(store),
      startupSettingsProvider.overrideWithValue(
        startup ?? SettingsCodec.decode(store),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('settings', () {
    test('a first run reads the defaults', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();

      expect(SettingsCodec.decode(store), AppSettings.defaults);
      final PersistentSettingsRepository repository =
          PersistentSettingsRepository(store);
      expect(await repository.watch().first, AppSettings.defaults);
    });

    test('every field round trips through the store', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentSettingsRepository repository =
          PersistentSettingsRepository(store);

      await repository.update(_custom);

      expect(SettingsCodec.decode(store), _custom);
      final PersistentSettingsRepository reopened =
          PersistentSettingsRepository(store);
      expect(reopened.current, _custom);
      expect(
        store.keys,
        containsAll(<String>[
          SettingsCodec.themeKey,
          SettingsCodec.countryKey,
          SettingsCodec.sourcesKey,
          SettingsCodec.maxResultsKey,
          SettingsCodec.dedupeKey,
          SettingsCodec.skipSavedKey,
          SettingsCodec.adPersonalizationKey,
        ]),
      );
    });

    test('corrupt or unknown values fall back field by field', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore(<String, Object>{
        SettingsCodec.themeKey: 'sepia', // unknown enum name
        SettingsCodec.countryKey: '   ', // blank
        SettingsCodec.sourcesKey: 'maps,telepathy', // one unknown source
        SettingsCodec.maxResultsKey: -5, // not an offered cap
        SettingsCodec.dedupeKey: 'yes', // wrong type
        SettingsCodec.skipSavedKey: false, // valid, must survive
      });

      final AppSettings settings = SettingsCodec.decode(store);

      expect(settings.themeMode, AppSettings.defaults.themeMode);
      expect(settings.defaultCountry, AppSettings.defaults.defaultCountry);
      expect(settings.defaultSources, <LeadSource>{LeadSource.maps});
      expect(settings.maxResults, AppSettings.defaults.maxResults);
      expect(settings.dedupe, AppSettings.defaults.dedupe);
      expect(settings.skipSaved, isFalse);
      expect(
        settings.adPersonalization,
        AppSettings.defaults.adPersonalization,
      );
    });

    test('an all-empty sources value falls back to Maps, not to nothing', () {
      final MemoryKeyValueStore store = MemoryKeyValueStore(<String, Object>{
        SettingsCodec.sourcesKey: 'nope,also-nope',
      });
      expect(
        SettingsCodec.decode(store).defaultSources,
        AppSettings.defaults.defaultSources,
      );
    });

    test('reset removes the stored keys and persists the defaults', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentSettingsRepository repository =
          PersistentSettingsRepository(store);
      await repository.update(_custom);

      await repository.reset();

      expect(SettingsCodec.decode(store), AppSettings.defaults);
      expect(
        store.keys.where(SettingsCodec.keys.contains),
        isEmpty,
        reason: 'reset must remove the keys, not write defaults over them',
      );
      expect(PersistentSettingsRepository(store).current, AppSettings.defaults);
    });

    test('clearing saved leads or history never touches settings', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final ProviderContainer container = _container(store);
      await container.read(settingsRepositoryProvider).update(_custom);

      await container.read(dataMaintenanceProvider).clearSavedLeads();
      await container.read(dataMaintenanceProvider).clearHistory();

      expect(SettingsCodec.decode(store), _custom);
      expect(container.read(settingsRepositoryProvider), isNotNull);
    });

    test('the settings reset action clears the persisted values', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final ProviderContainer container = _container(store);
      await container.read(settingsRepositoryProvider).update(_custom);

      final result = await container
          .read(dataMaintenanceProvider)
          .resetSettings();

      expect(result.didResetSettings, isTrue);
      expect(SettingsCodec.decode(store), AppSettings.defaults);
    });

    test('a late load corrects the first value once', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore(<String, Object>{
        SettingsCodec.themeKey: ThemeMode.dark.name,
      });
      final Completer<void> ready = Completer<void>();
      final PersistentSettingsRepository repository =
          PersistentSettingsRepository(store, initial: AppSettings.defaults);
      expect(repository.current.themeMode, ThemeMode.system);

      repository.refreshWhenReady(ready.future);
      ready.complete();
      await Future<void>.delayed(Duration.zero);

      expect(repository.current.themeMode, ThemeMode.dark);
    });
  });

  group('startup timing', () {
    test('a slow load is abandoned at the timeout', () async {
      final Completer<void> never = Completer<void>();
      final bool finished = await AppStartup.waitFor(
        never.future,
        const Duration(milliseconds: 20),
      );
      expect(finished, isFalse);
    });

    test('a fast load is waited for', () async {
      final bool finished = await AppStartup.waitFor(
        Future<void>.value(),
        const Duration(seconds: 1),
      );
      expect(finished, isTrue);
    });

    test('a store override is used without any timeout', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore(<String, Object>{
        SettingsCodec.themeKey: ThemeMode.light.name,
      });
      final AppStartup startup = await AppStartup.load(storeOverride: store);
      expect(startup.settings.themeMode, ThemeMode.light);
      expect(startup.store, same(store));
    });
  });

  group('first frame theme', () {
    test('the stored theme is used before the settings stream emits', () {
      final MemoryKeyValueStore store = MemoryKeyValueStore(<String, Object>{
        SettingsCodec.themeKey: ThemeMode.dark.name,
      });
      final ProviderContainer container = _container(
        store,
        startup: SettingsCodec.decode(store),
      );

      expect(container.read(settingsProvider).value, isNull);
      expect(container.read(themeModeProvider), ThemeMode.dark);
    });

    test('an empty store starts on the system theme', () {
      final ProviderContainer container = _container(MemoryKeyValueStore());
      expect(container.read(themeModeProvider), ThemeMode.system);
    });
  });

  group('export preferences', () {
    test('a first run has the defaults', () {
      expect(
        ExportPreferencesCodec.read(MemoryKeyValueStore()).format,
        ExportFormat.csv,
      );
    });

    test('format, columns and switches round trip', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      const ExportPreferences preferences = ExportPreferences(
        format: ExportFormat.xlsx,
        columns: <ExportColumn>{ExportColumn.name, ExportColumn.notes},
        removeDuplicates: false,
        skipNoContact: true,
        headerRow: false,
      );

      await ExportPreferencesCodec.write(store, preferences);
      final ExportPreferences read = ExportPreferencesCodec.read(store);

      expect(read.format, ExportFormat.xlsx);
      expect(read.columns, <ExportColumn>{
        ExportColumn.name,
        ExportColumn.notes,
      });
      expect(read.removeDuplicates, isFalse);
      expect(read.skipNoContact, isTrue);
      expect(read.headerRow, isFalse);
    });

    test('an unknown format and unknown columns fall back', () {
      final MemoryKeyValueStore store = MemoryKeyValueStore(<String, Object>{
        ExportPreferencesCodec.formatKey: 'docx',
        ExportPreferencesCodec.columnsKey: 'faxNumber,telepathy',
        ExportPreferencesCodec.headerRowKey: 'maybe',
      });

      final ExportPreferences read = ExportPreferencesCodec.read(store);

      expect(read.format, ExportFormat.csv);
      expect(read.columns, kDefaultExportColumns);
      expect(read.headerRow, isTrue);
    });

    test('the controller reads and writes the store', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final ProviderContainer container = _container(store);

      container
          .read(exportPreferencesProvider.notifier)
          .save(
            format: ExportFormat.csv,
            columns: <ExportColumn>{ExportColumn.name},
          );
      await Future<void>.delayed(Duration.zero);

      expect(ExportPreferencesCodec.read(store).columns, <ExportColumn>{
        ExportColumn.name,
      });
      final ProviderContainer reopened = _container(store);
      expect(reopened.read(exportPreferencesProvider).columns, <ExportColumn>{
        ExportColumn.name,
      });
    });
  });

  group('saved density', () {
    test('a first run is comfortable', () {
      expect(
        _container(MemoryKeyValueStore()).read(savedDensityProvider),
        SavedDensity.comfortable,
      );
    });

    test('a chosen density is stored and read back', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final ProviderContainer container = _container(store);

      container.read(savedDensityProvider.notifier).set(SavedDensity.compact);
      await Future<void>.delayed(Duration.zero);

      expect(store.getString(SavedDensityController.key), 'compact');
      expect(
        _container(store).read(savedDensityProvider),
        SavedDensity.compact,
      );
    });

    test('an unknown stored density falls back', () {
      final MemoryKeyValueStore store = MemoryKeyValueStore(<String, Object>{
        SavedDensityController.key: 'ultra',
      });
      expect(
        _container(store).read(savedDensityProvider),
        SavedDensity.comfortable,
      );
    });
  });
}
