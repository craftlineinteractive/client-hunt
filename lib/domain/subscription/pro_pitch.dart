import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import '../entitlements/feature_gate.dart';
import 'pro_benefits.dart';

/// The paywall's header and the benefit it should lead with.
///
/// [forReason] is an exhaustive switch over [LockReason]: adding a reason to the
/// enum breaks compilation until it has copy, instead of falling back to a
/// generic screen that does not explain why the user is there. The highlighted
/// row is reordered and weighted, never colored.
@immutable
class ProPitch {
  const ProPitch({
    required this.headline,
    required this.subtitle,
    this.highlight,
  });

  final String headline;
  final String subtitle;

  /// The included benefit to show first, or null when no row matches.
  final ProBenefitId? highlight;

  /// The pitch for [reason], or the generic one when null.
  static ProPitch forReason(LockReason? reason) => switch (reason) {
    null => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.subtitle,
    ),
    LockReason.sourceRequiresPro => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.reasonSocialSources,
      highlight: ProBenefitId.socialSources,
    ),
    LockReason.deepSearchRequiresPro => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.reasonDeepSearch,
      highlight: ProBenefitId.deepSearch,
    ),
    LockReason.noWebsiteFilterRequiresPro => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.reasonNoWebsite,
      highlight: ProBenefitId.noWebsite,
    ),
    LockReason.maxResultsRequiresPro => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.reasonMoreResults,
      highlight: ProBenefitId.results,
    ),
    LockReason.savedLeadLimitReached => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.reasonSavedLimit,
      highlight: ProBenefitId.savedLeads,
    ),
    LockReason.dailySearchLimitReached => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.reasonDailyLimit,
      highlight: ProBenefitId.unlimitedSearches,
    ),
    LockReason.adFreeRequiresPro => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.reasonAdFree,
      highlight: ProBenefitId.adFree,
    ),
    LockReason.socialProfilesRequirePro => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.reasonSocialProfiles,
      highlight: ProBenefitId.socialProfiles,
    ),
    LockReason.listLimitReached => const ProPitch(
      headline: ProStrings.title,
      subtitle: ProStrings.reasonListLimit,
      highlight: ProBenefitId.savedLeads,
    ),
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProPitch &&
          other.headline == headline &&
          other.subtitle == subtitle &&
          other.highlight == highlight;

  @override
  int get hashCode => Object.hash(headline, subtitle, highlight);

  @override
  String toString() => 'ProPitch($headline, $subtitle, ${highlight?.name})';
}
