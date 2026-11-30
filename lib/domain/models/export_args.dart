import 'package:flutter/foundation.dart';

import 'export_options.dart';
import 'model_equality.dart';

/// What Results or Saved hands to the Export screen.
///
/// The export screen owns formats, columns and file names, but only the caller
/// knows *which* leads the user could export and which ones they ticked. Passing
/// both lists as the route `extra` keeps the two screens decoupled: no shared
/// mutable selection state and no re-derivation of the result set.
///
/// * [leadIds] is the **pool** — every lead the user could export from the
///   current screen, in display order (the visible, filtered and sorted list).
/// * [selectedIds] is the **subset** the user selected, possibly empty. It is a
///   subset of [leadIds]; ids that are no longer visible are never carried over.
///
/// The screen offers "All leads" for the pool and "Selected only" for the
/// subset, and never needs to know whether the pool came from a search or from
/// the saved store.
@immutable
class ExportArgs {
  const ExportArgs({
    required this.title,
    required this.leadIds,
    this.selectedIds = const <String>[],
    this.resultCount = 0,
    this.withEmail = 0,
    this.withPhone = 0,
  }) : assert(resultCount >= 0, 'A result count cannot be negative'),
       assert(withEmail >= 0, 'An email count cannot be negative'),
       assert(withPhone >= 0, 'A phone count cannot be negative');

  /// The query title ("Dentists in Ahmedabad"), used as a file-name hint.
  final String title;

  /// The pool: every exportable lead id, in display order.
  final List<String> leadIds;

  /// The selected subset of [leadIds], in display order. Empty means nothing is
  /// selected, so "Selected only" is disabled.
  final List<String> selectedIds;

  /// How many leads the search returned before client-side filtering, or the
  /// total saved count. Only used for context copy.
  final int resultCount;

  /// How many leads in the pool have an email.
  final int withEmail;

  /// How many leads in the pool have a phone.
  final int withPhone;

  /// Number of leads in the pool.
  int get poolCount => leadIds.length;

  /// Number of selected leads.
  int get selectionCount => selectedIds.length;

  /// True when the user selected at least one lead.
  bool get hasSelection => selectedIds.isNotEmpty;

  /// The scope the screen opens with: the selection when there is one,
  /// otherwise every lead in the pool.
  ExportScope get defaultScope =>
      hasSelection ? ExportScope.selectedOnly : ExportScope.allLeads;

  /// A slug-friendly hint for the file-name suggestion.
  String get fileNameHint => title;

  /// Copy with selected fields replaced.
  ExportArgs copyWith({
    String? title,
    List<String>? leadIds,
    List<String>? selectedIds,
    int? resultCount,
    int? withEmail,
    int? withPhone,
  }) {
    return ExportArgs(
      title: title ?? this.title,
      leadIds: leadIds ?? this.leadIds,
      selectedIds: selectedIds ?? this.selectedIds,
      resultCount: resultCount ?? this.resultCount,
      withEmail: withEmail ?? this.withEmail,
      withPhone: withPhone ?? this.withPhone,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ExportArgs &&
            other.title == title &&
            listsEqual<String>(other.leadIds, leadIds) &&
            listsEqual<String>(other.selectedIds, selectedIds) &&
            other.resultCount == resultCount &&
            other.withEmail == withEmail &&
            other.withPhone == withPhone;
  }

  @override
  int get hashCode => Object.hash(
    title,
    listsHash<String>(leadIds),
    listsHash<String>(selectedIds),
    resultCount,
    withEmail,
    withPhone,
  );

  @override
  String toString() =>
      'ExportArgs($poolCount leads, $selectionCount selected, $title)';
}
