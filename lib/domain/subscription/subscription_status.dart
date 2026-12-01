import 'package:flutter/foundation.dart';

import '../entitlements/entitlements.dart';
import '../models/models.dart';

/// Which plan the account is on.
enum SubscriptionTier { free, pro }

/// **The single source of truth for Free vs Pro.**
///
/// Entitlements are derived from this value ([entitlements]), never set
/// separately. A store purchase, a restore, the debug switch and a lapsed
/// subscription therefore all move exactly one object, and every screen follows
/// through `entitlementsProvider`.
///
/// [renewsAt] is the next charge date. When [autoRenewing] is false the same
/// date means "access ends on", which is what the paywall shows for a cancelled
/// but still-active subscription.
@immutable
class SubscriptionStatus {
  const SubscriptionStatus({
    required this.tier,
    this.plan,
    this.renewsAt,
    this.autoRenewing = false,
  });

  /// A fresh install: Free, no plan, no date.
  const SubscriptionStatus.free()
    : tier = SubscriptionTier.free,
      plan = null,
      renewsAt = null,
      autoRenewing = false;

  /// An active Pro subscription.
  const SubscriptionStatus.pro({
    required ProPlan this.plan,
    this.renewsAt,
    this.autoRenewing = true,
  }) : tier = SubscriptionTier.pro;

  /// Free or Pro.
  final SubscriptionTier tier;

  /// The subscribed plan, or null on Free.
  final ProPlan? plan;

  /// Next renewal (auto-renewing) or access end date (not renewing).
  final DateTime? renewsAt;

  /// Whether the store will charge again automatically.
  final bool autoRenewing;

  /// True for an active Pro subscription.
  bool get isPro => tier == SubscriptionTier.pro;

  /// The entitlement set this status grants.
  ///
  /// This getter is the only place a tier becomes limits: nothing else may
  /// compare [tier] to grant a feature.
  Entitlements get entitlements => isPro ? proEntitlements : freeEntitlements;

  /// Copy with selected fields replaced.
  SubscriptionStatus copyWith({
    SubscriptionTier? tier,
    ProPlan? plan,
    DateTime? renewsAt,
    bool? autoRenewing,
  }) {
    return SubscriptionStatus(
      tier: tier ?? this.tier,
      plan: plan ?? this.plan,
      renewsAt: renewsAt ?? this.renewsAt,
      autoRenewing: autoRenewing ?? this.autoRenewing,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionStatus &&
          other.tier == tier &&
          other.plan == plan &&
          other.renewsAt == renewsAt &&
          other.autoRenewing == autoRenewing;

  @override
  int get hashCode => Object.hash(tier, plan, renewsAt, autoRenewing);

  @override
  String toString() =>
      'SubscriptionStatus(${tier.name}, ${plan?.id ?? 'no plan'}, '
      'renews: $renewsAt, auto: $autoRenewing)';
}
