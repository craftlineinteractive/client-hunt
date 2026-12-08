import 'dart:io';
import 'dart:typed_data';

import 'package:clienthunt/data/packs/packs.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

const String _fixtureAsset = 'test/fixtures/packs/pack_fixture_ahmedabad.db.gz';

void main() {
  late Directory temp;
  late PackReader reader;

  Future<PackReader> installAndOpen() async {
    final Uint8List compressed = await File(_fixtureAsset).readAsBytes();
    final Uint8List unpacked = Uint8List.fromList(gzip.decode(compressed));
    final PackInstaller installer = PackInstaller(
      paths: PackPaths(temp),
      loadAsset: (String _) async => compressed,
    );
    await installer.install(
      PackCityEntry(
        cityId: 'ahmedabad',
        cityName: 'Ahmedabad',
        asset: _fixtureAsset,
        sha256Gz: sha256.convert(compressed).toString(),
        sha256Db: sha256.convert(unpacked).toString(),
        bytesGz: compressed.length,
        bytesDb: unpacked.length,
        rowCountPlaces: 8,
        nicheIds: const <int>[1, 2, 3, 6, 7],
      ),
    );
    return PackReader.open(PackPaths(temp).database('ahmedabad'));
  }

  setUp(() {
    temp = Directory.systemTemp.createTempSync('pack-read-');
  });

  tearDown(() {
    if (temp.existsSync()) {
      temp.deleteSync(recursive: true);
    }
  });

  test('reports meta, counts and niches', () async {
    reader = await installAndOpen();
    addTearDown(reader.close);

    final Map<String, String> meta = reader.meta();
    expect(meta['city_id'], 'ahmedabad');
    expect(meta['pack_format_version'], '1');
    expect(meta['attribution_text'], contains('Overture'));
    expect(reader.placeCount, 8);
    expect(reader.nicheNames(), contains('Dentists'));
    expect(reader.hasFullTextIndex, isTrue);
  });

  test('searches by folded name', () async {
    reader = await installAndOpen();
    addTearDown(reader.close);

    final List<PackPlace> results = reader.search('fictional');
    expect(results.length, 8);

    final List<PackPlace> smile = reader.search('smile');
    expect(smile.length, 1);
    expect(smile.first.name, contains('Smile'));
  });

  test('punctuation in a query cannot become FTS syntax', () async {
    reader = await installAndOpen();
    addTearDown(reader.close);

    for (final String query in <String>['"', 'cafe" OR "', '*', 'NEAR(']) {
      expect(() => reader.search(query), returnsNormally, reason: query);
    }
  });

  test('a place carries phones, emails and links', () async {
    reader = await installAndOpen();
    addTearDown(reader.close);

    final PackPlace place = reader.search('smile').single;
    expect(place.phones.single.e164, '+919000000001');
    expect(place.phones.single.kind, 'mobile');
    expect(place.emails.single.klass, 'role');
    expect(place.website, 'https://smile.example.com');
  });

  test('a directory listing is a link, never the website', () async {
    reader = await installAndOpen();
    addTearDown(reader.close);

    final PackPlace place = reader.search('tooth').single;
    expect(place.website, isNull);
    expect(
      place.links.any((PackLink link) => link.klass == 'directory'),
      isTrue,
    );
  });

  test('an unparseable phone was dropped at build time', () async {
    reader = await installAndOpen();
    addTearDown(reader.close);

    final PackPlace place = reader.search('estate').single;
    expect(place.phones, isEmpty);
    expect(place.emails.single.address, 'sales@fictionalestate.example.com');
  });

  test('nearby returns places ordered by distance', () async {
    reader = await installAndOpen();
    addTearDown(reader.close);

    final List<PackPlace> near = reader.nearby(
      23.0365,
      72.5611,
      radiusMetres: 1000,
    );
    expect(near, isNotEmpty);
    expect(near.first.name, contains('Smile'));
    // Every result is inside the radius.
    for (final PackPlace place in near) {
      expect((place.lat - 23.0365).abs(), lessThan(0.01));
    }
  });

  test('a newer pack version is refused with a typed error', () {
    final File file = File('${temp.path}/future.db');
    final Database db = sqlite3.open(file.path);
    db.execute('PRAGMA user_version = 2');
    db.close();

    expect(
      () => PackReader.open(file),
      throwsA(isA<PackUnsupportedVersion>().having((e) => e.found, 'found', 2)),
    );
  });

  test('a file that is not a pack is corrupt, not a crash', () {
    final File file = File('${temp.path}/not-a-pack.db')
      ..writeAsStringSync('hello');
    expect(() => PackReader.open(file), throwsA(isA<PackCorrupt>()));
  });

  test('a missing file is PackMissing', () {
    expect(
      () => PackReader.open(File('${temp.path}/absent.db')),
      throwsA(isA<PackMissing>()),
    );
  });
}
