import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// How the Saved list orders its leads.
///
/// Every sort is total: leads with a missing value for the sort key (no saved
/// date, no follow-up date, no rating) always come last, and ties fall back to
/// the name so the order never flickers between two equal rebuilds.
enum SavedSort {
  /// Most recently saved first. The default.
  recentlySaved,

  /// Alphabetical by business name, case- and diacritic-insensitive.
  nameAZ,

  /// Earliest follow-up date first; leads without one come last.
  followUpSoonest,

  /// New, Contacted, Replied, Closed; newest saved first inside a status.
  status,

  /// Highest rating first; leads without a rating come last.
  ratingHigh,
}

/// Which follow-up dates the Saved list shows.
enum FollowUpFilter {
  /// Any lead, with or without a date.
  any,

  /// Only leads with a follow-up date (past or future).
  hasFollowUp,

  /// Only leads whose follow-up date is before the reference "now".
  overdue,
}

/// Everything that decides which saved leads are visible, in what order, and
/// how the counts read.
///
/// Immutable with value equality: the Saved controller holds one of these and
/// re-subscribes whenever it changes, so two identical queries never cause a
/// second stream.
///
/// One query, one snapshot: the list chips, the status segments and the visible
/// cards are all derived from the same [SavedSnapshot], so a count can never
/// disagree with what is on screen.
@immutable
class SavedQuery {
  const SavedQuery({
    this.listId,
    this.status,
    this.text = '',
    this.tags = const <String>{},
    this.followUp = FollowUpFilter.any,
    this.sort = SavedSort.recentlySaved,
  });

  /// Restrict to one user list; null means every saved lead.
  final String? listId;

  /// Restrict to one CRM stage; null means all four.
  final LeadStatus? status;

  /// Free text; matched case- and diacritic-insensitively against the name,
  /// category, area, city, phone digits, email, website domain, note and tags.
  final String text;

  /// Tag filter: a lead matches when it carries **any** of these tags. Empty
  /// means no tag filter.
  final Set<String> tags;

  /// Follow-up date filter.
  final FollowUpFilter followUp;

  /// Order of the visible leads.
  final SavedSort sort;

  /// The trimmed search text, or empty.
  String get searchText => text.trim();

  /// True when a list, status, text, tag or follow-up filter is active.
  bool get hasFilters =>
      listId != null ||
      status != null ||
      searchText.isNotEmpty ||
      tags.isNotEmpty ||
      followUp != FollowUpFilter.any;

  /// True when anything beyond the selected list is narrowing the list.
  ///
  /// Drives the "Clear filters" menu item and the filter badge.
  bool get hasExtraFilters =>
      status != null ||
      searchText.isNotEmpty ||
      tags.isNotEmpty ||
      followUp != FollowUpFilter.any;

  /// Number of active extra filters, for the toolbar badge.
  int get extraFilterCount =>
      (status != null ? 1 : 0) +
      (searchText.isNotEmpty ? 1 : 0) +
      (tags.isNotEmpty ? 1 : 0) +
      (followUp != FollowUpFilter.any ? 1 : 0);

  /// Copy with selected fields replaced.
  ///
  /// [clearList], [clearStatus] and [clearTags] exist because a null or empty
  /// argument cannot say "remove this filter" — the same trap [Lead] documents.
  SavedQuery copyWith({
    String? listId,
    bool clearList = false,
    LeadStatus? status,
    bool clearStatus = false,
    String? text,
    Set<String>? tags,
    bool clearTags = false,
    FollowUpFilter? followUp,
    SavedSort? sort,
  }) {
    assert(!(clearList && listId != null), 'Set a list or clear it, not both');
    assert(
      !(clearStatus && status != null),
      'Set a status or clear it, not both',
    );
    assert(!(clearTags && tags != null), 'Set tags or clear them, not both');
    return SavedQuery(
      listId: clearList ? null : (listId ?? this.listId),
      status: clearStatus ? null : (status ?? this.status),
      text: text ?? this.text,
      tags: clearTags ? const <String>{} : (tags ?? this.tags),
      followUp: followUp ?? this.followUp,
      sort: sort ?? this.sort,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SavedQuery &&
            other.listId == listId &&
            other.status == status &&
            other.text == text &&
            setEquals(other.tags, tags) &&
            other.followUp == followUp &&
            other.sort == sort;
  }

  @override
  int get hashCode => Object.hash(
    listId,
    status,
    text,
    Object.hashAllUnordered(tags),
    followUp,
    sort,
  );

  @override
  String toString() =>
      'SavedQuery(list: ${listId ?? 'all'}, status: ${status?.name ?? 'all'}, '
      'text: "$text", tags: $tags, followUp: ${followUp.name}, '
      'sort: ${sort.name})';
}

/// One consistent read of the saved store: what is visible and every count the
/// screen shows.
///
/// Produced by `SavedQueryEngine` (the specification for prompt C's database
/// implementation) and by `FakeLeadRepository` today. Because all five fields
/// come from one read, the header count, the list chips, the status segments
/// and the cards always describe the same data.
@immutable
class SavedSnapshot {
  const SavedSnapshot({
    required this.leads,
    required this.totalSaved,
    required this.listCounts,
    required this.statusCounts,
    required this.matchedCount,
  });

  /// Empty snapshot, used before the first emission.
  static const SavedSnapshot empty = SavedSnapshot(
    leads: <Lead>[],
    totalSaved: 0,
    listCounts: <String, int>{},
    statusCounts: <LeadStatus, int>{},
    matchedCount: 0,
  );

  /// The visible leads, filtered and sorted by the query.
  final List<Lead> leads;

  /// Every saved lead, ignoring all filters. Drives the header pill and the
  /// "All" chip.
  final int totalSaved;

  /// Leads per list id, ignoring status, text, tag and follow-up filters.
  final Map<String, int> listCounts;

  /// Leads per status for the current list, text, tag and follow-up filters,
  /// ignoring the status filter itself.
  final Map<LeadStatus, int> statusCounts;

  /// Number of visible leads — what the status filter selects from.
  final int matchedCount;

  /// Count for a list chip; a null id is the "All" chip.
  int countForList(String? listId) =>
      listId == null ? totalSaved : (listCounts[listId] ?? 0);

  /// Count for a status segment; a null status is the "All" segment.
  int countForStatus(LeadStatus? status) =>
      status == null ? allStatusCount : (statusCounts[status] ?? 0);

  /// Sum of the four status counts — the "All" segment.
  int get allStatusCount =>
      statusCounts.values.fold(0, (int a, int b) => a + b);

  /// Value equality, so a stream can drop an emission that changed nothing.
  ///
  /// A write that matches no row still invalidates the query in SQLite; the
  /// database repository compares the new snapshot with the previous one and
  /// stays quiet when they are the same, so listeners never rebuild for a no-op.
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SavedSnapshot &&
          other.totalSaved == totalSaved &&
          other.matchedCount == matchedCount &&
          mapEquals<String, int>(other.listCounts, listCounts) &&
          mapEquals<LeadStatus, int>(other.statusCounts, statusCounts) &&
          listEquals<Lead>(other.leads, leads);

  @override
  int get hashCode => Object.hash(
    totalSaved,
    matchedCount,
    Object.hashAllUnordered(listCounts.entries),
    Object.hashAllUnordered(statusCounts.entries),
    Object.hashAll(leads),
  );

  @override
  String toString() =>
      'SavedSnapshot(${leads.length} visible of $totalSaved, '
      'lists: $listCounts, statuses: $statusCounts)';
}
