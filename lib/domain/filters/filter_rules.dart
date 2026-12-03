import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import '../entitlements/feature_gate.dart';
import '../models/models.dart';

/// Which keyword list an edit targets.
enum KeywordTarget {
  /// A lead must contain the keyword.
  include,

  /// A lead containing the keyword is dropped.
  exclude,
}

/// Why a keyword cannot be added, or `null` when it can. The screen maps each
/// value to copy; the state layer never owns text.
enum KeywordError {
  /// Nothing but whitespace.
  empty,

  /// Fewer than two characters after normalization.
  tooShort,

  /// More than thirty characters after normalization.
  tooLong,

  /// A character outside letters, numbers, spaces, `-`, `&`, `'` and `.`.
  invalidCharacters,

  /// The list already holds ten keywords.
  tooMany,

  /// The same keyword (case-insensitively) is already in this list.
  duplicate,

  /// The same keyword is in the other list.
  inOtherList,
}

/// One filter field, used by [FiltersChange] to say where a change landed.
enum FilterField {
  hasEmail,
  hasPhone,
  hasWebsite,
  hasWhatsApp,
  hasSocial,
  noWebsite,
  minRating,
  minReviews,
  openStatus,
  mustInclude,
  exclude,
  depth,
  maxResults,
  sortBy,
  dedupe,
  skipSaved,
  removeInvalidPhones,
  groupByCity,
  radiusKm,
  country,
}

/// The split of a Filters change into what Results can do locally and what the
/// engine must run again for.
@immutable
class FiltersChange {
  const FiltersChange({
    required this.appliedLocally,
    required this.pendingSearch,
  });

  /// Fields already reflected in the leads on screen.
  final Set<FilterField> appliedLocally;

  /// Fields that need a new search before they take effect.
  final Set<FilterField> pendingSearch;

  /// True when at least one change needs the engine.
  bool get needsSearch => pendingSearch.isNotEmpty;

  /// True when nothing changed at all.
  bool get isEmpty => appliedLocally.isEmpty && pendingSearch.isEmpty;

  /// True when any change can be honoured without a new search.
  bool get hasLocalChanges => appliedLocally.isNotEmpty;

  @override
  String toString() =>
      'FiltersChange(local: $appliedLocally, search: $pendingSearch)';
}

/// Pure filter rules shared by the Filters screen, Results and the tests.
///
/// Nothing here touches Flutter or a repository: keyword validation,
/// sanitizing a draft for the current plan, the local-versus-new-search split and
/// the short summary labels are all functions of their arguments.
abstract final class FilterRules {
  const FilterRules._();

  /// At most this many keywords per list.
  static const int maxKeywords = 10;

  /// Shortest allowed keyword, after normalization.
  static const int minKeywordLength = 2;

  /// Longest allowed keyword, after normalization.
  static const int maxKeywordLength = 30;

  static final RegExp _allowed = RegExp(r"^[A-Za-z0-9 &'.\-]+$");

