import '../../domain/repositories/subscription_reconciler.dart';
import '../../domain/subscription/subscription_status.dart';
import '../../domain/subscription/subscription_trust.dart';

/// A reconciler whose answer the debug gallery and tests can set.
///
/// The three outcomes are exactly the real store's: it confirms the cached
/// status, it reports the subscription as ended, or it cannot be reached.
class FakeSubscriptionReconciler implements SubscriptionReconciler {
  FakeSubscriptionReconciler({
    ReconcileOutcome outcome = ReconcileOutcome.confirmed,
    this.latency = const Duration(milliseconds: 300),
  }) : _outcome = outcome; // ignore: prefer_initializing_formals

  ReconcileOutcome _outcome;

  /// Simulated store round trip.
  final Duration latency;

  /// Calls made, so a test can prove reconciliation runs once per launch.
  int calls = 0;

  /// The current answer.
  ReconcileOutcome get outcome => _outcome;

  /// Replaces the answer for the next call.
  void setOutcome(ReconcileOutcome outcome) => _outcome = outcome;

  @override
  Future<ReconcileOutcome> reconcile(SubscriptionStatus cached) async {
    calls++;
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    return _outcome;
  }
}
