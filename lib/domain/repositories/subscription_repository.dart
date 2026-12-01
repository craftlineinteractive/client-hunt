import '../../core/constants/app_strings.dart';
import '../subscription/subscription_results.dart';
import '../subscription/subscription_status.dart';

/// Where the app learns what the user has paid for.
///
/// The fake (`data/fake/fake_subscription_repository.dart`) is the development
/// source; prompt E replaces it with Play Billing behind this same interface.
/// Nothing else in the app may decide what is Free: everything derives
/// [SubscriptionStatus.entitlements] from [watchStatus].
abstract interface class SubscriptionRepository {
  /// The current status, and again whenever it changes.
  Stream<SubscriptionStatus> watchStatus();

  /// The purchasable plans, in display order.
  Future<OffersResult> loadOffers();

  /// Buys [planId]. The result says whether Pro was actually granted.
  Future<PurchaseResult> purchase(String planId);

  /// Asks the store to restore an existing subscription.
  Future<RestoreResult> restore();
}

/// The safe default used before billing exists: **Free**, offers unavailable.
///
/// Treating "unknown" as Pro would give away paid features during startup, a
/// failed restore or a test; treating it as Free never does. This is also the
/// fallback implementation if a build has no billing configured.
class FreeSubscriptionRepository implements SubscriptionRepository {
  const FreeSubscriptionRepository();

  @override
  Stream<SubscriptionStatus> watchStatus() =>
      Stream<SubscriptionStatus>.value(const SubscriptionStatus.free());

  @override
  Future<OffersResult> loadOffers() async => const OffersFailure();

  @override
  Future<PurchaseResult> purchase(String planId) async =>
      const PurchaseFailed(ProStrings.purchaseFailed);

  @override
  Future<RestoreResult> restore() async =>
      const RestoreFailed(ProStrings.restoreFailed);
}
