import 'package:flutter/foundation.dart';

import 'plan_offer.dart';
import 'subscription_status.dart';

/// The result of asking the store for plans.
sealed class OffersResult {
  const OffersResult();
}

/// The store answered with the offers, in display order.
final class OffersSuccess extends OffersResult {
  const OffersSuccess(this.offers);

  final List<PlanOffer> offers;
}

/// The store could not be reached or returned nothing usable.
final class OffersFailure extends OffersResult {
  const OffersFailure([this.message]);

  /// Optional detail for the UI; it falls back to its own copy when null.
  final String? message;
}

/// The result of a purchase attempt.
///
/// Pending is deliberately **not** success: the store has not confirmed the
/// charge, so [PurchasePending] grants nothing.
sealed class PurchaseResult {
  const PurchaseResult();
}

/// The purchase completed and the account is now Pro.
final class PurchaseSuccess extends PurchaseResult {
  const PurchaseSuccess(this.status);

  final SubscriptionStatus status;
}

/// The user dismissed the store sheet.
final class PurchaseCancelled extends PurchaseResult {
  const PurchaseCancelled();
}

/// The charge is awaiting confirmation (for example a slow payment method).
final class PurchasePending extends PurchaseResult {
  const PurchasePending();
}

/// The purchase failed; [message] is the store's explanation.
final class PurchaseFailed extends PurchaseResult {
  const PurchaseFailed(this.message);

  final String message;
}

/// The account already owns a subscription; [status] is the active one.
final class PurchaseAlreadyOwned extends PurchaseResult {
  const PurchaseAlreadyOwned(this.status);

  final SubscriptionStatus status;
}

/// The result of restoring purchases.
sealed class RestoreResult {
  const RestoreResult();
}

/// An active subscription was found and is now the current status.
final class RestoreFound extends RestoreResult {
  const RestoreFound(this.status);

  final SubscriptionStatus status;
}

/// The account has no active subscription.
final class RestoreNothing extends RestoreResult {
  const RestoreNothing();
}

/// Restore failed; [message] is safe to show.
final class RestoreFailed extends RestoreResult {
  const RestoreFailed(this.message);

  final String message;
}

/// Equality for tests that compare result objects.
@visibleForTesting
bool sameOfferList(List<PlanOffer> a, List<PlanOffer> b) {
  if (a.length != b.length) {
    return false;
  }
  for (int index = 0; index < a.length; index++) {
    if (a[index] != b[index]) {
      return false;
    }
  }
  return true;
}
