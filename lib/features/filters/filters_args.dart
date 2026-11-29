import 'package:flutter/foundation.dart';

import '../../domain/models/models.dart';

/// Everything the Filters route needs, carried as one typed `extra`.
///
/// The route takes exactly this: the filters to start from (untouched — the
/// screen's draft is sanitized separately) and the sources being searched, which
/// decide whether the Maps-only quality note applies. Nothing else is passed or
/// returned; Apply resolves the route with a [SearchFilters], closing resolves
/// it with `null`.
@immutable
class FiltersArgs {
  const FiltersArgs({required this.initial, required this.sources});

  /// The caller's current filters; Reset does not use these, it uses the defaults.
  final SearchFilters initial;

  /// Sources the search will use.
  final Set<LeadSource> sources;

  /// True when Maps is the only source, so every quality control applies.
  bool get isMapsOnly =>
      sources.length == 1 && sources.contains(LeadSource.maps);

  /// True when the Maps-only note should show: Maps is absent, or any source
  /// other than Maps is selected.
  bool get showMapsOnlyNote => !isMapsOnly;

  /// A copy with selected fields replaced.
  FiltersArgs copyWith({SearchFilters? initial, Set<LeadSource>? sources}) {
    return FiltersArgs(
      initial: initial ?? this.initial,
      sources: sources ?? this.sources,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FiltersArgs &&
          other.initial == initial &&
          other.sources.length == sources.length &&
          other.sources.containsAll(sources);

  @override
  int get hashCode => Object.hash(initial, Object.hashAllUnordered(sources));

  @override
  String toString() => 'FiltersArgs(${sources.length} sources, $initial)';
}
