import 'package:flutter/foundation.dart';

import 'subscription_status.dart';

/// What the store said when the app last asked.
enum ReconcileOutcome {
  /// The store confirmed the cached subscription is still active.
  confirmed,

  /// The store says the subscription ended (expired, refunded, revoked).
  expired,

  /// The store could not be reached: offline, timeout, billing unavailable.
  unreachable,
}

/// The cached subscription and when the store last confirmed it.
///
/// [lastVerifiedAt] is the moment of the last **successful** store answer, never
/// the last app launch: that is what makes the offline grace window meaningful.
@immutable
class SubscriptionCache {
  const SubscriptionCache({
    this.status = const SubscriptionStatus.free(),
    this.lastVerifiedAt,
    this.offersSnapshot = const <CachedOffer>[],
    this.offersFetchedAt,
  });

  /// The last known status.
  final SubscriptionStatus status;

  /// When the store last confirmed [status], or null if it never did.
  final DateTime? lastVerifiedAt;

  /// The last offers the store returned, for the paywall to show offline.
  final List<CachedOffer> offersSnapshot;

  /// When [offersSnapshot] was fetched.
  final DateTime? offersFetchedAt;

  /// Copy with selected fields replaced.
  SubscriptionCache copyWith({
    SubscriptionStatus? status,
    DateTime? lastVerifiedAt,
    List<CachedOffer>? offersSnapshot,
    DateTime? offersFetchedAt,
  }) {
    return SubscriptionCache(
      status: status ?? this.status,
      lastVerifiedAt: lastVerifiedAt ?? this.lastVerifiedAt,
      offersSnapshot: offersSnapshot ?? this.offersSnapshot,
      offersFetchedAt: offersFetchedAt ?? this.offersFetchedAt,
    );
  }
}

/// One offer as the store last described it.
@immutable
class CachedOffer {
  const CachedOffer({
    required this.planId,
    required this.amountRupees,
    required this.formattedPrice,
  });

  final String planId;
  final int amountRupees;
  final String formattedPrice;
}

/// **The cold-start rule for Free vs Pro.**
///
/// Entitlements derive from the cached status immediately at launch, so a paying
/// user never sees a lock flash while the store is contacted. The cache is only
/// trusted within a bounded window, so a refunded or lapsed subscription cannot
/// stay Pro forever on a device that never reaches the store.
///
/// The rule, applied only when the store is **unreachable**:
///
/// 1. Never verified (`lastVerifiedAt == null`) → **Free**. There is no evidence
///    of a purchase to honour.
/// 2. The clock moved backwards (`now` earlier than `lastVerifiedAt` by more than
///    [clockSkew]) → **Free** until a verification succeeds. A user must not be
///    able to extend Pro by rewinding the device clock.
/// 3. Otherwise Pro stays valid until the **later** of the next renewal date and
///    [graceWindow] after the last verification. That is 48 hours of offline use
///    past the last check, and never less than the paid period that was already
///    confirmed.
/// 4. After that deadline → **Free** until verification succeeds.
///
/// A **confirmed** answer keeps the cached status; a **confirmed expiry**
/// downgrades immediately, with no grace.
class SubscriptionTrust {
  const SubscriptionTrust._();

  /// How long cached Pro survives without a successful store check.
  static const Duration graceWindow = Duration(hours: 48);

  /// How far the device clock may run behind the last verification before the
  /// cache is treated as tampered with.
  static const Duration clockSkew = Duration(minutes: 5);

  /// The status the app should act on, given the cache and a reconcile outcome.
  static SubscriptionStatus effectiveStatus({
    required SubscriptionStatus cached,
    required DateTime? lastVerifiedAt,
    required DateTime now,
    required ReconcileOutcome outcome,
  }) {
    switch (outcome) {
      case ReconcileOutcome.confirmed:
        return cached;
      case ReconcileOutcome.expired:
        return const SubscriptionStatus.free();
      case ReconcileOutcome.unreachable:
        if (!cached.isPro) {
          return cached;
        }
        final DateTime? verifiedAt = lastVerifiedAt;
        if (verifiedAt == null) {
          return const SubscriptionStatus.free();
        }
        if (now.isBefore(verifiedAt.subtract(clockSkew))) {
          return const SubscriptionStatus.free();
        }
        final DateTime graceEnd = verifiedAt.add(graceWindow);
        final DateTime? renewsAt = cached.renewsAt;
        final DateTime deadline = renewsAt != null && renewsAt.isAfter(graceEnd)
            ? renewsAt
            : graceEnd;
        return now.isAfter(deadline) ? const SubscriptionStatus.free() : cached;
    }
  }

  /// True when [now] is more than [clockSkew] behind [lastVerifiedAt].
  static bool clockMovedBack(DateTime? lastVerifiedAt, DateTime now) =>
      lastVerifiedAt != null &&
      now.isBefore(lastVerifiedAt.subtract(clockSkew));
}
