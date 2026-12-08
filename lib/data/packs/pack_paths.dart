import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Where packs live on the device.
///
/// Installed packs go in the **application support** directory, not documents:
/// they are regenerable app data, not user files, so they must not appear in a
/// file manager or a document picker. That also keeps them clear of Android's
/// backup rules, which exclude `clienthunt.sqlite*` in the documents directory —
/// re-downloading a pack is cheaper than restoring one.
class PackPaths {
  const PackPaths(this.directory);

  /// The `packs` directory.
  final Directory directory;

  /// The real pack root, created on first use.
  static Future<PackPaths> resolve() async {
    final Directory support = await getApplicationSupportDirectory();
    final Directory dir = Directory(p.join(support.path, 'packs'));
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    return PackPaths(dir);
  }

  /// The installed database for [cityId].
  File database(String cityId) =>
      File(p.join(directory.path, 'pack_$cityId.db'));

  /// The in-progress file an install writes before it renames into place.
  File staging(String cityId) =>
      File(p.join(directory.path, 'pack_$cityId.db.part'));

  /// True when [cityId] is installed.
  bool isInstalled(String cityId) => database(cityId).existsSync();

  /// Every installed city id, from the files present.
  List<String> installedCityIds() {
    if (!directory.existsSync()) {
      return const <String>[];
    }
    final List<String> ids = <String>[];
    for (final FileSystemEntity entity in directory.listSync()) {
      final String name = p.basename(entity.path);
      if (entity is File && name.startsWith('pack_') && name.endsWith('.db')) {
        ids.add(name.substring('pack_'.length, name.length - '.db'.length));
      }
    }
    ids.sort();
    return ids;
  }

  @override
  String toString() => 'PackPaths(${directory.path})';
}
