import 'dart:async';

import '../../domain/repositories/subscription_reconciler.dart';
import '../../domain/repositories/subscription_repository.dart';
import '../../domain/subscription/subscription_results.dart';
import '../../domain/subscription/subscription_status.dart';
import '../../domain/subscription/subscription_trust.dart';
import 'key_value_store.dart';
import 'subscription_cache_codec.dart';

/// [SubscriptionRepository] that persists what the store last said and applies
/// [SubscriptionTrust] on every cold start.
///
/// **Why it wraps instead of replacing:** the screens keep using the unchanged
/// interface, and prompt E swaps the source for Play Billing without touching the
/// cache, the grace window or the entitlement plumbing.
///
/// Lifecycle of one launch:
///
/// 1. The cached status is available synchronously ([currentStatus]) and is what
///    `runApp` already used for the first frame.
/// 2. [watchStatus] emits it at once, so no screen ever sees a stale Free.
/// 3. [reconcileNow] asks the store. Confirmed keeps it and refreshes the
///    verification time; expired downgrades immediately; unreachable leaves the
///    grace window in charge.
/// 4. Every later store change (a purchase, a restore, the debug Pretend Pro
///    switch) is treated as confirmed and persisted with a new verification time.
class CachingSubscriptionRepository implements SubscriptionRepository {
  CachingSubscriptionRepository({
    required SubscriptionRepository source,
    required SubscriptionReconciler reconciler,
    required KeyValueStore store,
    SubscriptionCache? initial,
    DateTime Function()? clock,
  }) : _source = source, // ignore: prefer_initializing_formals
       _reconciler = reconciler, // ignore: prefer_initializing_formals
       _store = store,
       _clock = clock ?? DateTime.now,
       _cache = initial ?? SubscriptionCacheCodec.read(store) {
    _latest = currentStatus;
  }

  final SubscriptionRepository _source;
  final SubscriptionReconciler _reconciler;
  final KeyValueStore _store;
  final DateTime Function() _clock;
  final StreamController<SubscriptionStatus> _changes =
      StreamController<SubscriptionStatus>.broadcast();

  SubscriptionCache _cache;
  StreamSubscription<SubscriptionStatus>? _sourceSubscription;
  bool _reconciled = false;
  bool _reconciling = false;

  /// The value every new listener receives first.
  ///
  /// A broadcast stream drops events added while nobody is attached, so the
  /// latest status is replayed per listener instead of being lost between a
  /// `yield` and a `yield*` (which would leave a buying user on Free).
  late SubscriptionStatus _latest;

  /// The stored cache, for tests and debug screens.
  SubscriptionCache get cache => _cache;

  /// The status to act on right now, before any store answer.
  ///
  /// Startup treats the store as not yet reached, so the grace window applies.
  SubscriptionStatus get currentStatus => SubscriptionTrust.effectiveStatus(
    cached: _cache.status,
    lastVerifiedAt: _cache.lastVerifiedAt,
    now: _clock(),
    outcome: ReconcileOutcome.unreachable,
  );

  @override
  Stream<SubscriptionStatus> watchStatus() {
    _start();
    return Stream<SubscriptionStatus>.multi((
      MultiStreamController<SubscriptionStatus> controller,
    ) {
      controller.add(_latest);
      final StreamSubscription<SubscriptionStatus> subscription = _changes
          .stream
          .listen(controller.add, onError: controller.addError);
      controller.onCancel = subscription.cancel;
    });
  }

  /// Starts one reconcile and one source subscription for this launch.
  void _start() {
    if (!_reconciled && !_reconciling) {
      unawaited(reconcileNow());
    }
    _sourceSubscription ??= _source
        .watchStatus()
        .skip(1)
        .listen(
          _onStoreStatus,
          onError: (Object _) {
            // A store stream error is "not reachable": the cache rule stands.
          },
        );
  }

