import 'dart:convert';
import 'dart:io';

import 'package:clienthunt/data/packs/packs.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the committed manifest parses', () {
    final File file = File('assets/packs/manifest.json');
    expect(file.existsSync(), isTrue);

    final PackManifest manifest = PackManifest.parse(file.readAsStringSync());
    expect(manifest.formatVersion, PackManifest.supportedFormatVersion);
    expect(manifest.attributionText, isNotEmpty);
    expect(manifest.licenseNotices['CDLA-Permissive-2.0'], isNotNull);
    // A fresh checkout has no packs yet and a local build has all eleven; both
    // are valid, so assert the shape of whatever is there rather than a count.
    for (final PackCityEntry entry in manifest.cities) {
      expect(entry.cityId, isNotEmpty);
      expect(entry.bytesGz, greaterThan(0));
      expect(entry.bytesDb, greaterThan(entry.bytesGz));
      expect(entry.sha256Gz, hasLength(64));
      expect(entry.sha256Db, hasLength(64));
    }
  });

  test('a newer manifest version is refused, not guessed', () {
    final String source = jsonEncode(<String, Object?>{
      'pack_format_version': 2,
      'cities': <Object?>[],
    });
    expect(
      () => PackManifest.parse(source),
      throwsA(isA<PackUnsupportedVersion>().having((e) => e.found, 'found', 2)),
    );
  });

  test('a manifest without cities is corrupt', () {
    expect(
      () => PackManifest.parse(
        jsonEncode(<String, Object?>{'pack_format_version': 1}),
      ),
      throwsA(isA<PackCorrupt>()),
    );
  });

  test('a city entry missing a field is corrupt', () {
    expect(
      () => PackManifest.parse(
        jsonEncode(<String, Object?>{
          'pack_format_version': 1,
          'cities': <Object?>[
            <String, Object?>{'city_id': 'ahmedabad'},
          ],
        }),
      ),
      throwsA(isA<PackCorrupt>()),
    );
  });

  test('a complete manifest exposes totals and lookup', () {
    final PackManifest manifest = PackManifest.parse(
      jsonEncode(<String, Object?>{
        'pack_format_version': 1,
        'overture_release_id': '2026-11-18.0',
        'build_date': '2026-12-08T00:00:00Z',
        'builder_version': '1.0.0',
        'attribution_text': 'attribution',
        'license_notices': <Object?>[
          <String, Object?>{'license': 'CDLA-Permissive-2.0', 'notice': 'n'},
        ],
        'cities': <Object?>[
          <String, Object?>{
            'city_id': 'chennai',
            'city_name': 'Chennai',
            'asset': 'assets/packs/pack_chennai.db.gz',
            'sha256_gz': 'a' * 64,
            'sha256_db': 'b' * 64,
            'bytes_gz': 1000,
            'bytes_db': 4000,
            'row_count_places': 12345,
            'niche_ids': <int>[1, 2, 3],
          },
          <String, Object?>{
            'city_id': 'ahmedabad',
            'city_name': 'Ahmedabad',
            'asset': 'assets/packs/pack_ahmedabad.db.gz',
            'sha256_gz': 'c' * 64,
            'sha256_db': 'd' * 64,
            'bytes_gz': 500,
            'bytes_db': 2000,
            'row_count_places': 10,
            'niche_ids': <int>[1],
          },
        ],
      }),
    );

    expect(manifest.cities.map((PackCityEntry c) => c.cityId), <String>[
      'ahmedabad',
      'chennai',
    ]);
    expect(manifest.totalBytesGz, 1500);
    expect(manifest.city('chennai')?.rowCountPlaces, 12345);
    expect(manifest.city('kolkata'), isNull);
  });
}
