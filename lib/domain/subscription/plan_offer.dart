import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// One purchasable subscription as the store reports it.
///
/// **Prices come from here, never from UI constants.** [amountRupees] is the
/// integer the savings and per-month labels are derived from; [formattedPrice]
/// is the store's localized string (which may include a currency symbol, a
/// decimal, or a different grouping) and is what the plan row prints. A store
/// that changes the price, or a market with a different currency, therefore
/// changes every label without an app update.
///
/// [trialDays] is null for all three launch plans: v1 has no free trial. The UI
/// renders a trial line only when it is non-null, so the capability is modelled
/// without pretending an offer exists.
@immutable
class PlanOffer {
  const PlanOffer({
    required this.planId,
    required this.period,
    required this.amountRupees,
    required this.formattedPrice,
    this.trialDays,
  }) : assert(amountRupees > 0, 'An offer amount must be positive');

  /// Stable id the billing layer uses (`pro_yearly`, …).
  final String planId;

  /// Billing cadence.
  final BillingPeriod period;

  /// Amount in whole rupees; used for derivations, not for display.
  final int amountRupees;

  /// Store-formatted price, for example a localized currency string.
  final String formattedPrice;

  /// Optional trial length. Null on every launch plan.
  final int? trialDays;

  /// True when this offer includes a trial.
  bool get hasTrial => trialDays != null;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanOffer &&
          other.planId == planId &&
          other.period == period &&
          other.amountRupees == amountRupees &&
          other.formattedPrice == formattedPrice &&
          other.trialDays == trialDays;

  @override
  int get hashCode =>
      Object.hash(planId, period, amountRupees, formattedPrice, trialDays);

  @override
  String toString() =>
      'PlanOffer($planId, $amountRupees, ${period.displayName})';
}
