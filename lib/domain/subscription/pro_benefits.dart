import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import '../entitlements/entitlements.dart';
import '../models/models.dart';

/// Stable identity for one included benefit.
///
/// The paywall highlights the row matching the lock reason; an id survives copy
/// changes, so a highlight cannot silently point at the wrong line.
enum ProBenefitId {
  socialSources,
  deepSearch,
  results,
  savedLeads,
  unlimitedSearches,
  noWebsite,
  socialProfiles,
  adFree,
}

/// One line in "Included in all plans".
@immutable
class ProBenefit {
  const ProBenefit({required this.id, required this.text});

  final ProBenefitId id;

  /// Generated from the entitlements, never a literal in a widget.
  final String text;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProBenefit && other.id == id && other.text == text;

  @override
  int get hashCode => Object.hash(id, text);

  @override
  String toString() => 'ProBenefit(${id.name}: $text)';
}

/// What one comparison cell shows.
enum ComparisonMark {
  /// A check icon: the feature is available.
  included,

  /// A dash: the feature is not available.
  excluded,

  /// A generated value such as "50" or "Unlimited".
  text,
}

/// One cell of the Free vs Pro table.
@immutable
class ComparisonValue {
  const ComparisonValue.included()
    : mark = ComparisonMark.included,
      text = null;

  const ComparisonValue.excluded()
    : mark = ComparisonMark.excluded,
      text = null;

  const ComparisonValue.text(String this.text) : mark = ComparisonMark.text;

  final ComparisonMark mark;

  /// Set only for [ComparisonMark.text].
  final String? text;

  /// "—" for excluded, the generated value for text, empty for a check.
  String get label => switch (mark) {
    ComparisonMark.included => '',
    ComparisonMark.excluded => ProStrings.comparisonDash,
    ComparisonMark.text => text ?? '',
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ComparisonValue && other.mark == mark && other.text == text;

  @override
  int get hashCode => Object.hash(mark, text);

  @override
  String toString() => 'ComparisonValue(${mark.name}: ${text ?? ''})';
}

/// One row of the comparison table.
@immutable
class ComparisonRow {
  const ComparisonRow({
    required this.label,
    required this.free,
    required this.pro,
  });

  final String label;
  final ComparisonValue free;
  final ComparisonValue pro;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ComparisonRow &&
          other.label == label &&
          other.free == free &&
          other.pro == pro;

  @override
  int get hashCode => Object.hash(label, free, pro);

  @override
  String toString() => 'ComparisonRow($label)';
}

/// **The paywall's content, generated from the two entitlement sets.**
///
/// Change `freeEntitlements` or `proEntitlements` and both the included list and
/// the comparison table change with it — there is no second copy of "50",
/// "200", "Unlimited" or "Yes" anywhere in the UI. Export formats are
/// deliberately absent: all four are free.
@immutable
class ProBenefits {
  const ProBenefits({required this.free, required this.pro});

  final Entitlements free;
  final Entitlements pro;

  /// "Included in all plans", in a stable reading order.
  ///
  /// Contains only what Pro actually grants. A feature that Pro does not have
  /// (deep search, the no-website filter) is omitted rather than promised.
  List<ProBenefit> get benefits {
    final List<ProBenefit> rows = <ProBenefit>[];
    final List<String> socialNames = _socialNames(pro.allowedSources);
    if (socialNames.isNotEmpty) {
      rows.add(
        ProBenefit(
          id: ProBenefitId.socialSources,
          text: ProStrings.benefitSources(_joinNames(socialNames)),
        ),
      );
    }
    if (pro.deepSearchAllowed) {
      rows.add(
        const ProBenefit(
          id: ProBenefitId.deepSearch,
          text: ProStrings.benefitDeepSearch,
        ),
      );
    }
    rows.add(
      ProBenefit(
        id: ProBenefitId.results,
        text: ProStrings.benefitResults(pro.maxResultsPerSearch),
      ),
    );
    final int? saved = pro.maxSavedLeads;
    final int? lists = pro.maxLists;
    rows.add(
      ProBenefit(
        id: ProBenefitId.savedLeads,
        text: saved == null
            ? ProStrings.benefitSavedUnlimited
            : lists == null
            ? ProStrings.benefitSavedLimitedLists(saved)
            : ProStrings.benefitSavedLimited(saved, lists),
      ),
    );
    if (pro.freeSearchesPerDay == null) {
      rows.add(
        const ProBenefit(
          id: ProBenefitId.unlimitedSearches,
          text: ProStrings.benefitUnlimitedSearches,
        ),
      );
    }
    if (pro.noWebsiteFilterAllowed) {
      rows.add(
        const ProBenefit(
          id: ProBenefitId.noWebsite,
          text: ProStrings.benefitNoWebsite,
        ),
      );
    }
    if (pro.socialProfilesVisible) {
      rows.add(
        const ProBenefit(
          id: ProBenefitId.socialProfiles,
          text: ProStrings.benefitSocialProfiles,
        ),
      );
    }
    if (!pro.adsEnabled) {
      rows.add(
        const ProBenefit(
          id: ProBenefitId.adFree,
          text: ProStrings.benefitAdFree,
        ),
      );
    }
    return List<ProBenefit>.unmodifiable(rows);
  }

