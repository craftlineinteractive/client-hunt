import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/filters/filter_rules.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const FeatureGate free = FeatureGate(freeEntitlements);
  const FeatureGate pro = FeatureGate(proEntitlements);

  KeywordError? validate(
    String value, {
    List<String> include = const <String>[],
    List<String> exclude = const <String>[],
    KeywordTarget target = KeywordTarget.include,
  }) {
    return FilterRules.validateKeyword(
      value,
      existingInclude: include,
      existingExclude: exclude,
      target: target,
    );
  }

  group('normalizeKeyword', () {
    test('trims and collapses inner whitespace', () {
      expect(
        FilterRules.normalizeKeyword('  dental   clinic  '),
        'dental clinic',
      );
    });

    test('keeps case for display', () {
      expect(FilterRules.normalizeKeyword('Dental'), 'Dental');
    });
  });

  group('validateKeyword', () {
    test('rejects an empty or whitespace value', () {
      expect(validate(''), KeywordError.empty);
      expect(validate('   '), KeywordError.empty);
    });

    test('rejects a single character', () {
      expect(validate('a'), KeywordError.tooShort);
    });

    test('rejects more than 30 characters', () {
      expect(validate('a' * 31), KeywordError.tooLong);
      expect(validate('a' * 30), isNull);
    });

    test('accepts letters, numbers, spaces, - & \' and .', () {
      expect(validate("Smith & Sons - Unit 2.'s"), isNull);
    });

    test('rejects other characters', () {
      expect(validate('café'), KeywordError.invalidCharacters);
      expect(validate('dental!'), KeywordError.invalidCharacters);
      expect(validate('a/b'), KeywordError.invalidCharacters);
    });

    test('caps each list at ten keywords', () {
      final List<String> full = <String>[
        for (int index = 0; index < 10; index++) 'keyword $index',
      ];
      expect(validate('eleven', include: full), KeywordError.tooMany);
      expect(validate('eleven', include: full.take(9).toList()), isNull);
    });

    test('rejects a case-insensitive duplicate in the same list', () {
      expect(
        validate('DENTAL', include: const <String>['dental']),
        KeywordError.duplicate,
      );
    });

    test('names the other list when the keyword is there', () {
      expect(
        validate('dental', exclude: const <String>['Dental']),
        KeywordError.inOtherList,
      );
      expect(
        validate(
          'dental',
          include: const <String>['dental'],
          target: KeywordTarget.exclude,
        ),
        KeywordError.inOtherList,
      );
    });

    test('checks length before the cap', () {
      final List<String> full = <String>[
        for (int index = 0; index < 10; index++) 'keyword $index',
      ];
      expect(validate('a', include: full), KeywordError.tooShort);
    });
  });

  group('sanitizeForPlan', () {
    test('leaves an allowed Free draft alone', () {
      const SearchFilters filters = SearchFilters();
      expect(FilterRules.sanitizeForPlan(filters, free), filters);
    });

    test(
      'drops a locked max results to the highest allowed at or below it',
      () {
        const SearchFilters filters = SearchFilters(maxResults: 200);
        expect(FilterRules.sanitizeForPlan(filters, free).maxResults, 50);
        expect(
          FilterRules.sanitizeForPlan(
            const SearchFilters(maxResults: 100),
            free,
          ).maxResults,
          50,
        );
      },
    );

    test('drops locked depth and no website on Free', () {
      const SearchFilters filters = SearchFilters(
        depth: SearchDepth.deep,
        noWebsite: true,
      );
      final SearchFilters sanitized = FilterRules.sanitizeForPlan(
        filters,
        free,
      );
      expect(sanitized.depth, SearchDepth.fast);
      expect(sanitized.noWebsite, isFalse);
    });

    test('keeps everything on Pro', () {
      const SearchFilters filters = SearchFilters(
        maxResults: 200,
        depth: SearchDepth.deep,
        noWebsite: true,
      );
      expect(FilterRules.sanitizeForPlan(filters, pro), filters);
    });

    test('never changes anything but the gated fields', () {
      const SearchFilters filters = SearchFilters(
        maxResults: 200,
        depth: SearchDepth.deep,
        minRating: 4,
        hasWebsite: true,
        radiusKm: 60,
      );
      final SearchFilters sanitized = FilterRules.sanitizeForPlan(
        filters,
        free,
      );
      expect(sanitized.minRating, 4);
      expect(sanitized.hasWebsite, isTrue);
      expect(sanitized.radiusKm, 60);
    });
  });

  group('requiresNewSearch', () {
    SearchFilters withEmailOff() =>
        SearchFilters.defaults.copyWith(hasEmail: false);

    test('an identical pair changes nothing', () {
      final FiltersChange change = FilterRules.requiresNewSearch(
        SearchFilters.defaults,
        SearchFilters.defaults,
      );
      expect(change.needsSearch, isFalse);
      expect(change.appliedLocally, isEmpty);
      expect(change.isEmpty, isTrue);
    });

    test('hasEmail and hasPhone need a new search', () {
      expect(
        FilterRules.requiresNewSearch(
          SearchFilters.defaults,
          withEmailOff(),
        ).pendingSearch,
        <FilterField>{FilterField.hasEmail},
      );
      expect(
        FilterRules.requiresNewSearch(
          SearchFilters.defaults,
          SearchFilters.defaults.copyWith(hasPhone: false),
        ).pendingSearch,
        <FilterField>{FilterField.hasPhone},
      );
    });

    test('local fields never ask for a search', () {
      final SearchFilters next = SearchFilters.defaults.copyWith(
        hasWebsite: true,
        hasWhatsApp: true,
        hasSocial: true,
        minRating: 4,
        minReviews: 100,
        mustInclude: <String>['dental'],
        exclude: <String>['spa'],
        sortBy: SortOption.rating,
      );
      final FiltersChange change = FilterRules.requiresNewSearch(
        SearchFilters.defaults,
        next,
      );
      expect(change.needsSearch, isFalse);
      expect(
        change.appliedLocally,
        containsAll(<FilterField>[
          FilterField.hasWebsite,
          FilterField.hasWhatsApp,
          FilterField.hasSocial,
          FilterField.minRating,
          FilterField.minReviews,
          FilterField.mustInclude,
          FilterField.exclude,
          FilterField.sortBy,
        ]),
      );
    });

    test('engine fields need a search', () {
      final SearchFilters next = SearchFilters.defaults.copyWith(
        noWebsite: true,
        openStatus: OpenStatus.openNow,
        depth: SearchDepth.deep,
        maxResults: 100,
        radiusKm: 60,
        country: 'India',
        dedupe: false,
        skipSaved: false,
        removeInvalidPhones: false,
        groupByCity: true,
      );
      final FiltersChange change = FilterRules.requiresNewSearch(
        SearchFilters.defaults,
        next,
      );
      expect(
        change.pendingSearch,
        containsAll(<FilterField>[
          FilterField.noWebsite,
          FilterField.openStatus,
          FilterField.depth,
          FilterField.maxResults,
          FilterField.radiusKm,
          FilterField.country,
          FilterField.dedupe,
          FilterField.skipSaved,
          FilterField.removeInvalidPhones,
          FilterField.groupByCity,
        ]),
      );
      expect(change.appliedLocally, isEmpty);
    });

    test('a mixed change splits both ways', () {
      final FiltersChange change = FilterRules.requiresNewSearch(
        SearchFilters.defaults,
        withEmailOff().copyWith(minRating: 4.5, depth: SearchDepth.deep),
      );
      expect(change.needsSearch, isTrue);
      expect(change.appliedLocally, <FilterField>{FilterField.minRating});
      expect(change.pendingSearch, <FilterField>{
        FilterField.hasEmail,
        FilterField.depth,
      });
    });

    test('sort is local', () {
      expect(
        FilterRules.requiresNewSearch(
          SearchFilters.defaults,
          SearchFilters.defaults.copyWith(sortBy: SortOption.name),
        ).appliedLocally,
        <FilterField>{FilterField.sortBy},
      );
    });
  });

  group('filterSummaryLabels', () {
    test('defaults have no labels', () {
      expect(FilterRules.filterSummaryLabels(SearchFilters.defaults), isEmpty);
    });

    test('describes the active filters in screen order', () {
      final List<String> labels = FilterRules.filterSummaryLabels(
        SearchFilters.defaults.copyWith(
          hasWebsite: true,
          minRating: 4,
          openStatus: OpenStatus.openNow,
          mustInclude: <String>['dental'],
          exclude: <String>['spa'],
          depth: SearchDepth.deep,
          maxResults: 100,
          radiusKm: 60,
          groupByCity: true,
        ),
      );
      expect(
        labels,
        containsAll(<String>[
          FiltersStrings.hasWebsite,
          '4.0+ rating',
          FiltersStrings.openNow,
          'Must include: dental',
          'Exclude: spa',
          FiltersStrings.deep,
          '100 results',
          '60 km radius',
          FiltersStrings.groupByCity,
        ]),
      );
      expect(labels.first, FiltersStrings.hasWebsite);
    });

    test('describes switched-off defaults', () {
      final List<String> labels = FilterRules.filterSummaryLabels(
        SearchFilters.defaults.copyWith(hasEmail: false, hasPhone: false),
      );
      expect(labels, <String>[
        FiltersStrings.noEmailLabel,
        FiltersStrings.noPhoneLabel,
      ]);
    });
  });
}
