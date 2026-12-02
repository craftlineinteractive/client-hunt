import 'dart:async';

import '../../core/constants/app_strings.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/subscription_repository.dart';
import '../../domain/subscription/plan_offer.dart';
import '../../domain/subscription/subscription_results.dart';
import '../../domain/subscription/subscription_status.dart';

/// What `loadOffers` should do on the next call.
enum FakeOffersOutcome { success, slow, fail }

/// What `purchase` should do on the next call.
enum FakePurchaseOutcome {
  success,
  slow,
  cancelled,
  pending,
  failed,
  alreadyOwned,
}

/// What `restore` should do on the next call.
enum FakeRestoreOutcome { found, nothing, failed }

/// The starting subscription a debug build can jump to.
enum FakeStatusPreset { free, proYearlyRenewing, proWeeklyNotRenewing }

/// A stateful in-memory subscription: no billing, no storage, no network.
///
/// It owns a real broadcast stream so a purchase, a restore, a status preset or
/// the gallery's pretend-Pro switch all reach `entitlementsProvider` live. The
/// purchase outcomes cover the store's real shapes — success, cancelled,
/// pending, failure and already-owned — and **pending never grants Pro**.
class FakeSubscriptionRepository implements SubscriptionRepository {
  factory FakeSubscriptionRepository({
    FakeOffersOutcome offersOutcome = FakeOffersOutcome.success,
    FakePurchaseOutcome purchaseOutcome = FakePurchaseOutcome.success,
    FakeRestoreOutcome restoreOutcome = FakeRestoreOutcome.nothing,
    SubscriptionStatus? initialStatus,
    Duration latency = const Duration(milliseconds: 400),
    Duration slowLatency = const Duration(milliseconds: 2500),
    DateTime Function()? clock,
  }) {
    return FakeSubscriptionRepository._(
      offersOutcome: offersOutcome,
      purchaseOutcome: purchaseOutcome,
      restoreOutcome: restoreOutcome,
      status: initialStatus ?? const SubscriptionStatus.free(),
      latency: latency,
      slowLatency: slowLatency,
      clock: clock ?? DateTime.now,
    );
  }

  FakeSubscriptionRepository._({
    required this._offersOutcome,
    required this._purchaseOutcome,
    required this._restoreOutcome,
    required this._status,
    required this.latency,
    required this.slowLatency,
    required this._clock,
  });

  /// Normal simulated work.
  final Duration latency;

  /// Latency for the `slow` offers scenario.
  final Duration slowLatency;

  final DateTime Function() _clock;
  final StreamController<SubscriptionStatus> _changes =
      StreamController<SubscriptionStatus>.broadcast();

  FakeOffersOutcome _offersOutcome;
  FakePurchaseOutcome _purchaseOutcome;
  FakeRestoreOutcome _restoreOutcome;
  SubscriptionStatus _status;
  int _purchaseAttempts = 0;

  /// How many purchase calls reached the repository (a double-tap guard test).
  int get purchaseAttempts => _purchaseAttempts;

  /// The current status without subscribing.
  SubscriptionStatus get status => _status;

  /// Current debug outcomes, read by the gallery.
  FakeOffersOutcome get offersOutcome => _offersOutcome;
  FakePurchaseOutcome get purchaseOutcome => _purchaseOutcome;
  FakeRestoreOutcome get restoreOutcome => _restoreOutcome;

  /// Replaces the offer outcome for the next call.
  void setOffersOutcome(FakeOffersOutcome outcome) => _offersOutcome = outcome;

  /// Replaces the purchase outcome for the next call.
  void setPurchaseOutcome(FakePurchaseOutcome outcome) =>
      _purchaseOutcome = outcome;

  /// Replaces the restore outcome for the next call.
  void setRestoreOutcome(FakeRestoreOutcome outcome) =>
      _restoreOutcome = outcome;

  /// Jumps the account to a debug preset.
  void setStatusPreset(FakeStatusPreset preset) {
    _setStatus(switch (preset) {
      FakeStatusPreset.free => const SubscriptionStatus.free(),
      FakeStatusPreset.proYearlyRenewing => _proStatus(
        ProPlan.yearly,
        autoRenewing: true,
      ),
      FakeStatusPreset.proWeeklyNotRenewing => _proStatus(
        ProPlan.weekly,
        autoRenewing: false,
      ),
    });
  }

  /// The old "pretend Pro" switch, now expressed as a real status flip.
  void setPro(bool value) => setStatusPreset(
    value ? FakeStatusPreset.proYearlyRenewing : FakeStatusPreset.free,
  );

