import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:sqlite3/sqlite3.dart';

import 'pack_format.dart';
import 'pack_manifest.dart';

/// A phone stored in a pack. Always E.164: the builder drops anything that did
/// not parse (PACK_FORMAT.md §2.2).
@immutable
class PackPhone {
  const PackPhone({required this.e164, required this.kind});

  /// `+91…`.
  final String e164;

  /// `mobile`, `landline`, `tollfree` or `other`.
  final String kind;

  @override
  String toString() => 'PackPhone($e164, $kind)';
}

/// An email stored in a pack, with the class the builder assigned.
@immutable
class PackEmail {
  const PackEmail({
    required this.address,
    required this.klass,
    required this.matchesWebsite,
  });

  /// Lowercased address.
  final String address;

  /// `role`, `freemail`, `owndomain` or `other`.
  final String klass;

  /// True when the address's domain equals the place's own-domain website.
  final bool matchesWebsite;

  @override
  String toString() => 'PackEmail($address, $klass)';
}

/// A link stored in a pack.
///
/// Only `klass == 'own'` may be treated as the business's website, and only that
/// class may be crawled later (PACK_FORMAT.md §2.3).
@immutable
class PackLink {
  const PackLink({
    required this.url,
    required this.kind,
    required this.klass,
    required this.domain,
  });

  /// Absolute URL as published.
  final String url;

  /// `website` or `social`.
  final String kind;

  /// `own`, `social`, `directory` or `other`.
  final String klass;

  /// Registrable domain.
  final String domain;

  /// True when this link is the business's own site.
  bool get isOwnWebsite => kind == 'website' && klass == 'own';

  @override
  String toString() => 'PackLink($url, $kind/$klass)';
}

/// One place from a pack.
@immutable
class PackPlace {
  const PackPlace({
    required this.id,
    required this.name,
    required this.category,
    required this.nicheId,
    required this.street,
    required this.locality,
    required this.region,
    required this.lat,
    required this.lon,
    required this.confidence,
    required this.phones,
    required this.emails,
    required this.links,
  });

  /// Row id inside the pack.
  final int id;

  /// Published name.
  final String name;

  /// Overture taxonomy primary, e.g. `dental_clinic`.
  final String category;

  /// The niche this row was selected for.
  final int nicheId;

  /// Street line.
  final String street;

  /// Locality.
  final String locality;

  /// Region.
  final String region;

  /// Latitude.
  final double lat;

  /// Longitude.
  final double lon;

  /// Existence confidence, 0–1, when known.
  final double? confidence;

  /// Every phone the place has.
  final List<PackPhone> phones;

  /// Every email the place has.
  final List<PackEmail> emails;

  /// Every link the place has.
  final List<PackLink> links;

  /// The business's own website, or null.
  ///
  /// This is the "has a website" test the Pro filter uses: a directory listing or
  /// a social page is not a website.
  String? get website {
    for (final PackLink link in links) {
      if (link.isOwnWebsite) {
        return link.url;
      }
    }
    return null;
  }

  @override
  String toString() => 'PackPlace($id, $name, ${phones.length} phones)';
}

/// Reads one installed pack.
///
/// Opened **read-only** and additionally `query_only`, because a pack is frozen
/// data and a write would be a bug rather than a feature (PACK_FORMAT.md §1).
/// Every query is parameterised; nothing is concatenated into SQL.
class PackReader {
  PackReader._(this._db, this.path, this._hasFts);

  final Database _db;

  /// The file this reader owns.
  final File path;

  final bool _hasFts;