  /// Trims and collapses inner whitespace, so "  dental   clinic " becomes
  /// "dental clinic". Case is preserved for display; comparisons are
  /// case-insensitive.
  static String normalizeKeyword(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// Validates [raw] against the list it would be added to and the other list.
  ///
  /// Order matters for the copy the user sees: emptiness first, then length,
  /// then characters, then the ten-keyword cap, then duplicates. A keyword that
  /// already exists in the *other* list is [KeywordError.inOtherList], so the
  /// message can name that list.
  static KeywordError? validateKeyword(
    String raw, {
    required List<String> existingInclude,
    required List<String> existingExclude,
    required KeywordTarget target,
  }) {
    final String value = normalizeKeyword(raw);
    if (value.isEmpty) {
      return KeywordError.empty;
    }
    if (value.length < minKeywordLength) {
      return KeywordError.tooShort;
    }
    if (value.length > maxKeywordLength) {
      return KeywordError.tooLong;
    }
    if (!_allowed.hasMatch(value)) {
      return KeywordError.invalidCharacters;
    }
    final List<String> same = target == KeywordTarget.include
        ? existingInclude
        : existingExclude;
    final List<String> other = target == KeywordTarget.include
        ? existingExclude
        : existingInclude;
    if (same.length >= maxKeywords) {
      return KeywordError.tooMany;
    }
    final String folded = value.toLowerCase();
    if (same.any((String keyword) => keyword.toLowerCase() == folded)) {
      return KeywordError.duplicate;
    }
    if (other.any((String keyword) => keyword.toLowerCase() == folded)) {
      return KeywordError.inOtherList;
    }
    return null;
  }

  /// The draft the current plan may actually run.
  ///
  /// Only the draft is sanitized; the caller keeps the original initial for the
  /// change check. Rules:
  /// * a locked `maxResults` becomes the highest unlocked option at or below it,
  ///   or the lowest unlocked option when none is below (200 on Free → 50);
  /// * a locked Deep depth becomes Fast;
  /// * a locked "No website" becomes off.
  static SearchFilters sanitizeForPlan(
    SearchFilters filters,
    FeatureGate gate,
  ) {
    SearchFilters result = filters;
    if (!gate.isMaxResultsAllowed(result.maxResults)) {
      final List<int> allowed = <int>[
        for (final int value in FeatureGate.maxResultsValues)
          if (gate.isMaxResultsAllowed(value)) value,
      ];
      final List<int> atOrBelow = <int>[
        for (final int value in allowed)
          if (value <= result.maxResults) value,
      ];
      final int replacement = atOrBelow.isNotEmpty
          ? atOrBelow.reduce((int a, int b) => a > b ? a : b)
          : allowed.first;
      result = result.copyWith(maxResults: replacement);
    }
    if (result.depth.isPro && !gate.canUseDeepSearch) {
      result = result.copyWith(depth: SearchDepth.fast);
    }
    if (result.noWebsite && !gate.canUseNoWebsiteFilter) {
      result = result.copyWith(noWebsite: false);
    }
    return result;
  }

  /// Applies a new defaults value to a screen's current filters.
  ///
  /// The one rule Home and Results share when settings or the plan moves the
  /// effective defaults: a form that still equals its previous defaults adopts
  /// the new ones exactly (so nothing starts counting as an active filter); a
  /// customized form keeps the user's values and is only re-sanitized for the
  /// plan. `defaults` must be the value the screen last applied.
  static SearchFilters followDefaults({
    required SearchFilters current,
    required SearchFilters defaults,
    required SearchFilters nextDefaults,
    required FeatureGate gate,
  }) => current == defaults
      ? nextDefaults
      : sanitizeForPlan(current, gate);

  /// Which parts of a Filters change Results can apply without searching again.
  ///
  /// `sortBy` is local because Results already re-sorts the leads it has;
  /// `hasEmail`/`hasPhone` are search fields because B2's local matcher never
  /// re-checked them.
  static FiltersChange requiresNewSearch(
    SearchFilters current,
    SearchFilters next,
  ) {
    final Set<FilterField> local = <FilterField>{};
    final Set<FilterField> search = <FilterField>{};

    void compare<T>(FilterField field, T a, T b, {required bool isLocal}) {
      if (a != b) {
        (isLocal ? local : search).add(field);
      }
    }

    compare(
      FilterField.hasEmail,
      current.hasEmail,
      next.hasEmail,
      isLocal: false,
    );
    compare(
      FilterField.hasPhone,
      current.hasPhone,
      next.hasPhone,
      isLocal: false,
    );
    compare(
      FilterField.hasWebsite,
      current.hasWebsite,
      next.hasWebsite,
      isLocal: true,
    );
    compare(
      FilterField.hasWhatsApp,
      current.hasWhatsApp,
      next.hasWhatsApp,
      isLocal: true,
    );
    compare(
      FilterField.hasSocial,
      current.hasSocial,
      next.hasSocial,
      isLocal: true,
    );
    compare(
      FilterField.noWebsite,
      current.noWebsite,
      next.noWebsite,
      isLocal: false,
    );
    compare(
      FilterField.minRating,
      current.minRating,
      next.minRating,
      isLocal: true,
    );
    compare(
      FilterField.minReviews,
      current.minReviews,
      next.minReviews,
      isLocal: true,
    );
    compare(
      FilterField.openStatus,
      current.openStatus,
      next.openStatus,
      isLocal: false,
    );
    compare(
      FilterField.mustInclude,
      current.mustInclude.join('\u0000').toLowerCase(),
      next.mustInclude.join('\u0000').toLowerCase(),
      isLocal: true,
    );
    compare(
      FilterField.exclude,
      current.exclude.join('\u0000').toLowerCase(),
      next.exclude.join('\u0000').toLowerCase(),
      isLocal: true,
    );
    compare(FilterField.depth, current.depth, next.depth, isLocal: false);
    compare(
      FilterField.maxResults,
      current.maxResults,
      next.maxResults,
      isLocal: false,
    );
    compare(FilterField.sortBy, current.sortBy, next.sortBy, isLocal: true);
    compare(FilterField.dedupe, current.dedupe, next.dedupe, isLocal: false);
    compare(
      FilterField.skipSaved,
      current.skipSaved,
      next.skipSaved,
      isLocal: false,
    );
    compare(
      FilterField.removeInvalidPhones,
      current.removeInvalidPhones,
      next.removeInvalidPhones,
      isLocal: false,
    );
    compare(
      FilterField.groupByCity,
      current.groupByCity,
      next.groupByCity,
      isLocal: false,
    );
    compare(
      FilterField.radiusKm,
      current.radiusKm,
      next.radiusKm,
      isLocal: false,
    );
    compare(FilterField.country, current.country, next.country, isLocal: false);

    return FiltersChange(
      appliedLocally: Set<FilterField>.unmodifiable(local),
      pendingSearch: Set<FilterField>.unmodifiable(search),
    );
  }

  /// True when the two values differ in a way that needs a new search.
  static bool needsNewSearch(SearchFilters current, SearchFilters next) =>
      requiresNewSearch(current, next).needsSearch;

  /// Short labels for every active filter, in screen order.
  ///
  /// Used by tests today and by Results later to explain what is in force. The
  /// wording is a request to the engine, never a claim about the data.
  static List<String> filterSummaryLabels(
    SearchFilters filters, {
    SearchFilters defaults = SearchFilters.defaults,
  }) {
    final List<String> labels = <String>[];
    if (!filters.hasEmail) {
      labels.add(FiltersStrings.noEmailLabel);
    }
    if (!filters.hasPhone) {
      labels.add(FiltersStrings.noPhoneLabel);
    }
    if (filters.hasWebsite) {
      labels.add(FiltersStrings.hasWebsite);
    }
    if (filters.hasWhatsApp) {
      labels.add(FiltersStrings.hasWhatsApp);
    }
    if (filters.hasSocial) {
      labels.add(FiltersStrings.hasSocial);
    }
    if (filters.noWebsite) {
      labels.add(FiltersStrings.noWebsite);
    }
    if (filters.minRating != null) {
      labels.add(FiltersStrings.ratingLabel(filters.minRating!));
    }
    if (filters.minReviews != null) {
      labels.add(FiltersStrings.reviewsLabel(filters.minReviews!));
    }
    if (filters.openStatus == OpenStatus.openNow) {
      labels.add(FiltersStrings.openNow);
    }
    for (final String keyword in filters.mustInclude) {
      labels.add(FiltersStrings.includeLabel(keyword));
    }
    for (final String keyword in filters.exclude) {
      labels.add(FiltersStrings.excludeLabel(keyword));
    }
    if (filters.depth == SearchDepth.deep) {
      labels.add(FiltersStrings.deep);
    }
    if (filters.maxResults != defaults.maxResults) {
      labels.add(FiltersStrings.maxResultsLabel(filters.maxResults));
    }
    if (filters.sortBy != SortOption.relevance) {
      labels.add(filters.sortBy.displayName);
    }
    if (!filters.dedupe) {
      labels.add(FiltersStrings.noDuplicatesLabel);
    }
    if (!filters.skipSaved) {
      labels.add(FiltersStrings.includeSavedLabel);
    }
    if (!filters.removeInvalidPhones) {
      labels.add(FiltersStrings.keepInvalidPhonesLabel);
    }
    if (filters.groupByCity) {
      labels.add(FiltersStrings.groupByCity);
    }
    if (filters.radiusKm != kDefaultRadiusKm) {
      labels.add(FiltersStrings.radiusLabel(filters.radiusKm));
    }
    if (filters.country != null) {
      labels.add(filters.country!);
    }
    return List<String>.unmodifiable(labels);
  }
}
