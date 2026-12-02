import 'package:flutter/foundation.dart';

import 'app_settings.dart';
import 'model_equality.dart';

/// Countries the app can search today.
///
/// One entry for now: the catalogs, phone rules and validation all target India.
/// Adding a country later is a one-line change here plus its catalog data.
const List<String> kSupportedCountries = <String>['India'];

/// Radius bounds in kilometres, inclusive.
const int kMinRadiusKm = 1;
const int kMaxRadiusKm = 100;

/// The radius used when the user has not changed it.
const int kDefaultRadiusKm = 25;

/// Business open-state filter.
///
/// There are exactly two values. "Recently active" was dropped from the product:
/// it needs social last-activity data the engine does not have, so offering it
/// would be a promise the app cannot keep. Open-now applies to Maps leads only.
enum OpenStatus {
  /// Any state.
  any(displayName: 'Any'),

  /// Open right now. Maps only.
  openNow(displayName: 'Open now');

  const OpenStatus({required this.displayName});

  /// Label used by the status segmented control.
  final String displayName;
}

/// How much work the engine does per result.
enum SearchDepth {
  /// Listing details only.
  fast(displayName: 'Fast'),

  /// Also crawls business websites for emails and phones. Pro only.
  deep(displayName: 'Deep');

  const SearchDepth({required this.displayName});

  /// Label used by the depth radio tiles.
  final String displayName;

  /// Whether this depth requires a Pro subscription.
  bool get isPro => this == SearchDepth.deep;
}

/// Result ordering.
enum SortOption {
  /// Best match for the query.
  relevance(displayName: 'Relevance'),

  /// Highest rating first. Maps only.
  rating(displayName: 'Rating'),

  /// Most reviews first. Maps only.
  reviews(displayName: 'Reviews'),

  /// Newest discovery first.
  newest(displayName: 'Newest'),

  /// Alphabetical by name.
  name(displayName: 'Name');

  const SortOption({required this.displayName});

  /// Label used by the sort selector.
  final String displayName;

  /// Whether this sort needs Maps-only fields.
  bool get needsMapsData =>
      this == SortOption.rating || this == SortOption.reviews;
}

/// Everything the Filters screen can change before a search runs.
///
/// Defaults match the approved mockup. Some filters depend on data only Maps can
/// provide (rating, reviews, open now) or on Pro (no website, deep search, 200
/// results); the engine must exclude leads that cannot satisfy them rather than
/// pretend they pass (README section 7).
@immutable
class SearchFilters {
  const SearchFilters({
    this.hasEmail = true,
    this.hasPhone = true,
    this.hasWebsite = false,
    this.hasWhatsApp = false,
    this.hasSocial = false,
    this.noWebsite = false,
    this.minRating,
    this.minReviews,
    this.openStatus = OpenStatus.any,
    this.mustInclude = const <String>[],
    this.exclude = const <String>[],
    this.depth = SearchDepth.fast,
    this.maxResults = 50,
    this.sortBy = SortOption.relevance,
    this.dedupe = true,
    this.skipSaved = true,
    this.removeInvalidPhones = true,
    this.groupByCity = false,
    this.radiusKm = kDefaultRadiusKm,
    this.country,
  }) : assert(
         radiusKm >= kMinRadiusKm && radiusKm <= kMaxRadiusKm,
         'Radius must be within the supported range',
       );

  /// **The one definition of default filters.**
  ///
  /// Reset lands here, and Home starts here: email and phone on, everything else
  /// off or at its default, a 25 km radius and the app's default country.
  static const SearchFilters defaults = SearchFilters();

  /// The defaults derived from the user's stored settings.
  ///
  /// Home and the Filters screen both call this, so "Reset" always equals what
  /// Home started with. Settings values outside the plan's ceiling are clamped.
  factory SearchFilters.fromSettings(
    AppSettings settings, {
    required int maxResultsCap,
  }) {
    return SearchFilters(
      maxResults: settings.maxResults.clamp(25, maxResultsCap).toInt(),
      dedupe: settings.dedupe,
      skipSaved: settings.skipSaved,
    );
  }

  /// Require at least one email.
  final bool hasEmail;

  /// Require at least one phone.
  final bool hasPhone;

  /// Require a website.
  final bool hasWebsite;

  /// Require a WhatsApp-capable number.
  final bool hasWhatsApp;

  /// Require at least one social profile link.
  final bool hasSocial;

  /// Require **no** website. Pro only; Maps results only.
  final bool noWebsite;

  /// Minimum Maps rating (3.0–4.5), or null for any.
  final double? minRating;

  /// Minimum Maps review count (10/50/100), or null for any.
  final int? minReviews;

  /// Open-state filter.
  final OpenStatus openStatus;

  /// Keywords a lead must contain (name, category or description).
  final List<String> mustInclude;

  /// Keywords that disqualify a lead.
  final List<String> exclude;

  /// Listing-only or website-crawling search.
  final SearchDepth depth;

  /// Result cap: 25, 50, 100 or 200 (200 is Pro).
  final int maxResults;

  /// Result ordering.
  final SortOption sortBy;

  /// Remove duplicate businesses.
  final bool dedupe;

  /// Skip leads the user already saved.
  final bool skipSaved;

  /// Drop leads whose only phones fail validation.
  final bool removeInvalidPhones;

  /// Group results under city headers.
  final bool groupByCity;

  /// Search radius around the location, in kilometres (1–100).
  final int radiusKm;