  /// Opens [file], validating that it is a pack this build understands.
  static PackReader open(File file) {
    if (!file.existsSync()) {
      throw PackMissing('pack not installed: ${file.path}');
    }

    final Database db;
    try {
      db = sqlite3.open(file.path, mode: OpenMode.readOnly);
    } on Object catch (error) {
      throw PackCorrupt('could not open ${file.path}: $error');
    }

    try {
      final int version =
          db.select('PRAGMA user_version').first.values.first as int;
      if (version != PackManifest.supportedFormatVersion) {
        throw PackUnsupportedVersion(
          'pack declares user_version $version',
          found: version,
        );
      }

      final Map<String, String> meta = <String, String>{};
      for (final Row row in db.select('SELECT key, value FROM meta')) {
        meta['${row['key']}'] = '${row['value']}';
      }
      final int? declared = int.tryParse(meta['pack_format_version'] ?? '');
      if (declared == null) {
        throw const PackCorrupt('pack has no meta.pack_format_version');
      }
      if (declared != PackManifest.supportedFormatVersion) {
        throw PackUnsupportedVersion(
          'pack declares format $declared',
          found: declared,
        );
      }

      for (final String table in <String>[
        'places',
        'contacts',
        'links',
        'niches',
      ]) {
        final bool exists = db.select(
          "SELECT 1 FROM sqlite_master WHERE type='table' AND name=?",
          <Object?>[table],
        ).isNotEmpty;
        if (!exists) {
          throw PackCorrupt('pack is missing the "$table" table');
        }
      }

      db.execute('PRAGMA query_only = 1');

      final bool hasFts = db
          .select(
            "SELECT 1 FROM sqlite_master WHERE type='table' AND name='places_fts'",
          )
          .isNotEmpty;

      return PackReader._(db, file, hasFts);
    } on PackException {
      db.close();
      rethrow;
    } on Object catch (error) {
      db.close();
      throw PackCorrupt('pack is unreadable: $error');
    }
  }

  /// True when this pack has an FTS5 index over names and search text.
  bool get hasFullTextIndex => _hasFts;

  /// Pack metadata (city, release, counts, attribution).
  Map<String, String> meta() {
    final Map<String, String> out = <String, String>{};
    for (final Row row in _db.select('SELECT key, value FROM meta')) {
      out['${row['key']}'] = '${row['value']}';
    }
    return out;
  }

  /// Number of places in the pack.
  int get placeCount =>
      _db.select('SELECT count(*) AS n FROM places').first['n'] as int;

  /// The niches this pack covers, by name.
  List<String> nicheNames() => <String>[
    for (final Row row in _db.select(
      'SELECT name FROM niches ORDER BY niche_id',
    ))
      '${row['name']}',
  ];

  /// Up to [limit] places whose folded name or search text matches [query].
  ///
  /// [query] is expected to be folded already (`SavedQueryEngine.foldText`), so
  /// the caller owns the fold rule and this layer never guesses. With an FTS
  /// index the tokens are AND-ed as quoted phrases, which keeps punctuation from
  /// becoming query syntax.
  List<PackPlace> search(String query, {int limit = 50}) {
    final String folded = query.trim();
    if (folded.isEmpty) {
      return const <PackPlace>[];
    }

    final String expression = _hasFts ? _ftsExpression(folded) : '';
    final List<Map<String, Object?>> rows;
    if (expression.isNotEmpty) {
      rows = _db
          .select(
            'SELECT p.* FROM places_fts JOIN places p '
            'ON p.id = places_fts.rowid '
            'WHERE places_fts MATCH ? ORDER BY rank LIMIT ?',
            <Object?>[expression, limit],
          )
          .map(_rowToMap)
          .toList();
    } else {
      // No FTS index, or nothing alphanumeric to match: fall back to LIKE so a
      // punctuation-only query returns nothing instead of raising an FTS error.
      final String like = '%$folded%';
      rows = _db
          .select(
            'SELECT * FROM places '
            'WHERE name_fold LIKE ? OR search_text LIKE ? '
            'ORDER BY name_fold LIMIT ?',
            <Object?>[like, like, limit],
          )
          .map(_rowToMap)
          .toList();
    }
    return <PackPlace>[
      for (final Map<String, Object?> row in rows) _place(row),
    ];
  }

