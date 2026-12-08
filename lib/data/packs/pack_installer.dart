import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'pack_format.dart';
import 'pack_manifest.dart';
import 'pack_paths.dart';

/// Loads an asset's bytes. Injected so the installer never reads the asset
/// bundle itself and can be tested from a plain file.
typedef PackAssetLoader = Future<Uint8List> Function(String assetPath);

/// What an install did.
@immutable
class PackInstallResult {
  const PackInstallResult({
    required this.cityId,
    required this.bytesWritten,
    required this.wasAlreadyInstalled,
  });

  /// The city installed.
  final String cityId;

  /// Size of the unpacked database now on disk.
  final int bytesWritten;

  /// True when the existing file already matched the manifest, so nothing was
  /// rewritten.
  final bool wasAlreadyInstalled;

  @override
  String toString() =>
      'PackInstallResult($cityId, ${(bytesWritten / 1e6).toStringAsFixed(1)} MB, '
      'existing: $wasAlreadyInstalled)';
}

/// Unpacks a bundled pack onto the device.
///
/// Two properties matter more than speed:
///
/// * **A file is never used unless it matches the manifest.** The gzipped asset
///   is hashed before unpacking and the database is hashed after; a mismatch is
///   [PackCorrupt] and the partial file is deleted.
/// * **A half-written pack is never visible.** The unpack goes to
///   `pack_<city>.db.part` and is renamed into place only after both hashes pass,
///   so a kill mid-install leaves either the old pack or none, never a truncated
///   database.
class PackInstaller {
  PackInstaller({required this.paths, required this.loadAsset});

  /// Where packs live.
  final PackPaths paths;

  /// How an asset is read.
  final PackAssetLoader loadAsset;

  /// Installs [entry], or reports that it was already there.
  Future<PackInstallResult> install(
    PackCityEntry entry, {
    bool force = false,
  }) async {
    final File target = paths.database(entry.cityId);

    if (!force && target.existsSync()) {
      final int size = target.lengthSync();
      if (size == entry.bytesDb) {
        final String existing = await _sha256File(target);
        if (existing == entry.sha256Db) {
          return PackInstallResult(
            cityId: entry.cityId,
            bytesWritten: size,
            wasAlreadyInstalled: true,
          );
        }
      }
      // A size or hash mismatch is a corrupt install, not a reason to give up.
      target.deleteSync();
    }

    final Uint8List compressed;
    try {
      compressed = await loadAsset(entry.asset);
    } on Object catch (error) {
      throw PackMissing('could not read ${entry.asset}: $error');
    }

    final String gzHash = sha256.convert(compressed).toString();
    if (gzHash != entry.sha256Gz) {
      throw PackCorrupt(
        'asset hash mismatch for ${entry.cityId}: manifest ${entry.sha256Gz}, '
        'file $gzHash',
      );
    }

    final Uint8List unpacked;
    try {
      unpacked = Uint8List.fromList(gzip.decode(compressed));
    } on Object catch (error) {
      throw PackCorrupt('could not gunzip ${entry.cityId}: $error');
    }

    if (unpacked.length != entry.bytesDb) {
      throw PackCorrupt(
        'size mismatch for ${entry.cityId}: manifest ${entry.bytesDb}, '
        'file ${unpacked.length}',
      );
    }
    final String dbHash = sha256.convert(unpacked).toString();
    if (dbHash != entry.sha256Db) {
      throw PackCorrupt(
        'database hash mismatch for ${entry.cityId}: manifest '
        '${entry.sha256Db}, file $dbHash',
      );
    }

    final File staging = paths.staging(entry.cityId);
    await staging.writeAsBytes(unpacked, flush: true);
    if (target.existsSync()) {
      target.deleteSync();
    }
    await staging.rename(target.path);

    return PackInstallResult(
      cityId: entry.cityId,
      bytesWritten: unpacked.length,
      wasAlreadyInstalled: false,
    );
  }

  /// Installs every entry the device does not already have, in order.
  ///
  /// Sequential on purpose: unpacking several packs at once spikes memory on the
  /// low-end devices this ships to, and the gain is a second or two.
  Future<List<PackInstallResult>> installAll(
    Iterable<PackCityEntry> entries, {
    void Function(PackInstallResult result)? onInstalled,
  }) async {
    final List<PackInstallResult> results = <PackInstallResult>[];
    for (final PackCityEntry entry in entries) {
      final PackInstallResult result = await install(entry);
      results.add(result);
      onInstalled?.call(result);
    }
    return results;
  }

  /// Removes an installed pack. Idempotent.
  Future<void> uninstall(String cityId) async {
    for (final File file in <File>[
      paths.database(cityId),
      paths.staging(cityId),
    ]) {
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
  }

  /// Installed bytes on disk across [cityIds].
  int installedBytes(Iterable<String> cityIds) {
    int total = 0;
    for (final String cityId in cityIds) {
      final File file = paths.database(cityId);
      if (file.existsSync()) {
        total += file.lengthSync();
      }
    }
    return total;
  }

  static Future<String> _sha256File(File file) async {
    final Digest digest = await sha256.bind(file.openRead()).first;
    return digest.toString();
  }
}