  /// The comparison rows, in the order the mockup reads.
  ///
  /// Values are generated: booleans become check/dash, caps become text. The
  /// export row is absent on purpose.
  List<ComparisonRow> get comparisonRows =>
      List<ComparisonRow>.unmodifiable(<ComparisonRow>[
        ComparisonRow(
          label: ProStrings.comparisonMaps,
          free: _included(free.allowedSources.contains(LeadSource.maps)),
          pro: _included(pro.allowedSources.contains(LeadSource.maps)),
        ),
        ComparisonRow(
          label: ProStrings.comparisonSocial,
          free: _included(free.allowedSources.any((LeadSource s) => s.isPro)),
          pro: _included(pro.allowedSources.any((LeadSource s) => s.isPro)),
        ),
        ComparisonRow(
          label: ProStrings.comparisonDeep,
          free: _included(free.deepSearchAllowed),
          pro: _included(pro.deepSearchAllowed),
        ),
        ComparisonRow(
          label: ProStrings.comparisonResults,
          free: ComparisonValue.text('${free.maxResultsPerSearch}'),
          pro: ComparisonValue.text('${pro.maxResultsPerSearch}'),
        ),
        ComparisonRow(
          label: ProStrings.comparisonSaved,
          free: ComparisonValue.text(_cap(free.maxSavedLeads)),
          pro: ComparisonValue.text(_cap(pro.maxSavedLeads)),
        ),
        ComparisonRow(
          label: ProStrings.comparisonLists,
          free: ComparisonValue.text(_cap(free.maxLists)),
          pro: ComparisonValue.text(_cap(pro.maxLists)),
        ),
        ComparisonRow(
          label: ProStrings.comparisonSocialProfiles,
          free: _included(free.socialProfilesVisible),
          pro: _included(pro.socialProfilesVisible),
        ),
        ComparisonRow(
          label: ProStrings.comparisonNoWebsite,
          free: _included(free.noWebsiteFilterAllowed),
          pro: _included(pro.noWebsiteFilterAllowed),
        ),
        ComparisonRow(
          label: ProStrings.comparisonAds,
          free: ComparisonValue.text(_yesNo(free.adsEnabled)),
          pro: ComparisonValue.text(_yesNo(pro.adsEnabled)),
        ),
      ]);

  static ComparisonValue _included(bool value) => value
      ? const ComparisonValue.included()
      : const ComparisonValue.excluded();

  static String _cap(int? value) =>
      value?.toString() ?? ProStrings.comparisonUnlimited;

  static String _yesNo(bool value) =>
      value ? ProStrings.comparisonYes : ProStrings.comparisonNo;

  /// The Pro-only sources this plan allows, in display order.
  static List<String> _socialNames(Set<LeadSource> allowed) => <String>[
    for (final LeadSource source in LeadSource.values)
      if (source.isPro && allowed.contains(source)) source.displayName,
  ];

  /// "Instagram", "Instagram and LinkedIn", "Instagram, LinkedIn and X".
  static String _joinNames(List<String> names) {
    if (names.length <= 1) {
      return names.join();
    }
    return '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';
  }
}