  @override
  Stream<SubscriptionStatus> watchStatus() async* {
    yield _status;
    yield* _changes.stream;
  }

  @override
  Future<OffersResult> loadOffers() async {
    final FakeOffersOutcome outcome = _offersOutcome;
    await _pause(outcome == FakeOffersOutcome.slow ? slowLatency : latency);
    return switch (outcome) {
      FakeOffersOutcome.success ||
      FakeOffersOutcome.slow => OffersSuccess(_offers),
      FakeOffersOutcome.fail => const OffersFailure(),
    };
  }

  @override
  Future<PurchaseResult> purchase(String planId) async {
    _purchaseAttempts++;
    // The slow scenario holds the processing state for five seconds, long
    // enough to see it on a device before the store confirms.
    await _pause(
      _purchaseOutcome == FakePurchaseOutcome.slow
          ? const Duration(seconds: 5)
          : latency,
    );
    switch (_purchaseOutcome) {
      case FakePurchaseOutcome.cancelled:
        return const PurchaseCancelled();
      case FakePurchaseOutcome.pending:
        // Pending grants nothing: the store has not confirmed the charge.
        return const PurchasePending();
      case FakePurchaseOutcome.failed:
        return const PurchaseFailed(ProStrings.purchaseFailed);
      case FakePurchaseOutcome.alreadyOwned:
        final SubscriptionStatus owned = _status.isPro
            ? _status
            : _proStatus(ProPlan.yearly, autoRenewing: true);
        _setStatus(owned);
        return PurchaseAlreadyOwned(owned);
      case FakePurchaseOutcome.success || FakePurchaseOutcome.slow:
        final PlanOffer? offer = _offerFor(planId);
        if (offer == null) {
          return const PurchaseFailed(ProStrings.planUnavailable);
        }
        final SubscriptionStatus next = _proStatus(
          _planFor(offer),
          autoRenewing: true,
        );
        _setStatus(next);
        return PurchaseSuccess(next);
    }
  }

  @override
  Future<RestoreResult> restore() async {
    await _pause(latency);
    switch (_restoreOutcome) {
      case FakeRestoreOutcome.failed:
        return const RestoreFailed(ProStrings.restoreFailed);
      case FakeRestoreOutcome.nothing:
        return const RestoreNothing();
      case FakeRestoreOutcome.found:
        final SubscriptionStatus found = _status.isPro
            ? _status
            : _proStatus(ProPlan.yearly, autoRenewing: true);
        _setStatus(found);
        return RestoreFound(found);
    }
  }

  /// The three launch offers, built from the one plan list.
  List<PlanOffer> get _offers => <PlanOffer>[
    for (final ProPlan plan in ProPlan.all)
      PlanOffer(
        planId: plan.id,
        period: plan.period,
        amountRupees: plan.priceInRupees,
        formattedPrice: plan.formattedPrice,
        // v1 has no trial: every launch offer leaves this null.
      ),
  ];

  PlanOffer? _offerFor(String planId) {
    for (final PlanOffer offer in _offers) {
      if (offer.planId == planId) {
        return offer;
      }
    }
    return null;
  }

  ProPlan _planFor(PlanOffer offer) {
    for (final ProPlan plan in ProPlan.all) {
      if (plan.id == offer.planId) {
        return plan;
      }
    }
    return ProPlan(
      id: offer.planId,
      name: offer.period.displayName,
      priceInRupees: offer.amountRupees,
      period: offer.period,
    );
  }

  SubscriptionStatus _proStatus(ProPlan plan, {required bool autoRenewing}) {
    return SubscriptionStatus(
      tier: SubscriptionTier.pro,
      plan: plan,
      renewsAt: _clock().add(_periodLength(plan.period)),
      autoRenewing: autoRenewing,
    );
  }

  static Duration _periodLength(BillingPeriod period) => switch (period) {
    BillingPeriod.weekly => const Duration(days: 7),
    BillingPeriod.monthly => const Duration(days: 30),
    BillingPeriod.yearly => const Duration(days: 365),
  };

  void _setStatus(SubscriptionStatus next) {
    if (_status == next) {
      return;
    }
    _status = next;
    if (!_changes.isClosed) {
      _changes.add(next);
    }
  }

  Future<void> _pause(Duration duration) async {
    if (duration > Duration.zero) {
      await Future<void>.delayed(duration);
    }
  }
}