  /// Asks the store now. Safe to call twice: one reconcile runs at a time and a
  /// completed reconcile is not repeated.
  Future<void> reconcileNow() async {
    if (_reconciling) {
      return;
    }
    _reconciling = true;
    final DateTime now = _clock();
    final SubscriptionStatus cached = _cache.status;
    ReconcileOutcome outcome;
    try {
      outcome = await _reconciler.reconcile(cached);
    } catch (_) {
      outcome = ReconcileOutcome.unreachable;
    }

    if (outcome == ReconcileOutcome.confirmed) {
      _cache = _cache.copyWith(status: cached, lastVerifiedAt: now);
    } else if (outcome == ReconcileOutcome.expired) {
      _cache = _cache.copyWith(
        status: const SubscriptionStatus.free(),
        lastVerifiedAt: now,
      );
    }

    final SubscriptionStatus effective = SubscriptionTrust.effectiveStatus(
      cached: _cache.status,
      lastVerifiedAt: _cache.lastVerifiedAt,
      now: now,
      outcome: outcome,
    );
    // Keep the *effective* status in the cache: a lapsed grace window is a
    // downgrade the next launch must not undo.
    if (effective != _cache.status) {
      _cache = _cache.copyWith(status: effective);
    }
    _reconciling = false;
    _reconciled = true;
    await _persist();
    _emit(effective);
  }

  /// Debug only: pretends the last successful store check was [age] ago.
  ///
  /// Applies the offline rule right away and persists the result, so the next
  /// launch agrees. Used by the gallery to walk 0, 47 and 49 hours against the
  /// 48 hour grace window.
  Future<void> debugAgeVerification(Duration age) async {
    _cache = _cache.copyWith(lastVerifiedAt: _clock().subtract(age));
    final SubscriptionStatus effective = currentStatus;
    if (effective != _cache.status) {
      _cache = _cache.copyWith(status: effective);
    }
    await _persist();
    _emit(effective);
  }

  @override
  Future<OffersResult> loadOffers() async {
    final OffersResult result = await _source.loadOffers();
    if (result is OffersSuccess) {
      _cache = _cache.copyWith(
        offersSnapshot: <CachedOffer>[
          for (final offer in result.offers)
            CachedOffer(
              planId: offer.planId,
              amountRupees: offer.amountRupees,
              formattedPrice: offer.formattedPrice,
            ),
        ],
        offersFetchedAt: _clock(),
      );
      unawaited(_persist());
    }
    return result;
  }

  @override
  Future<PurchaseResult> purchase(String planId) async {
    final PurchaseResult result = await _source.purchase(planId);
    if (result is PurchaseSuccess) {
      await _acceptStoreStatus(result.status);
    } else if (result is PurchaseAlreadyOwned) {
      await _acceptStoreStatus(result.status);
    }
    return result;
  }

  @override
  Future<RestoreResult> restore() async {
    final RestoreResult result = await _source.restore();
    if (result case RestoreFound(status: final SubscriptionStatus status)) {
      await _acceptStoreStatus(status);
    }
    return result;
  }

  /// A store answer that is authoritative **now**: persist it with a fresh
  /// verification time and emit it.
  Future<void> _acceptStoreStatus(SubscriptionStatus status) async {
    _cache = _cache.copyWith(status: status, lastVerifiedAt: _clock());
    _reconciled = true;
    await _persist();
    _emit(status);
  }

  void _onStoreStatus(SubscriptionStatus status) {
    // The source's own stream (the fake's Pretend Pro switch, a store push).
    unawaited(_acceptStoreStatus(status));
  }

  Future<void> _persist() => SubscriptionCacheCodec.write(_store, _cache);

  void _emit(SubscriptionStatus status) {
    _latest = status;
    if (!_changes.isClosed) {
      _changes.add(status);
    }
  }

  /// Releases the change stream and the source subscription.
  Future<void> dispose() async {
    await _sourceSubscription?.cancel();
    await _changes.close();
  }
}
