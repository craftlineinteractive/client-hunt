import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'pack_format.dart';

/// One city's entry in the bundled manifest.
@immutable
class PackCityEntry {
  const PackCityEntry({
    required this.cityId,
    required this.cityName,
    required this.asset,
    required this.sha256Gz,
    required this.sha256Db,
    required this.bytesGz,
    required this.bytesDb,
    required this.rowCountPlaces,
    required this.nicheIds,
  });

  /// Slug used in filenames and by the reader (`ahmedabad`).
  final String cityId;

  /// Display name (`Ahmedabad`).
  final String cityName;

  /// Asset path, e.g. `assets/packs/pack_ahmedabad.db.gz`.
  final String asset;

  /// SHA-256 of the gzipped file as shipped.
  final String sha256Gz;

  /// SHA-256 of the unpacked database.
  final String sha256Db;

  /// Size of the shipped asset.
  final int bytesGz;

  /// Size of the unpacked database.
  final int bytesDb;

  /// Places in the pack, for the "what's in this city" line.
  final int rowCountPlaces;

  /// Which niches the pack covers.
  final List<int> nicheIds;

  /// Parses one entry, rejecting anything incomplete.
  static PackCityEntry parse(Map<String, dynamic> json) {
    String text(String key) {
      final Object? value = json[key];
      if (value is! String || value.isEmpty) {
        throw PackCorrupt('manifest city entry is missing "$key"');
      }
      return value;
    }

    int number(String key) {
      final Object? value = json[key];
      if (value is! int) {
        throw PackCorrupt('manifest city entry has a non-integer "$key"');
      }
      return value;
    }

    final Object? niches = json['niche_ids'];
    if (niches is! List) {
      throw const PackCorrupt('manifest city entry is missing "niche_ids"');
    }

    return PackCityEntry(
      cityId: text('city_id'),
      cityName: text('city_name'),
      asset: text('asset'),
      sha256Gz: text('sha256_gz'),
      sha256Db: text('sha256_db'),
      bytesGz: number('bytes_gz'),
      bytesDb: number('bytes_db'),
      rowCountPlaces: number('row_count_places'),
      nicheIds: <int>[for (final Object? id in niches) (id as num).toInt()],
    );
  }

  @override
  String toString() =>
      'PackCityEntry($cityId, ${(bytesGz / 1e6).toStringAsFixed(1)} MB)';
}

/// The bundled manifest: what exists on the device, and the facts needed to
/// verify it.
///
/// It is parsed once at startup and never written by the app. The file itself is
/// committed; the packs it describes are built locally and gitignored
/// (PACK_FORMAT.md §1).
@immutable
class PackManifest {
  const PackManifest({
    required this.formatVersion,
    required this.overtureReleaseId,
    required this.buildDate,
    required this.builderVersion,
    required this.attributionText,
    required this.licenseNotices,
    required this.cities,
  });

  /// The manifest's format, which must equal [supportedFormatVersion].
  final int formatVersion;

  /// Pinned Overture release, for the About screen.
  final String overtureReleaseId;

  /// When the packs were built.
  final String buildDate;

  /// Which builder wrote them.
  final String builderVersion;

  /// The single attribution line the app must show.
  final String attributionText;

  /// Per-licence notice text, by licence id.
  final Map<String, String> licenseNotices;

  /// Every city, sorted by id.
  final List<PackCityEntry> cities;

  /// The format version this build understands.
  static const int supportedFormatVersion = 1;

  /// True when there is nothing to install yet, which is the state of a fresh
  /// checkout before `build.py --all` has run.
  bool get isEmpty => cities.isEmpty;

  /// Total shipped size, for the storage line in settings.
  int get totalBytesGz =>
      cities.fold(0, (int sum, PackCityEntry city) => sum + city.bytesGz);

  /// The entry for [cityId], or null.
  PackCityEntry? city(String cityId) {
    for (final PackCityEntry entry in cities) {
      if (entry.cityId == cityId) {
        return entry;
      }
    }
    return null;
  }

  /// Parses [source], validating the version before anything else.
  static PackManifest parse(String source) {
    final Object? decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic>) {
      throw const PackCorrupt('manifest is not a JSON object');
    }

    final Object? version = decoded['pack_format_version'];
    if (version is! int) {
      throw const PackCorrupt('manifest has no integer pack_format_version');
    }
    if (version != supportedFormatVersion) {
      throw PackUnsupportedVersion(
        'manifest format $version is not supported',
        found: version,
      );
    }

    final Object? rawCities = decoded['cities'];
    if (rawCities is! List) {
      throw const PackCorrupt('manifest has no "cities" list');
    }

    final List<PackCityEntry> cities = <PackCityEntry>[];
    for (final Object? raw in rawCities) {
      if (raw is! Map<String, dynamic>) {
        throw const PackCorrupt('manifest city entry is not an object');
      }
      cities.add(PackCityEntry.parse(raw));
    }
    cities.sort(
      (PackCityEntry a, PackCityEntry b) => a.cityId.compareTo(b.cityId),
    );

    final List<Map<String, dynamic>> notices = <Map<String, dynamic>>[
      for (final Object? raw
          in (decoded['license_notices'] as List? ?? const <Object?>[]))
        if (raw is Map<String, dynamic>) raw,
    ];

    return PackManifest(
      formatVersion: version,
      overtureReleaseId: decoded['overture_release_id'] as String? ?? '',
      buildDate: decoded['build_date'] as String? ?? '',
      builderVersion: decoded['builder_version'] as String? ?? '',
      attributionText: decoded['attribution_text'] as String? ?? '',
      licenseNotices: <String, String>{
        for (final Map<String, dynamic> notice in notices)
          if (notice['license'] is String)
            notice['license'] as String: notice['notice'] as String? ?? '',
      },
      cities: cities,
    );
  }

  @override
  String toString() =>
      'PackManifest(v$formatVersion, ${cities.length} cities, '
      '${(totalBytesGz / 1e6).toStringAsFixed(1)} MB)';
}
