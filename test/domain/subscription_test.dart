import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/subscription/plan_math.dart';
import 'package:clienthunt/domain/subscription/plan_offer.dart';
import 'package:clienthunt/domain/subscription/pro_benefits.dart';
import 'package:clienthunt/domain/subscription/pro_pitch.dart';
import 'package:clienthunt/domain/subscription/subscription_results.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 1, 10);

  FakeSubscriptionRepository fake({
    FakePurchaseOutcome purchase = FakePurchaseOutcome.success,
    FakeRestoreOutcome restore = FakeRestoreOutcome.nothing,
    FakeOffersOutcome offers = FakeOffersOutcome.success,
    SubscriptionStatus? status,
  }) {
    return FakeSubscriptionRepository(
      purchaseOutcome: purchase,
      restoreOutcome: restore,
      offersOutcome: offers,
      initialStatus: status,
      latency: Duration.zero,
      slowLatency: Duration.zero,
      clock: () => now,
    );
  }

  group('PlanMath', () {
    test('derives Save 16% and ₹250 from 2999 / 299', () {
      expect(
        PlanMath.savingPercent(yearlyRupees: 2999, monthlyRupees: 299),
        16,
      );
      expect(PlanMath.perMonthRupees(2999), 250);
    });

    test('rounds other amounts to whole numbers', () {
      expect(
        PlanMath.savingPercent(yearlyRupees: 1200, monthlyRupees: 120),
        17,
      );
      expect(PlanMath.perMonthRupees(1200), 100);
      expect(PlanMath.savingPercent(yearlyRupees: 999, monthlyRupees: 99), 16);
      // A yearly plan that costs more than twelve months saves nothing.
      expect(PlanMath.savingPercent(yearlyRupees: 4000, monthlyRupees: 299), 0);
    });

    test('rejects non-positive amounts', () {
      expect(
        () => PlanMath.savingPercent(yearlyRupees: 0, monthlyRupees: 299),
        throwsArgumentError,
      );
      expect(() => PlanMath.perMonthRupees(-1), throwsArgumentError);
    });
  });

  group('ProBenefits', () {
    const ProBenefits benefits = ProBenefits(
      free: freeEntitlements,
      pro: proEntitlements,
    );

    test('generates the included list from entitlements', () {
      final List<String> lines = <String>[
        for (final ProBenefit benefit in benefits.benefits) benefit.text,
      ];
      expect(lines, contains('Search Instagram, LinkedIn, Facebook and X'));
      expect(lines, contains('Up to 200 results per search'));
      expect(lines, contains('Unlimited saved leads and lists'));
      expect(lines, contains('Find businesses with no website'));
      expect(lines, contains('Ad-free experience'));
      expect(lines.any((String line) => line.contains('Priority')), isFalse);
      expect(lines.any((String line) => line.contains('Export')), isFalse);
    });

    test('the comparison has no export row and uses generated values', () {
      final List<ComparisonRow> rows = benefits.comparisonRows;
      expect(rows.map((ComparisonRow row) => row.label), <String>[
        'Maps leads',
        'Social sources',
        'Deep search',
        'Results per search',
        'Saved leads',
        'Lists',
        'Social profiles and links in exports',
        'No-website filter',
        'Ads',
      ]);
      expect(
        rows
            .firstWhere(
              (ComparisonRow row) => row.label == ProStrings.comparisonResults,
            )
            .pro
            .text,
        '200',
      );
      expect(
        rows
            .firstWhere(
              (ComparisonRow row) => row.label == ProStrings.comparisonSaved,
            )
            .pro
            .text,
        ProStrings.comparisonUnlimited,
      );
      expect(
        rows
            .firstWhere(
              (ComparisonRow row) => row.label == ProStrings.comparisonMaps,
            )
            .free
            .mark,
        ComparisonMark.included,
      );
    });

    test('changing an entitlement changes the paywall text', () {
      final Entitlements changedPro = proEntitlements.copyWith(
        maxResultsPerSearch: 300,
        maxSavedLeads: 900,
        deepSearchAllowed: false,
      );
      final Entitlements changedFree = freeEntitlements.copyWith(
        maxResultsPerSearch: 25,
        adsEnabled: false,
        allowedSources: <LeadSource>{LeadSource.maps, LeadSource.linkedin},
      );
      final ProBenefits changed = ProBenefits(
        free: changedFree,
        pro: changedPro,
      );
      final List<String> lines = <String>[
        for (final ProBenefit benefit in changed.benefits) benefit.text,
      ];
      expect(lines, contains('Up to 300 results per search'));
      expect(lines, contains('Up to 900 saved leads and unlimited lists'));
      expect(lines, isNot(contains(ProStrings.benefitDeepSearch)));

      final List<ComparisonRow> rows = changed.comparisonRows;
      final ComparisonRow saved = rows.firstWhere(
        (ComparisonRow row) => row.label == ProStrings.comparisonSaved,
      );
      expect(saved.free.text, '50');
      expect(saved.pro.text, '900');
      final ComparisonRow ads = rows.firstWhere(
        (ComparisonRow row) => row.label == ProStrings.comparisonAds,
      );
      expect(ads.free.text, ProStrings.comparisonNo);
      expect(ads.pro.text, ProStrings.comparisonNo);
    });
  });

  group('ProPitch', () {
    test('the generic pitch has no highlighted row', () {
      final ProPitch generic = ProPitch.forReason(null);
      expect(generic.headline, ProStrings.title);
      expect(generic.subtitle, ProStrings.subtitle);
      expect(generic.highlight, isNull);
    });

    test('every lock reason has copy and a matching benefit', () {
      for (final LockReason reason in LockReason.values) {
        final ProPitch pitch = ProPitch.forReason(reason);
        expect(pitch.headline, ProStrings.title, reason: '$reason headline');
        expect(pitch.subtitle, isNotEmpty, reason: '$reason subtitle');
        expect(pitch.highlight, isNotNull, reason: '$reason highlight');
      }
    });

    test('the source reason names the four social sources', () {
      expect(
        ProPitch.forReason(LockReason.sourceRequiresPro).subtitle,
        'Search Instagram, LinkedIn, Facebook and X',
      );
      expect(
        ProPitch.forReason(LockReason.socialProfilesRequirePro).highlight,
        ProBenefitId.socialProfiles,
      );
    });
  });

  group('SubscriptionStatus and the fake lifecycle', () {
    test('entitlements are derived from the status alone', () {
      const SubscriptionStatus free = SubscriptionStatus.free();
      const SubscriptionStatus pro = SubscriptionStatus.pro(
        plan: ProPlan.yearly,
      );
      expect(free.isPro, isFalse);
      expect(free.entitlements, freeEntitlements);
      expect(pro.isPro, isTrue);
      expect(pro.entitlements, proEntitlements);
    });

    test('a successful purchase grants Pro, plan and renewal', () async {
      final FakeSubscriptionRepository repository = fake();
      final OffersResult offers = await repository.loadOffers();
      final OfferView view = OfferView(offers as OffersSuccess);

      final PurchaseResult result = await repository.purchase(
        view.yearly.planId,
      );
      expect(result, isA<PurchaseSuccess>());
      final SubscriptionStatus status = (result as PurchaseSuccess).status;
      expect(status.isPro, isTrue);
      expect(status.plan?.id, view.yearly.planId);
      expect(status.renewsAt, now.add(const Duration(days: 365)));
      expect(status.autoRenewing, isTrue);
      expect(status.entitlements, proEntitlements);
      // The stream and the getter agree.
      expect((await repository.watchStatus().first), status);
    });

    test('pending grants nothing', () async {
      final FakeSubscriptionRepository repository = fake(
        purchase: FakePurchaseOutcome.pending,
      );
      expect(await repository.purchase('pro_yearly'), isA<PurchasePending>());
      expect(repository.status.isPro, isFalse);
    });

    test('cancelled and failed leave the account Free', () async {
      final FakeSubscriptionRepository cancelled = fake(
        purchase: FakePurchaseOutcome.cancelled,
      );
      expect(await cancelled.purchase('pro_yearly'), isA<PurchaseCancelled>());
      expect(cancelled.status.isPro, isFalse);

      final FakeSubscriptionRepository failed = fake(
        purchase: FakePurchaseOutcome.failed,
      );
      final PurchaseResult result = await failed.purchase('pro_yearly');
      expect(result, isA<PurchaseFailed>());
      expect((result as PurchaseFailed).message, isNotEmpty);
      expect(failed.status.isPro, isFalse);
    });

    test('already owned returns and applies the active status', () async {
      final FakeSubscriptionRepository repository = fake(
        purchase: FakePurchaseOutcome.alreadyOwned,
      );
      final PurchaseResult result = await repository.purchase('pro_monthly');
      expect(result, isA<PurchaseAlreadyOwned>());
      expect((result as PurchaseAlreadyOwned).status.isPro, isTrue);
      expect(repository.status.isPro, isTrue);
    });

    test('restore found grants Pro; nothing does not', () async {
      final FakeSubscriptionRepository found = fake(
        restore: FakeRestoreOutcome.found,
      );
      final RestoreResult result = await found.restore();
      expect(result, isA<RestoreFound>());
      expect((result as RestoreFound).status.isPro, isTrue);
      expect(found.status.isPro, isTrue);

      final FakeSubscriptionRepository nothing = fake();
      expect(await nothing.restore(), isA<RestoreNothing>());
      expect(nothing.status.isPro, isFalse);

      final FakeSubscriptionRepository failed = fake(
        restore: FakeRestoreOutcome.failed,
      );
      expect(await failed.restore(), isA<RestoreFailed>());
      expect(failed.status.isPro, isFalse);
    });

    test('the status presets flip the real status', () async {
      final FakeSubscriptionRepository repository = fake();
      repository.setStatusPreset(FakeStatusPreset.proWeeklyNotRenewing);
      expect(repository.status.isPro, isTrue);
      expect(repository.status.plan?.period, BillingPeriod.weekly);
      expect(repository.status.autoRenewing, isFalse);
      expect(repository.status.renewsAt, now.add(const Duration(days: 7)));

      repository.setStatusPreset(FakeStatusPreset.free);
      expect(repository.status.isPro, isFalse);
    });
  });
}

/// Small reader for the three fake offers, so the test does not hard-code ids.
class OfferView {
  OfferView(OffersSuccess success) : _offers = success.offers;

  final List<PlanOffer> _offers;

  PlanOffer get yearly =>
      _offers.firstWhere((PlanOffer o) => o.period == BillingPeriod.yearly);
}
