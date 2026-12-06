import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:clienthunt/domain/subscription/subscription_trust.dart';
import 'package:flutter_test/flutter_test.dart';

/// The cold-start decision table, one row per rule.
void main() {
  final DateTime now = DateTime(2026, 12, 4, 10);
  const SubscriptionStatus free = SubscriptionStatus.free();
  final SubscriptionStatus proYearly = SubscriptionStatus(
    tier: SubscriptionTier.pro,
    plan: ProPlan.yearly,
    renewsAt: now.add(const Duration(days: 30)),
    autoRenewing: true,
  );

  SubscriptionStatus effective({
    SubscriptionStatus cached = free,
    DateTime? verifiedAt,
    ReconcileOutcome outcome = ReconcileOutcome.unreachable,
    DateTime? at,
  }) => SubscriptionTrust.effectiveStatus(
    cached: cached,
    lastVerifiedAt: verifiedAt,
    now: at ?? now,
    outcome: outcome,
  );

  group('a confirmed store answer', () {
    test('keeps cached Pro regardless of the verification age', () {
      expect(
        effective(
          cached: proYearly,
          verifiedAt: now.subtract(const Duration(days: 400)),
          outcome: ReconcileOutcome.confirmed,
        ),
        proYearly,
      );
    });

    test('keeps Free free', () {
      expect(
        effective(verifiedAt: now, outcome: ReconcileOutcome.confirmed),
        free,
      );
    });
  });

  group('a confirmed expiry', () {
    test('downgrades at once, even inside a future paid period', () {
      expect(
        effective(
          cached: proYearly,
          verifiedAt: now,
          outcome: ReconcileOutcome.expired,
        ),
        free,
      );
    });

    test('downgrades a cache that has never been verified', () {
      expect(effective(outcome: ReconcileOutcome.expired), free);
    });
  });

  group('the offline grace window', () {
    test('never-verified Pro is not trusted', () {
      expect(effective(cached: proYearly), free);
    });

    test('a cache that has never been Pro stays Free', () {
      expect(effective(verifiedAt: now), free);
    });

    test('47 hours after verification is still Pro', () {
      const SubscriptionStatus cached = SubscriptionStatus(
        tier: SubscriptionTier.pro,
        plan: ProPlan.monthly,
      );
      expect(
        effective(
          cached: cached,
          verifiedAt: now.subtract(const Duration(hours: 47)),
        ),
        cached,
      );
    });

    test('exactly 48 hours after verification is still Pro', () {
      const SubscriptionStatus cached = SubscriptionStatus(
        tier: SubscriptionTier.pro,
        plan: ProPlan.monthly,
      );
      expect(
        effective(
          cached: cached,
          verifiedAt: now.subtract(SubscriptionTrust.graceWindow),
        ),
        cached,
      );
    });

    test('49 hours after verification is Free', () {
      expect(
        effective(
          cached: const SubscriptionStatus(
            tier: SubscriptionTier.pro,
            plan: ProPlan.monthly,
          ),
          verifiedAt: now.subtract(const Duration(hours: 49)),
        ),
        free,
      );
    });

    test('a renewal date later than the grace window wins', () {
      final SubscriptionStatus cached = SubscriptionStatus(
        tier: SubscriptionTier.pro,
        plan: ProPlan.yearly,
        renewsAt: now.add(const Duration(days: 20)),
      );
      expect(
        effective(
          cached: cached,
          verifiedAt: now.subtract(const Duration(hours: 49)),
        ),
        cached,
      );
    });

    test('a renewal date inside the window does not shorten it', () {
      final SubscriptionStatus cached = SubscriptionStatus(
        tier: SubscriptionTier.pro,
        plan: ProPlan.weekly,
        renewsAt: now.subtract(const Duration(hours: 1)),
      );
      expect(
        effective(
          cached: cached,
          verifiedAt: now.subtract(const Duration(hours: 47)),
        ),
        cached,
        reason: '47 hours of grace still applies after the renewal date',
      );
    });

    test('past both the renewal date and the grace window is Free', () {
      final SubscriptionStatus cached = SubscriptionStatus(
        tier: SubscriptionTier.pro,
        plan: ProPlan.weekly,
        renewsAt: now.subtract(const Duration(days: 3)),
      );
      expect(
        effective(
          cached: cached,
          verifiedAt: now.subtract(const Duration(hours: 49)),
        ),
        free,
      );
    });
  });

  group('a clock moved backwards', () {
    test('more than the skew is not trusted', () {
      expect(
        effective(
          cached: proYearly,
          verifiedAt: now,
          at: now.subtract(const Duration(minutes: 10)),
        ),
        free,
      );
    });

    test('inside the skew is still trusted', () {
      expect(
        effective(
          cached: proYearly,
          verifiedAt: now,
          at: now.subtract(const Duration(minutes: 4)),
        ),
        proYearly,
      );
    });

    test('is detected by the helper', () {
      expect(
        SubscriptionTrust.clockMovedBack(
          now,
          now.subtract(const Duration(minutes: 6)),
        ),
        isTrue,
      );
      expect(
        SubscriptionTrust.clockMovedBack(
          now,
          now.subtract(const Duration(minutes: 2)),
        ),
        isFalse,
      );
      expect(SubscriptionTrust.clockMovedBack(null, now), isFalse);
    });
  });
}
