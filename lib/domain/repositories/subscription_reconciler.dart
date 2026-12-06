import '../subscription/subscription_status.dart';
import '../subscription/subscription_trust.dart';

/// Asks the store whether a cached subscription is still valid.
///
/// A separate interface because **reconciling is not purchasing**: the app asks
/// on every cold start, and the answer decides whether cached Pro survives. The
/// real store arrives in prompt E; the fake lets the cold-start rules be tested
/// for confirmed, expired and unreachable outcomes.
abstract interface class SubscriptionReconciler {
  /// Returns the store's answer for [cached].
  ///
  /// Never throws: an unreachable store is
  /// [ReconcileOutcome.unreachable], not an exception, because the caller must
  /// apply the grace window rather than crash.
  Future<ReconcileOutcome> reconcile(SubscriptionStatus cached);
}
