import 'package:clienthunt/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('defaults', () {
    test('have no active filters', () {
      expect(SearchFilters.defaults.deviationCount(SearchFilters.defaults), 0);
      expect(
        SearchFilters.defaults.deviatesFrom(SearchFilters.defaults),
        isFalse,
      );
    });

    test('are email and phone on, everything else off', () {
      const SearchFilters filters = SearchFilters.defaults;
      expect(filters.hasEmail, isTrue);
      expect(filters.hasPhone, isTrue);
      expect(filters.hasWebsite, isFalse);
      expect(filters.hasWhatsApp, isFalse);
      expect(filters.hasSocial, isFalse);
      expect(filters.noWebsite, isFalse);
      expect(filters.minRating, isNull);
      expect(filters.minReviews, isNull);
      expect(filters.openStatus, OpenStatus.any);
      expect(filters.mustInclude, isEmpty);
      expect(filters.exclude, isEmpty);
      expect(filters.depth, SearchDepth.fast);
      expect(filters.maxResults, 50);
      expect(filters.sortBy, SortOption.relevance);
      expect(filters.dedupe, isTrue);
      expect(filters.skipSaved, isTrue);
      expect(filters.removeInvalidPhones, isTrue);
      expect(filters.groupByCity, isFalse);
      expect(filters.radiusKm, 25);
      expect(filters.country, isNull);
    });

    test('from settings matches the const defaults for default settings', () {
      final SearchFilters derived = SearchFilters.fromSettings(
        const AppSettings(),
        maxResultsCap: 200,
      );
      expect(derived, SearchFilters.defaults);
      expect(derived.deviationCount(SearchFilters.defaults), 0);
    });

    test('from settings clamps a plan-locked result count', () {
      final SearchFilters derived = SearchFilters.fromSettings(
        const AppSettings(maxResults: 200),
        maxResultsCap: 50,
      );
      expect(derived.maxResults, 50);
    });

    test('a changed default makes the same form the new zero', () {
      final SearchFilters defaults = SearchFilters.fromSettings(
        const AppSettings(maxResults: 100),
        maxResultsCap: 200,
      );
      expect(defaults.deviationCount(defaults), 0);
      expect(defaults.deviatesFrom(SearchFilters.defaults), isTrue);
      expect(SearchFilters.defaults.deviationCount(defaults), 1);
    });

    test('Reset parity: fromSettings output is the reset target', () {
      const AppSettings settings = AppSettings(
        maxResults: 100,
        dedupe: false,
        skipSaved: false,
      );
      final SearchFilters defaults = SearchFilters.fromSettings(
        settings,
        maxResultsCap: 200,
      );
      expect(defaults.maxResults, 100);
      expect(defaults.dedupe, isFalse);
      expect(defaults.skipSaved, isFalse);
      expect(defaults.deviationCount(defaults), 0);
    });
  });

  group('activeFilterCount', () {
    test('counts each field once', () {
      final SearchFilters filters = SearchFilters.defaults.copyWith(
        hasEmail: false,
        hasWebsite: true,
        hasWhatsApp: true,
        hasSocial: true,
        noWebsite: true,
        minRating: 4,
        minReviews: 50,
        openStatus: OpenStatus.openNow,
        mustInclude: <String>['dental'],
        exclude: <String>['spa'],
        depth: SearchDepth.deep,
        maxResults: 100,
        sortBy: SortOption.rating,
        dedupe: false,
        skipSaved: false,
        removeInvalidPhones: false,
        groupByCity: true,
        radiusKm: 60,
        country: 'India',
      );
      expect(filters.deviationCount(SearchFilters.defaults), 19);
    });

    test('a null country is the app default and does not count', () {
      expect(SearchFilters.defaults.deviationCount(SearchFilters.defaults), 0);
    });

    test('radius counts only when it differs from the default', () {
      expect(
        SearchFilters.defaults
            .copyWith(radiusKm: 25)
            .deviationCount(SearchFilters.defaults),
        0,
      );
      expect(
        SearchFilters.defaults
            .copyWith(radiusKm: 40)
            .deviationCount(SearchFilters.defaults),
        1,
      );
    });
  });

  group('copyWith', () {
    test('replaces radius and country', () {
      final SearchFilters next = SearchFilters.defaults.copyWith(
        radiusKm: 75,
        country: 'India',
      );
      expect(next.radiusKm, 75);
      expect(next.country, 'India');
    });

    test('can clear the nullable fields', () {
      final SearchFilters base = SearchFilters.defaults.copyWith(
        minRating: 4,
        minReviews: 50,
        country: 'India',
      );
      final SearchFilters cleared = base.copyWith(
        clearMinRating: true,
        clearMinReviews: true,
        clearCountry: true,
      );
      expect(cleared.minRating, isNull);
      expect(cleared.minReviews, isNull);
      expect(cleared.country, isNull);
    });

    test('countryOr falls back to the app default', () {
      expect(SearchFilters.defaults.countryOr('India'), 'India');
      expect(
        SearchFilters.defaults.copyWith(country: 'India').countryOr('Other'),
        'India',
      );
    });
  });

  group('equality', () {
    test('differs on radius and country', () {
      expect(
        SearchFilters.defaults == SearchFilters.defaults.copyWith(radiusKm: 30),
        isFalse,
      );
      expect(
        SearchFilters.defaults ==
            SearchFilters.defaults.copyWith(country: 'India'),
        isFalse,
      );
    });

    test('hash follows equality', () {
      expect(
        SearchFilters.defaults.hashCode,
        SearchFilters.defaults.copyWith(radiusKm: 25).hashCode,
      );
    });
  });
}
