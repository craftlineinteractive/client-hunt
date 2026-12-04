import 'package:flutter/foundation.dart';

import '../../domain/entitlements/feature_gate.dart';
import '../../domain/models/models.dart';
import '../../domain/saved/saved.dart';

/// How dense the Saved list is.
///
/// In memory only until prompt C stores preferences: the choice survives tab
/// switches and route pushes inside the session, not an app restart.
enum SavedDensity { comfortable, compact }

/// The phases the screen can be in. Loading shows four skeleton cards; loaded
/// always shows either leads or one of the three empty states; failed shows the
/// "we couldn't open your saved data" state with Try again and Reset.
enum SavedPhase { loading, loaded, failed }

/// Everything the Saved screen renders, in one immutable object.
///
/// One query, one snapshot, one selection: the header count, the list chips, the
/// status segments and the cards all read from [snapshot], so they cannot
/// disagree. Selection is a set of lead ids, pruned to what is visible whenever a
/// filter changes.
@immutable
class SavedState {
  const SavedState({
    this.query = const SavedQuery(),
    this.snapshot = SavedSnapshot.empty,
    this.phase = SavedPhase.loading,
    this.lists = const <LeadList>[],
    this.allTags = const <String>[],
    this.selectedIds = const <String>{},
    this.density = SavedDensity.comfortable,
    this.isSearchMode = false,
    this.limitState = SavedLimitState.ok,
    this.isLimitNoteDismissed = false,
    this.isBulkRunning = false,
  });

  /// The active filters and sort.
  final SavedQuery query;

  /// The latest read of the store for [query].
  final SavedSnapshot snapshot;

  /// Loading until the store has answered once.
  final SavedPhase phase;

  /// Every user list, in creation order, with live counts.
  final List<LeadList> lists;

  /// Every distinct tag across saved leads, for the tag sheet.
  final List<String> allTags;

  /// Selected lead ids. Always a subset of the visible leads after a filter
  /// change; it survives sorting and density changes.
  final Set<String> selectedIds;

  /// Card density.
  final SavedDensity density;

  /// Whether the inline search field replaced the title.
  final bool isSearchMode;

  /// Where this plan sits against its saved-lead cap.
  final SavedLimitState limitState;

  /// Whether the near-limit note (45–49) was dismissed for this session.
  final bool isLimitNoteDismissed;

  /// True while a bulk write is in flight; the bar stays usable but a second tap
  /// is ignored.
  final bool isBulkRunning;

  /// The visible leads, straight from the snapshot.
  List<Lead> get leads => snapshot.leads;

  /// Number of selected leads.
  int get selectedCount => selectedIds.length;

  /// The selected list, or null for "All".
  LeadList? get selectedList {
    final String? id = query.listId;
    if (id == null) {
      return null;
    }
    for (final LeadList list in lists) {
      if (list.id == id) {
        return list;
      }
    }
    return null;
  }

  /// Name of the current list, or the screen title for "All".
  String get scopeName => selectedList?.name ?? 'Saved leads';

  /// True when the list has nothing at all, so the first empty state applies.
  bool get hasNothingSaved =>
      phase == SavedPhase.loaded && snapshot.totalSaved == 0;

  /// True when the store has leads but the current filters hide them.
  bool get hasNoMatches =>
      phase == SavedPhase.loaded && snapshot.totalSaved > 0 && leads.isEmpty;

  /// Copy with selected fields replaced.
  ///
  /// [clearSelection] exists because an empty set cannot say "keep it": the same
  /// trap [Lead] documents for nullable fields.
  SavedState copyWith({
    SavedQuery? query,
    SavedSnapshot? snapshot,
    SavedPhase? phase,
    List<LeadList>? lists,
    List<String>? allTags,
    Set<String>? selectedIds,
    bool clearSelection = false,
    SavedDensity? density,
    bool? isSearchMode,
    SavedLimitState? limitState,
    bool? isLimitNoteDismissed,
    bool? isBulkRunning,
  }) {
    return SavedState(
      query: query ?? this.query,
      snapshot: snapshot ?? this.snapshot,
      phase: phase ?? this.phase,
      lists: lists ?? this.lists,
      allTags: allTags ?? this.allTags,
      selectedIds: clearSelection
          ? const <String>{}
          : (selectedIds ?? this.selectedIds),
      density: density ?? this.density,
      isSearchMode: isSearchMode ?? this.isSearchMode,
      limitState: limitState ?? this.limitState,
      isLimitNoteDismissed: isLimitNoteDismissed ?? this.isLimitNoteDismissed,
      isBulkRunning: isBulkRunning ?? this.isBulkRunning,
    );
  }

  @override
  String toString() =>
      'SavedState(${leads.length} visible of ${snapshot.totalSaved}, '
      '${selectedIds.length} selected, ${query.sort.name})';
}
