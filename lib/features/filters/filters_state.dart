import 'package:flutter/foundation.dart';

import '../../domain/entitlements/feature_gate.dart';
import '../../domain/filters/filter_rules.dart';
import '../../domain/models/models.dart';

/// One control in the Contact card.
enum FiltersContactField {
  hasEmail,
  hasPhone,
  hasWebsite,
  hasWhatsApp,
  hasSocial,
  noWebsite,
}

/// One switch in the Cleanup card.
enum FiltersCleanupField { dedupe, skipSaved, removeInvalidPhones, groupByCity }

/// Everything the Filters screen holds.
///
/// [initial] is exactly what the caller passed (never sanitized), so the change
/// check compares against the real starting point. [draft] is the sanitized,
/// editable copy that Apply returns. [defaults] is the one derived defaults value,
/// so Reset and the "already default" state agree with Home.
@immutable
class FiltersState {
  const FiltersState({
    required this.initial,
    required this.draft,
    required this.defaults,
    required this.sources,
    required this.gate,
    this.includeError,
    this.excludeError,
  });

  /// The filters the route was opened with.
  final SearchFilters initial;

  /// The editable, plan-sanitized copy.
  final SearchFilters draft;

  /// The defaults Reset uses (derived from settings by the controller).
  final SearchFilters defaults;

  /// Sources being searched; decide the Maps-only note.
  final Set<LeadSource> sources;

  /// The live gate; every lock is derived from it.
  final FeatureGate gate;

  /// Error from the last attempt to add a "Must include" keyword.
  final KeywordError? includeError;

  /// Error from the last attempt to add an "Exclude" keyword.
  final KeywordError? excludeError;

  /// True when the draft differs from what the caller passed.
  bool get hasChanges => draft != initial;

  /// True when the draft equals the defaults; Reset is disabled then.
  bool get isDefault => draft == defaults;

  /// The single count shown in the bar caption and on Home: deviations from the
  /// effective defaults, not from a literal.
  int get activeCount => draft.deviationCount(defaults);

  /// True when the Maps-only quality note applies: Maps is absent, or another
  /// source is selected too.
  bool get showMapsOnlyNote =>
      !(sources.length == 1 && sources.contains(LeadSource.maps));

  /// Why Deep is locked, or null when it is available.
  LockReason? get deepLockReason => gate.reasonForDepth(SearchDepth.deep);

  /// Why "No website" is locked, or null.
  LockReason? get noWebsiteLockReason => gate.reasonForNoWebsiteFilter;

  /// The result caps with their live lock state.
  List<MaxResultsOption> get maxResultsOptions => gate.maxResultsOptions;

  /// Why [value] results is locked, or null.
  LockReason? maxResultsLockReason(int value) =>
      gate.reasonForMaxResults(value);

  /// The error for [target], or null.
  KeywordError? keywordError(KeywordTarget target) =>
      target == KeywordTarget.include ? includeError : excludeError;

  /// A copy with selected fields replaced.
  ///
  /// Errors are nullable and need explicit clearing: pass [clearIncludeError] /
  /// [clearExcludeError] rather than null.
  FiltersState copyWith({
    SearchFilters? initial,
    SearchFilters? draft,
    SearchFilters? defaults,
    Set<LeadSource>? sources,
    FeatureGate? gate,
    KeywordError? includeError,
    KeywordError? excludeError,
    bool clearIncludeError = false,
    bool clearExcludeError = false,
  }) {
    return FiltersState(
      initial: initial ?? this.initial,
      draft: draft ?? this.draft,
      defaults: defaults ?? this.defaults,
      sources: sources ?? this.sources,
      gate: gate ?? this.gate,
      includeError: clearIncludeError
          ? null
          : (includeError ?? this.includeError),
      excludeError: clearExcludeError
          ? null
          : (excludeError ?? this.excludeError),
    );
  }

  @override
  String toString() =>
      'FiltersState(${hasChanges ? 'changed' : 'unchanged'}, '
      '$activeCount active)';
}
