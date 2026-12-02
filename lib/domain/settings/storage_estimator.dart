import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';

/// A readable storage figure and its exact byte estimate.
@immutable
class StorageEstimate {
  const StorageEstimate({required this.bytes, required this.label});

  /// Estimated bytes on this device.
  final int bytes;

  /// "about 812 KB" / "under 1 KB". Always labeled as an approximation.
  final String label;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StorageEstimate && other.bytes == bytes && other.label == label;

  @override
  int get hashCode => Object.hash(bytes, label);

  @override
  String toString() => 'StorageEstimate($label)';
}

/// Estimates how much of the device's storage ClientHunt's data uses.
///
/// Pure arithmetic over counts — no file system, no database, no platform call.
/// Prompt C's SQLite store can replace the underlying facts; the "about" wording
/// stays honest either way. The per-item constants are deliberately rounded up:
/// the goal is a stable, monotonic figure the Settings screen can show, not an
/// audit.
abstract final class StorageEstimator {
  /// One saved lead with its contact points, CRM fields and list membership.
  static const int bytesPerSavedLead = 640;

  /// One user list: id, name and count.
  static const int bytesPerList = 96;

  /// One recent-search row: query, source set and timestamp.
  static const int bytesPerHistoryEntry = 120;

  /// The settings blob itself (theme, country, defaults, switches).
  static const int bytesForSettings = 256;

  /// Per selected default source inside the settings blob.
  static const int bytesPerDefaultSource = 16;

  /// Database pages, indexes and fixed overhead.
  static const int bytesBase = 4096;

  /// The bytes below this are reported as "under 1 KB".
  static const int bytesPerKilobyte = 1024;

  /// Estimates storage for the current counts.
  ///
  /// Monotonic: adding a saved lead, a list or a history row can only increase
  /// the result. [settings] only contributes its source count, so toggling a
  /// switch does not visibly move the number.
  static StorageEstimate estimate({
    required int savedLeadCount,
    required int listCount,
    required int historyCount,
    AppSettings settings = const AppSettings(),
  }) {
    assert(savedLeadCount >= 0, 'A saved-lead count cannot be negative');
    assert(listCount >= 0, 'A list count cannot be negative');
    assert(historyCount >= 0, 'A history count cannot be negative');
    final int bytes =
        bytesBase +
        savedLeadCount * bytesPerSavedLead +
        listCount * bytesPerList +
        historyCount * bytesPerHistoryEntry +
        bytesForSettings +
        settings.defaultSources.length * bytesPerDefaultSource;
    return StorageEstimate(bytes: bytes, label: formatBytes(bytes));
  }

  /// "under 1 KB" below 1024 bytes, otherwise "about N KB".
  ///
  /// Whole kilobytes, rounded up, so the value never claims to be smaller than
  /// the estimate.
  static String formatBytes(int bytes) {
    if (bytes < bytesPerKilobyte) {
      return 'under 1 KB';
    }
    final int kilobytes = (bytes + bytesPerKilobyte - 1) ~/ bytesPerKilobyte;
    return 'about $kilobytes KB';
  }
}
