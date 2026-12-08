import 'dart:io';
import 'dart:typed_data';

import 'package:clienthunt/data/packs/packs.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

const String _fixtureAsset = 'test/fixtures/packs/pack_fixture_ahmedabad.db.gz';

/// Builds a manifest entry from the fixture's actual bytes, so the test stays
/// valid when the fixture is regenerated.
PackCityEntry _entryFor(
  Uint8List compressed, {
  String? gzHash,
  String? dbHash,
}) {
  final Uint8List unpacked = Uint8List.fromList(gzip.decode(compressed));
  return PackCityEntry(
    cityId: 'ahmedabad',
    cityName: 'Ahmedabad',
    asset: _fixtureAsset,
    sha256Gz: gzHash ?? sha256.convert(compressed).toString(),
    sha256Db: dbHash ?? sha256.convert(unpacked).toString(),
    bytesGz: compressed.length,
    bytesDb: unpacked.length,
    rowCountPlaces: 8,
    nicheIds: const <int>[1, 2, 3, 6, 7],
  );
}

void main() {
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('pack-install-');
  });

  tearDown(() {
    if (temp.existsSync()) {
      temp.deleteSync(recursive: true);
    }
  });

  Future<Uint8List> loadFixture(String _) => File(_fixtureAsset).readAsBytes();

  test('installs the fixture, verifies it and is idempotent', () async {
    final Uint8List compressed = await loadFixture(_fixtureAsset);
    final PackCityEntry entry = _entryFor(compressed);
    final PackPaths paths = PackPaths(temp);
    final PackInstaller installer = PackInstaller(
      paths: paths,
      loadAsset: loadFixture,
    );

    final PackInstallResult first = await installer.install(entry);
    expect(first.wasAlreadyInstalled, isFalse);
    expect(first.bytesWritten, entry.bytesDb);
    expect(paths.database('ahmedabad').lengthSync(), entry.bytesDb);

    final PackInstallResult second = await installer.install(entry);
    expect(second.wasAlreadyInstalled, isTrue);
    expect(paths.staging('ahmedabad').existsSync(), isFalse);
  });

  test(
    'a corrupted database hash is refused and nothing is installed',
    () async {
      final Uint8List compressed = await loadFixture(_fixtureAsset);
      final PackCityEntry entry = _entryFor(compressed, dbHash: 'f' * 64);
      final PackPaths paths = PackPaths(temp);
      final PackInstaller installer = PackInstaller(
        paths: paths,
        loadAsset: loadFixture,
      );

      await expectLater(installer.install(entry), throwsA(isA<PackCorrupt>()));
      expect(paths.database('ahmedabad').existsSync(), isFalse);
      expect(paths.staging('ahmedabad').existsSync(), isFalse);
    },
  );

  test('a corrupted asset hash is refused before unpacking', () async {
    final Uint8List compressed = await loadFixture(_fixtureAsset);
    final PackCityEntry entry = _entryFor(compressed, gzHash: 'e' * 64);
    final PackInstaller installer = PackInstaller(
      paths: PackPaths(temp),
      loadAsset: loadFixture,
    );

    await expectLater(installer.install(entry), throwsA(isA<PackCorrupt>()));
  });

  test('a missing asset is PackMissing', () async {
    final Uint8List compressed = await loadFixture(_fixtureAsset);
    final PackCityEntry entry = _entryFor(compressed);
    final PackInstaller installer = PackInstaller(
      paths: PackPaths(temp),
      loadAsset: (String _) async => throw const FileSystemException('gone'),
    );

    await expectLater(installer.install(entry), throwsA(isA<PackMissing>()));
  });

  test('a truncated gzip is corrupt, not a crash', () async {
    final Uint8List compressed = await loadFixture(_fixtureAsset);
    final Uint8List truncated = compressed.sublist(0, compressed.length ~/ 2);
    final PackCityEntry entry = PackCityEntry(
      cityId: 'ahmedabad',
      cityName: 'Ahmedabad',
      asset: _fixtureAsset,
      // Hash the truncated bytes so the check gets past the asset hash.
      sha256Gz: sha256.convert(truncated).toString(),
      sha256Db: sha256.convert(compressed).toString(),
      bytesGz: truncated.length,
      bytesDb: compressed.length,
      rowCountPlaces: 8,
      nicheIds: const <int>[1],
    );
    final PackInstaller installer = PackInstaller(
      paths: PackPaths(temp),
      loadAsset: (String _) async => truncated,
    );

    await expectLater(installer.install(entry), throwsA(isA<PackCorrupt>()));
  });

  test('uninstall removes both the pack and any staging file', () async {
    final Uint8List compressed = await loadFixture(_fixtureAsset);
    final PackPaths paths = PackPaths(temp);
    final PackInstaller installer = PackInstaller(
      paths: paths,
      loadAsset: loadFixture,
    );
    await installer.install(_entryFor(compressed));

    paths.staging('ahmedabad').writeAsStringSync('partial');
    await installer.uninstall('ahmedabad');

    expect(paths.database('ahmedabad').existsSync(), isFalse);
    expect(paths.staging('ahmedabad').existsSync(), isFalse);
    expect(paths.installedCityIds(), isEmpty);
  });
}
