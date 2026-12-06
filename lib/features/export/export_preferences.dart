import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/models.dart';
import 'export_preferences_codec.dart';

/// What the Export screen remembers for the rest of the session.
///
/// Format, columns and the three cleanup switches survive closing and reopening
/// the screen; the scope follows the new selection and the file name is never
/// remembered — it is suggested again from the query and today's date.
@immutable
class ExportPreferences {
  const ExportPreferences({
    this.format = ExportFormat.csv,
    this.columns = kDefaultExportColumns,
    this.removeDuplicates = true,
    this.skipNoContact = false,
    this.headerRow = true,
  });

  /// Last used format.
  final ExportFormat format;

  /// Last selected columns. May contain Social links; the controller removes it
  /// again on a Free plan.
  final Set<ExportColumn> columns;

  /// Last \"Remove duplicates\" value.
  final bool removeDuplicates;

  /// Last \"Skip leads without contact info\" value.
  final bool skipNoContact;

  /// Last \"Add header row\" value.
  final bool headerRow;

  /// Copy with selected fields replaced.
  ExportPreferences copyWith({
    ExportFormat? format,
    Set<ExportColumn>? columns,
    bool? removeDuplicates,
    bool? skipNoContact,
    bool? headerRow,
  }) {
    return ExportPreferences(
      format: format ?? this.format,
      columns: columns ?? this.columns,
      removeDuplicates: removeDuplicates ?? this.removeDuplicates,
      skipNoContact: skipNoContact ?? this.skipNoContact,
      headerRow: headerRow ?? this.headerRow,
    );
  }

  @override
  String toString() => 'ExportPreferences($format, ${columns.length} columns)';
}

/// Holds the export preferences: loaded from storage, written back on change.
class ExportPreferencesController extends Notifier<ExportPreferences> {
  @override
  ExportPreferences build() =>
      ExportPreferencesCodec.read(ref.watch(preferencesStoreProvider));

  /// Replaces the fields the screen changed and stores them.
  void save({
    ExportFormat? format,
    Set<ExportColumn>? columns,
    bool? removeDuplicates,
    bool? skipNoContact,
    bool? headerRow,
  }) {
    state = state.copyWith(
      format: format,
      columns: columns,
      removeDuplicates: removeDuplicates,
      skipNoContact: skipNoContact,
      headerRow: headerRow,
    );
    // Fire-and-forget: the screen already shows the new choice, and a failed
    // write must never break an export.
    unawaited(
      ExportPreferencesCodec.write(ref.read(preferencesStoreProvider), state),
    );
  }
}

/// Persisted export preferences.
final NotifierProvider<ExportPreferencesController, ExportPreferences>
exportPreferencesProvider =
    NotifierProvider<ExportPreferencesController, ExportPreferences>(
      ExportPreferencesController.new,
    );