  /// Places within [radiusMetres] of a point, nearest first.
  ///
  /// Uses a bounding box over `lat`/`lon` and filters by distance in Dart, so it
  /// works identically with an R\*Tree, a plain index or no index at all — the
  /// variant a pack was built with is a size decision, never a correctness one.
  List<PackPlace> nearby(
    double lat,
    double lon, {
    double radiusMetres = 5000,
    int limit = 100,
  }) {
    const double metresPerDegreeLat = 111320.0;
    final double dLat = radiusMetres / metresPerDegreeLat;
    final double cosLat = math.cos(lat * math.pi / 180).abs();
    final double dLon =
        radiusMetres / (metresPerDegreeLat * (cosLat < 1e-6 ? 1e-6 : cosLat));

    final List<Map<String, Object?>> rows = _db
        .select(
          'SELECT * FROM places WHERE lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?',
          <Object?>[lat - dLat, lat + dLat, lon - dLon, lon + dLon],
        )
        .map(_rowToMap)
        .toList();

    final List<({PackPlace place, double distance})> found =
        <({PackPlace place, double distance})>[];
    for (final Map<String, Object?> row in rows) {
      final double distance = _distanceMetres(
        lat,
        lon,
        row['lat'] as double,
        row['lon'] as double,
      );
      if (distance <= radiusMetres) {
        found.add((place: _place(row), distance: distance));
      }
    }
    found.sort((a, b) => a.distance.compareTo(b.distance));
    final List<PackPlace> places = <PackPlace>[
      for (final ({PackPlace place, double distance}) item in found) item.place,
    ];
    return places.length > limit ? places.sublist(0, limit) : places;
  }

  /// One place by id, with contacts and links.
  PackPlace? placeById(int id) {
    final ResultSet result = _db.select(
      'SELECT * FROM places WHERE id = ?',
      <Object?>[id],
    );
    if (result.isEmpty) {
      return null;
    }
    return _place(_rowToMap(result.first));
  }

  /// Releases the database handle. Safe to call twice.
  void close() {
    _db.close();
  }

  // ------------------------------------------------------------------------

  static String _ftsExpression(String folded) {
    final List<String> tokens = folded
        .split(RegExp(r'[^a-z0-9]+'))
        .where((String token) => token.isNotEmpty)
        .toList();
    if (tokens.isEmpty) {
      return '';
    }
    return tokens
        .map((String token) => '"${token.replaceAll('"', '""')}"')
        .join(' AND ');
  }

  static Map<String, Object?> _rowToMap(Row row) => <String, Object?>{
    for (final String column in row.keys) column: row[column],
  };

  PackPlace _place(Map<String, Object?> row) {
    final int id = row['id'] as int;
    return PackPlace(
      id: id,
      name: '${row['name']}',
      category: '${row['taxonomy_primary'] ?? ''}',
      nicheId: row['niche_id'] as int,
      street: '${row['street'] ?? ''}',
      locality: '${row['locality'] ?? ''}',
      region: '${row['region'] ?? ''}',
      lat: (row['lat'] as num).toDouble(),
      lon: (row['lon'] as num).toDouble(),
      confidence: (row['confidence'] as num?)?.toDouble(),
      phones: _phones(id),
      emails: _emails(id),
      links: _links(id),
    );
  }

  List<PackPhone> _phones(int placeId) => <PackPhone>[
    for (final Row row in _db.select(
      'SELECT value, phone_kind FROM contacts '
      'WHERE place_id = ? AND kind = ? ORDER BY position',
      <Object?>[placeId, 'phone'],
    ))
      PackPhone(
        e164: '${row['value']}',
        kind: '${row['phone_kind'] ?? 'other'}',
      ),
  ];

  List<PackEmail> _emails(int placeId) => <PackEmail>[
    for (final Row row in _db.select(
      'SELECT value, email_class, email_domain_matches_site FROM contacts '
      'WHERE place_id = ? AND kind = ? ORDER BY position',
      <Object?>[placeId, 'email'],
    ))
      PackEmail(
        address: '${row['value']}',
        klass: '${row['email_class'] ?? 'other'}',
        matchesWebsite: (row['email_domain_matches_site'] as int? ?? 0) == 1,
      ),
  ];

  List<PackLink> _links(int placeId) => <PackLink>[
    for (final Row row in _db.select(
      'SELECT url, kind, class, registrable_domain FROM links '
      'WHERE place_id = ? ORDER BY position',
      <Object?>[placeId],
    ))
      PackLink(
        url: '${row['url']}',
        kind: '${row['kind']}',
        klass: '${row['class']}',
        domain: '${row['registrable_domain'] ?? ''}',
      ),
  ];

  static double _distanceMetres(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const double metresPerDegreeLat = 111320.0;
    final double meanLat = (lat1 + lat2) / 2 * math.pi / 180;
    final double dx = (lon2 - lon1) * metresPerDegreeLat * math.cos(meanLat);
    final double dy = (lat2 - lat1) * metresPerDegreeLat;
    return math.sqrt(dx * dx + dy * dy);
  }
}
