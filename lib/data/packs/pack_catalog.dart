import 'package:flutter/foundation.dart';

import 'pack_format.dart';
import 'pack_installer.dart';
import 'pack_manifest.dart';
import 'pack_paths.dart';

/// One installed pack, as the settings screen shows it.
@immutable
class InstalledPack {
  const InstalledPack({required this.entry, required this.bytes});

  /// The manifest entry it was installed from.
  final PackCityEntry entry;

  /// Bytes on disk (the unpacked database).
  final int bytes;

  /// Display size, e.g. `12.4 MB`.
  String get sizeLabel => '${(bytes / 1e6).toStringAsFixed(1)} MB';

  @override
  String toString() => 'InstalledPack(${entry.cityId}, $sizeLabel)';
}

/// Which packs are on the device, and the operations that change that.
///
/// The catalog is the only place that knows the difference between "bundled",
/// "installed" and "missing". Anything that wants to search a city asks here
/// first, so a caller can never open a file that was not installed through the
/// verified path.
class PackCatalog {
  PackCatalog({
    required this.paths,
    required this.manifest,
    required this.installer,
  });

  /// Where packs live.
  final PackPaths paths;

  /// What the build shipped.
  final PackManifest manifest;

  /// How packs get onto the device.
  final PackInstaller installer;

  /// Installed city ids, sorted.
  List<String> get installedCityIds => paths.installedCityIds();

  /// True when [cityId] is installed.
  bool isInstalled(String cityId) => paths.isInstalled(cityId);

  /// Manifest entries not yet installed.
  List<PackCityEntry> get missing => <PackCityEntry>[
    for (final PackCityEntry entry in manifest.cities)
      if (!isInstalled(entry.cityId)) entry,
  ];

  /// Installed packs with their sizes, in manifest order.
  List<InstalledPack> get installed => <InstalledPack>[
    for (final PackCityEntry entry in manifest.cities)
      if (isInstalled(entry.cityId))
        InstalledPack(
          entry: entry,
          bytes: paths.database(entry.cityId).lengthSync(),
        ),
  ];

  /// Total installed bytes.
  int get installedBytes =>
      installed.fold(0, (int sum, InstalledPack pack) => sum + pack.bytes);

  /// Installs [cityId] if it is in the manifest.
  ///
  /// Throws [PackMissing] when the city is not bundled at all, so the caller can
  /// say "this city isn't in this version" rather than failing on a file.
  Future<PackInstallResult> ensureInstalled(String cityId) async {
    final PackCityEntry? entry = manifest.city(cityId);
    if (entry == null) {
      throw PackMissing('city "$cityId" is not in the manifest');
    }
    return installer.install(entry);
  }

  /// Installs everything the manifest lists.
  Future<List<PackInstallResult>> ensureAll() => installer.installAll(missing);

  /// Removes [cityId] from the device. The manifest still lists it, so it can be
  /// reinstalled from the bundled asset.
  Future<void> remove(String cityId) => installer.uninstall(cityId);

  @override
  String toString() =>
      'PackCatalog(${installed.length}/${manifest.cities.length} installed, '
      '${(installedBytes / 1e6).toStringAsFixed(1)} MB)';
}
