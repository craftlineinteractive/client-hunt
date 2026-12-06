import 'package:flutter/material.dart';

import '../../domain/models/models.dart';
import 'key_value_store.dart';

/// Encodes and decodes [AppSettings] key by key.
///
/// Two rules make storage safe to evolve:
///
/// - every field is written under its own key, so a corrupt or missing value
///   falls back for **that field only**, not for the whole object;
/// - every decode validates, so an unknown enum name, a wrong type, a negative
///   cap or an empty source set becomes the default instead of an exception.
class SettingsCodec {
  const SettingsCodec._();

  static const String themeKey = 'settings.themeMode';
  static const String countryKey = 'settings.defaultCountry';
  static const String sourcesKey = 'settings.defaultSources';
  static const String maxResultsKey = 'settings.maxResults';
  static const String dedupeKey = 'settings.dedupe';
  static const String skipSavedKey = 'settings.skipSaved';
  static const String adPersonalizationKey = 'settings.adPersonalization';

  /// Every key this codec owns; `reset` removes exactly these.
  static const List<String> keys = <String>[
    themeKey,
    countryKey,
    sourcesKey,
    maxResultsKey,
    dedupeKey,
    skipSavedKey,
    adPersonalizationKey,
  ];

  /// The caps the product offers; anything else is not a preference.
  static const Set<int> allowedMaxResults = <int>{25, 50, 100, 200};

  /// Reads [store] into an [AppSettings], field by field.
  static AppSettings decode(KeyValueStore store) {
    const AppSettings defaults = AppSettings.defaults;
    return AppSettings(
      themeMode: _theme(store.getString(themeKey)) ?? defaults.themeMode,
      defaultCountry:
          _country(store.getString(countryKey)) ?? defaults.defaultCountry,
      defaultSources:
          _sources(store.getString(sourcesKey)) ?? defaults.defaultSources,
      maxResults:
          _maxResults(store.getInt(maxResultsKey)) ?? defaults.maxResults,
      dedupe: store.getBool(dedupeKey) ?? defaults.dedupe,
      skipSaved: store.getBool(skipSavedKey) ?? defaults.skipSaved,
      adPersonalization:
          store.getBool(adPersonalizationKey) ?? defaults.adPersonalization,
    );
  }

  /// Writes every field of [settings].
  static Future<void> encode(KeyValueStore store, AppSettings settings) async {
    await store.setString(themeKey, settings.themeMode.name);
    await store.setString(countryKey, settings.defaultCountry);
    await store.setString(sourcesKey, _sourcesValue(settings.defaultSources));
    await store.setInt(maxResultsKey, settings.maxResults);
    await store.setBool(dedupeKey, settings.dedupe);
    await store.setBool(skipSavedKey, settings.skipSaved);
    await store.setBool(adPersonalizationKey, settings.adPersonalization);
  }

  /// Removes every settings key, so the next launch starts on defaults.
  static Future<void> clear(KeyValueStore store) =>
      store.removeAll(SettingsCodec.keys);

  static ThemeMode? _theme(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final ThemeMode mode in ThemeMode.values) {
      if (mode.name == raw) {
        return mode;
      }
    }
    return null;
  }

  static String? _country(String? raw) {
    final String value = raw?.trim() ?? '';
    return value.isEmpty ? null : value;
  }

  static Set<LeadSource>? _sources(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final Set<LeadSource> sources = <LeadSource>{};
    for (final String part in raw.split(',')) {
      final String name = part.trim();
      for (final LeadSource source in LeadSource.values) {
        if (source.name == name) {
          sources.add(source);
        }
      }
    }
    return sources.isEmpty ? null : Set<LeadSource>.unmodifiable(sources);
  }

  static int? _maxResults(int? raw) {
    if (raw == null || !allowedMaxResults.contains(raw)) {
      return null;
    }
    return raw;
  }

  static String _sourcesValue(Set<LeadSource> sources) {
    final List<LeadSource> ordered = <LeadSource>[
      for (final LeadSource source in LeadSource.values)
        if (sources.contains(source)) source,
    ];
    return ordered.map((LeadSource source) => source.name).join(',');
  }
}