  /// Country context. `null` means "use the app's default country".
  final String? country;

  /// The country actually searched: the explicit one, or [defaultCountry].
  String countryOr(String defaultCountry) => country ?? defaultCountry;

  /// How many fields differ from [defaults].
  ///
  /// The one comparison the app uses: Home's Filters badge, the Filters caption,
  /// the Results local-filter check and Reset parity all call this against the
  /// *effective* defaults from settings, never against a literal. Quick toggles
  /// count too: switching Email off is an active filter even though it is a
  /// one-tap control.
  int deviationCount(SearchFilters defaults) {
    int count = 0;
    if (hasEmail != defaults.hasEmail) count++;
    if (hasPhone != defaults.hasPhone) count++;
    if (hasWebsite != defaults.hasWebsite) count++;
    if (hasWhatsApp != defaults.hasWhatsApp) count++;
    if (hasSocial != defaults.hasSocial) count++;
    if (noWebsite != defaults.noWebsite) count++;
    if (minRating != defaults.minRating) count++;
    if (minReviews != defaults.minReviews) count++;
    if (openStatus != defaults.openStatus) count++;
    if (!listsEqual<String>(mustInclude, defaults.mustInclude)) count++;
    if (!listsEqual<String>(exclude, defaults.exclude)) count++;
    if (depth != defaults.depth) count++;
    if (maxResults != defaults.maxResults) count++;
    if (sortBy != defaults.sortBy) count++;
    if (dedupe != defaults.dedupe) count++;
    if (skipSaved != defaults.skipSaved) count++;
    if (removeInvalidPhones != defaults.removeInvalidPhones) count++;
    if (groupByCity != defaults.groupByCity) count++;
    if (radiusKm != defaults.radiusKm) count++;
    if (country != defaults.country) count++;
    return count;
  }

  /// True when anything differs from [defaults].
  bool deviatesFrom(SearchFilters defaults) => deviationCount(defaults) > 0;

  /// Copy with selected fields replaced; null keeps the current value.
  SearchFilters copyWith({
    bool? hasEmail,
    bool? hasPhone,
    bool? hasWebsite,
    bool? hasWhatsApp,
    bool? hasSocial,
    bool? noWebsite,
    double? minRating,
    int? minReviews,
    OpenStatus? openStatus,
    List<String>? mustInclude,
    List<String>? exclude,
    SearchDepth? depth,
    int? maxResults,
    SortOption? sortBy,
    bool? dedupe,
    bool? skipSaved,
    bool? removeInvalidPhones,
    bool? groupByCity,
    int? radiusKm,
    String? country,
    bool clearCountry = false,
    bool clearMinRating = false,
    bool clearMinReviews = false,
  }) {
    return SearchFilters(
      hasEmail: hasEmail ?? this.hasEmail,
      hasPhone: hasPhone ?? this.hasPhone,
      hasWebsite: hasWebsite ?? this.hasWebsite,
      hasWhatsApp: hasWhatsApp ?? this.hasWhatsApp,
      hasSocial: hasSocial ?? this.hasSocial,
      noWebsite: noWebsite ?? this.noWebsite,
      minRating: clearMinRating ? null : (minRating ?? this.minRating),
      minReviews: clearMinReviews ? null : (minReviews ?? this.minReviews),
      openStatus: openStatus ?? this.openStatus,
      mustInclude: mustInclude ?? this.mustInclude,
      exclude: exclude ?? this.exclude,
      depth: depth ?? this.depth,
      maxResults: maxResults ?? this.maxResults,
      sortBy: sortBy ?? this.sortBy,
      dedupe: dedupe ?? this.dedupe,
      skipSaved: skipSaved ?? this.skipSaved,
      removeInvalidPhones: removeInvalidPhones ?? this.removeInvalidPhones,
      groupByCity: groupByCity ?? this.groupByCity,
      radiusKm: radiusKm ?? this.radiusKm,
      country: clearCountry ? null : (country ?? this.country),
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SearchFilters &&
            other.hasEmail == hasEmail &&
            other.hasPhone == hasPhone &&
            other.hasWebsite == hasWebsite &&
            other.hasWhatsApp == hasWhatsApp &&
            other.hasSocial == hasSocial &&
            other.noWebsite == noWebsite &&
            other.minRating == minRating &&
            other.minReviews == minReviews &&
            other.openStatus == openStatus &&
            listsEqual<String>(other.mustInclude, mustInclude) &&
            listsEqual<String>(other.exclude, exclude) &&
            other.depth == depth &&
            other.maxResults == maxResults &&
            other.sortBy == sortBy &&
            other.dedupe == dedupe &&
            other.skipSaved == skipSaved &&
            other.removeInvalidPhones == removeInvalidPhones &&
            other.groupByCity == groupByCity &&
            other.radiusKm == radiusKm &&
            other.country == country;
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
    hasEmail,
    hasPhone,
    hasWebsite,
    hasWhatsApp,
    hasSocial,
    noWebsite,
    minRating,
    minReviews,
    openStatus,
    listsHash<String>(mustInclude),
    listsHash<String>(exclude),
    depth,
    maxResults,
    sortBy,
    dedupe,
    skipSaved,
    removeInvalidPhones,
    groupByCity,
    radiusKm,
    country,
  ]);

  @override
  String toString() =>
      'SearchFilters(max: $maxResults, depth: ${depth.name}, '
      'radius: $radiusKm, country: $country)';
}
