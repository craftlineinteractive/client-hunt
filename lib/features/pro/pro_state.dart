import 'package:flutter/foundation.dart';

import '../../core/constants/app_strings.dart';
import '../../domain/entitlements/entitlements.dart';
import '../../domain/entitlements/pro_args.dart';
import '../../domain/models/models.dart';
import '../../domain/subscription/plan_math.dart';
import '../../domain/subscription/plan_offer.dart';
import '../../domain/subscription/pro_benefits.dart';
import '../../domain/subscription/pro_pitch.dart';
import '../../domain/subscription/subscription_status.dart';

/// Where the paywall is.
enum ProPhase {
  /// Asking the store for plans; skeleton cards.
  loadingOffers,

  /// The store failed; Retry is offered and Continue is disabled.
  offersFailed,

  /// Plans are shown and a purchase can start.
  ready,

  /// A purchase is in flight; every control and close is disabled.
  purchasing,

  /// The store has not confirmed the charge yet. Pro is not granted.
  pending,

  /// The account just became Pro by purchase or restore.
  success,

  /// The paywall was opened by an account that is already Pro.
  alreadyPro,
}

/// Everything the paywall holds.
@immutable
class ProState {
  const ProState({
    required this.args,
    required this.phase,
    required this.status,
    this.offers = const <PlanOffer>[],
    this.selectedPlanId,
    this.failureMessage,
    this.isRestoring = false,
  });

  /// The route's typed extra.
  final ProArgs args;

  final ProPhase phase;

  /// The live subscription status.
  final SubscriptionStatus status;

  /// The store's offers, in display order.
  final List<PlanOffer> offers;

  /// The selected plan id, once offers have loaded.
  final String? selectedPlanId;

  /// A safe message for the failed-offers or failed-purchase state.
  final String? failureMessage;

  /// A restore is in flight (the Restore button shows progress).
  final bool isRestoring;

  /// The reason-aware header copy.
  ProPitch get pitch => ProPitch.forReason(args.reason);

  /// True while a purchase is in flight.
  bool get isPurchasing => phase == ProPhase.purchasing;

  /// True when the plan picker and Continue are interactive.
  bool get canChoosePlan => phase == ProPhase.ready && !isRestoring;

  /// True when Continue may start a purchase.
  bool get canContinue => canChoosePlan && selectedOffer != null;

  /// The selected offer, if the id still exists in the latest offers.
  PlanOffer? get selectedOffer {
    final String? id = selectedPlanId;
    if (id == null) {
      return null;
    }
    for (final PlanOffer offer in offers) {
      if (offer.planId == id) {
        return offer;
      }
    }
    return null;
  }

  /// The yearly offer, when the store returned one.
  PlanOffer? get yearlyOffer => _offerFor(BillingPeriod.yearly);

  /// The monthly offer, when the store returned one.
  PlanOffer? get monthlyOffer => _offerFor(BillingPeriod.monthly);

  /// Whole percent saved by the yearly offer, derived from both amounts.
  int? get savingsPercent {
    final PlanOffer? yearly = yearlyOffer;
    final PlanOffer? monthly = monthlyOffer;
    if (yearly == null || monthly == null) {
      return null;
    }
    return PlanMath.savingPercent(
      yearlyRupees: yearly.amountRupees,
      monthlyRupees: monthly.amountRupees,
    );
  }

  /// Whole rupees per month for the yearly offer.
  int? get yearlyPerMonth {
    final PlanOffer? yearly = yearlyOffer;
    return yearly == null ? null : PlanMath.perMonthRupees(yearly.amountRupees);
  }

  /// The Pro benefits generated from the entitlement sets.
  List<ProBenefit> get benefits =>
      const ProBenefits(free: freeEntitlements, pro: proEntitlements).benefits;

  /// The comparison rows generated from the entitlement sets.
  List<ComparisonRow> get comparisonRows => const ProBenefits(
    free: freeEntitlements,
    pro: proEntitlements,
  ).comparisonRows;

  /// The matching benefit first, then the rest in generated order.
  List<ProBenefit> get orderedBenefits {
    final ProBenefitId? highlight = pitch.highlight;
    if (highlight == null) {
      return benefits;
    }
    final List<ProBenefit> all = benefits;
    final ProBenefit? first = all
        .where((ProBenefit benefit) => benefit.id == highlight)
        .firstOrNull;
    if (first == null) {
      return all;
    }
    return <ProBenefit>[
      first,
      for (final ProBenefit benefit in all)
        if (benefit.id != highlight) benefit,
    ];
  }

  /// The plan name for [period], from copy rather than the model.
  static String planName(BillingPeriod period) => switch (period) {
    BillingPeriod.yearly => ProStrings.planYearly,
    BillingPeriod.monthly => ProStrings.planMonthly,
    BillingPeriod.weekly => ProStrings.planWeekly,
  };

  /// "weekly" / "monthly" / "yearly", for legal sentences.
  static String billingAdverb(BillingPeriod? period) => switch (period) {
    BillingPeriod.weekly => 'weekly',
    BillingPeriod.monthly => 'monthly',
    BillingPeriod.yearly || null => 'yearly',
  };

  /// The subscribed plan's name, or null on Free.
  String? get currentPlanName {
    final ProPlan? plan = status.plan;
    return plan == null ? null : planName(plan.period);
  }

  PlanOffer? _offerFor(BillingPeriod period) {
    for (final PlanOffer offer in offers) {
      if (offer.period == period) {
        return offer;
      }
    }
    return null;
  }

  /// Copy with selected fields replaced.
  ProState copyWith({
    ProPhase? phase,
    SubscriptionStatus? status,
    List<PlanOffer>? offers,
    String? selectedPlanId,
    String? failureMessage,
    bool? isRestoring,
  }) {
    return ProState(
      args: args,
      phase: phase ?? this.phase,
      status: status ?? this.status,
      offers: offers ?? this.offers,
      selectedPlanId: selectedPlanId ?? this.selectedPlanId,
      failureMessage: failureMessage,
      isRestoring: isRestoring ?? this.isRestoring,
    );
  }

  @override
  String toString() =>
      'ProState(${phase.name}, ${selectedPlanId ?? 'no plan'}, '
      '${status.isPro ? 'Pro' : 'Free'})';
}
