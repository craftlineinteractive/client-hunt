import '../../data/prefs/key_value_store.dart';
import '../../domain/models/models.dart';
import 'export_preferences.dart';

/// Encodes the Export screen's remembered choices.
///
/// Same rules as [SettingsCodec]: one key per field, and every decode validates.
/// A format or column this build no longer knows is dropped; if no column
/// survives, the default column set is used so the sheet is never empty.
class ExportPreferencesCodec {
  const ExportPreferencesCodec._();

  static const String formatKey = 'export.format';
  static const String columnsKey = 'export.columns';
  static const String removeDuplicatesKey = 'export.removeDuplicates';
  static const String skipNoContactKey = 'export.skipNoContact';
  static const String headerRowKey = 'export.headerRow';

  static const List<String> keys = <String>[
    formatKey,
    columnsKey,
    removeDuplicatesKey,
    skipNoContactKey,
    headerRowKey,
  ];

  /// The defaults the screen uses on a first run.
  static const ExportFormat defaultFormat = ExportFormat.csv;

  /// Reads the stored preferences, field by field.
  static ExportPreferences read(KeyValueStore? store) {
    if (store == null) {
      return const ExportPreferences();
    }
    return ExportPreferences(
      format: _format(store.getString(formatKey)) ?? defaultFormat,
      columns: _columns(store.getString(columnsKey)) ?? kDefaultExportColumns,
      removeDuplicates: store.getBool(removeDuplicatesKey) ?? true,
      skipNoContact: store.getBool(skipNoContactKey) ?? false,
      headerRow: store.getBool(headerRowKey) ?? true,
    );
  }

  /// Writes every field.
  static Future<void> write(
    KeyValueStore? store,
    ExportPreferences preferences,
  ) async {
    if (store == null) {
      return;
    }
    await store.setString(formatKey, preferences.format.name);
    await store.setString(
      columnsKey,
      <String>[
        for (final ExportColumn column in ExportColumn.values)
          if (preferences.columns.contains(column)) column.name,
      ].join(','),
    );
    await store.setBool(removeDuplicatesKey, preferences.removeDuplicates);
    await store.setBool(skipNoContactKey, preferences.skipNoContact);
    await store.setBool(headerRowKey, preferences.headerRow);
  }

  static ExportFormat? _format(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final ExportFormat format in ExportFormat.values) {
      if (format.name == raw) {
        return format;
      }
    }
    return null;
  }

  static Set<ExportColumn>? _columns(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return null;
    }
    final Set<ExportColumn> columns = <ExportColumn>{};
    for (final String part in raw.split(',')) {
      final String name = part.trim();
      for (final ExportColumn column in ExportColumn.values) {
        if (column.name == name) {
          columns.add(column);
        }
      }
    }
    return columns.isEmpty ? null : Set<ExportColumn>.unmodifiable(columns);
  }
}
