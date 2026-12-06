import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/data/prefs/caching_subscription_repository.dart';
import 'package:clienthunt/data/prefs/key_value_store.dart';
import 'package:clienthunt/data/prefs/subscription_cache_codec.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/subscription/subscription_results.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:clienthunt/domain/subscription/subscription_trust.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 4, 10);
  final SubscriptionStatus pro = SubscriptionStatus(
    tier: SubscriptionTier.pro,
    plan: ProPlan.yearly,
    renewsAt: now.add(const Duration(days: 30)),
    autoRenewing: true,
  );

  group('the stored cache', () {
    test('a first run is Free and never verified', () {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final SubscriptionCache cache = SubscriptionCacheCodec.read(store);
      expect(cache.status, const SubscriptionStatus.free());
      expect(cache.lastVerifiedAt, isNull);
    });

    test('status, verification time and offers round trip', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      await SubscriptionCacheCodec.write(
        store,
        SubscriptionCache(
          status: pro,
          lastVerifiedAt: now,
          offersSnapshot: const <CachedOffer>[
            CachedOffer(
              planId: 'pro_yearly',
              amountRupees: 1499,
              formattedPrice: '₹1,499',
            ),
          ],
          offersFetchedAt: now,
        ),
      );

      final SubscriptionCache read = SubscriptionCacheCodec.read(store);
      expect(read.status, pro);
      expect(read.lastVerifiedAt, now);
      expect(read.offersSnapshot.single.amountRupees, 1499);
      expect(read.offersFetchedAt, now);
    });

    test('a corrupt tier falls back to Free', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore(<String, Object>{
        SubscriptionCacheCodec.tierKey: 'platinum',
        SubscriptionCacheCodec.lastVerifiedAtKey: now.millisecondsSinceEpoch,
      });
      expect(SubscriptionCacheCodec.read(store).status.isPro, isFalse);
    });

    test('Pro without a verification time is not trusted', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore(<String, Object>{
        SubscriptionCacheCodec.tierKey: 'pro',
        SubscriptionCacheCodec.planIdKey: 'pro_yearly',
      });
      final SubscriptionCache cache = SubscriptionCacheCodec.read(store);
      expect(cache.status.isPro, isFalse, reason: 'no evidence of a purchase');
      expect(cache.lastVerifiedAt, isNull);
    });
  });

  group('cold start and reconcile', () {
    CachingSubscriptionRepository build({
      required MemoryKeyValueStore store,
      required ReconcileOutcome outcome,
      FakeSubscriptionRepository? source,
    }) {
      return CachingSubscriptionRepository(
        source: source ?? FakeSubscriptionRepository(latency: Duration.zero),
        reconciler: FakeSubscriptionReconciler(
          outcome: outcome,
          latency: Duration.zero,
        ),
        store: store,
        clock: () => now,
      );
    }

    test('cached Pro is the first value, before any store answer', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      await SubscriptionCacheCodec.write(
        store,
        SubscriptionCache(status: pro, lastVerifiedAt: now),
      );
      final CachingSubscriptionRepository repository = build(
        store: store,
        outcome: ReconcileOutcome.unreachable,
      );

      expect(repository.currentStatus, pro);
      expect(await repository.watchStatus().first, pro);
      await repository.dispose();
    });

    test('an unreachable store keeps Pro inside the window', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      await SubscriptionCacheCodec.write(
        store,
        SubscriptionCache(
          status: pro,
          lastVerifiedAt: now.subtract(const Duration(hours: 47)),
        ),
      );
      final CachingSubscriptionRepository repository = build(
        store: store,
        outcome: ReconcileOutcome.unreachable,
      );

      expect(await repository.watchStatus().first, pro);
      await repository.reconcileNow();
      expect(SubscriptionCacheCodec.read(store).status, pro);
      await repository.dispose();
    });

    test('an unreachable store past the window downgrades', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      await SubscriptionCacheCodec.write(
        store,
        SubscriptionCache(
          status: const SubscriptionStatus(
            tier: SubscriptionTier.pro,
            plan: ProPlan.monthly,
          ),
          lastVerifiedAt: now.subtract(const Duration(hours: 49)),
        ),
      );
      final CachingSubscriptionRepository repository = build(
        store: store,
        outcome: ReconcileOutcome.unreachable,
      );

      await repository.reconcileNow();
      expect(SubscriptionCacheCodec.read(store).status.isPro, isFalse);
      await repository.dispose();
    });

    test('a confirmed answer refreshes the verification time', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final DateTime old = now.subtract(const Duration(days: 3));
      await SubscriptionCacheCodec.write(
        store,
        SubscriptionCache(status: pro, lastVerifiedAt: old),
      );
      final CachingSubscriptionRepository repository = build(
        store: store,
        outcome: ReconcileOutcome.confirmed,
      );

      await repository.reconcileNow();
      expect(SubscriptionCacheCodec.read(store).lastVerifiedAt, now);
      expect(SubscriptionCacheCodec.read(store).status, pro);
      await repository.dispose();
    });

    test('a confirmed expiry downgrades immediately', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      await SubscriptionCacheCodec.write(
        store,
        SubscriptionCache(status: pro, lastVerifiedAt: now),
      );
      final CachingSubscriptionRepository repository = build(
        store: store,
        outcome: ReconcileOutcome.expired,
      );

      await repository.reconcileNow();
      expect(SubscriptionCacheCodec.read(store).status.isPro, isFalse);
      await repository.dispose();
    });

    test('a purchase is persisted with a fresh verification time', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final CachingSubscriptionRepository repository = build(
        store: store,
        outcome: ReconcileOutcome.unreachable,
      );

      final result = await repository.purchase(ProPlan.yearly.id);

      expect(result, isA<PurchaseSuccess>());
      final SubscriptionCache cache = SubscriptionCacheCodec.read(store);
      expect(cache.status.isPro, isTrue);
      expect(cache.lastVerifiedAt, now);
      await repository.dispose();
    });

    test('the debug pretend-Pro switch writes through the same path', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final FakeSubscriptionRepository source = FakeSubscriptionRepository(
        latency: Duration.zero,
      );
      final CachingSubscriptionRepository repository = build(
        store: store,
        outcome: ReconcileOutcome.unreachable,
        source: source,
      );
      final List<SubscriptionStatus> seen = <SubscriptionStatus>[];
      final subscription = repository.watchStatus().listen(seen.add);
      await Future<void>.delayed(Duration.zero);

      source.setPro(true);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(seen.last.isPro, isTrue);
      expect(SubscriptionCacheCodec.read(store).status.isPro, isTrue);
      await subscription.cancel();
      await repository.dispose();
    });
  });

  group('entitlements on the first frame', () {
    test('the cached status is used before the stream emits', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      await SubscriptionCacheCodec.write(
        store,
        SubscriptionCache(status: pro, lastVerifiedAt: now),
      );
      final ProviderContainer container = ProviderContainer(
        overrides: [
          preferencesStoreProvider.overrideWithValue(store),
          startupSubscriptionStatusProvider.overrideWithValue(pro),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(entitlementsProvider).value, isNull);
      expect(container.read(currentEntitlementsProvider).isPro, isTrue);
      expect(container.read(featureGateProvider).entitlements.isPro, isTrue);
    });

    test('an expired reconcile downgrades the live gate', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      await SubscriptionCacheCodec.write(
        store,
        SubscriptionCache(status: pro, lastVerifiedAt: now),
      );
      final ProviderContainer container = ProviderContainer(
        overrides: [
          preferencesStoreProvider.overrideWithValue(store),
          startupSubscriptionStatusProvider.overrideWithValue(pro),
          subscriptionReconcilerProvider.overrideWithValue(
            FakeSubscriptionReconciler(
              outcome: ReconcileOutcome.expired,
              latency: Duration.zero,
            ),
          ),
          fakeSubscriptionRepositoryProvider.overrideWithValue(
            FakeSubscriptionRepository(latency: Duration.zero),
          ),
        ],
      );
      addTearDown(container.dispose);

      // The gate must be listened to, not just read: a read does not subscribe,
      // and would never see the downgrade.
      final ProviderSubscription<FeatureGate> gate = container.listen(
        featureGateProvider,
        (FeatureGate? _, FeatureGate _) {},
      );
      addTearDown(gate.close);
      expect(container.read(featureGateProvider).entitlements.isPro, isTrue);
      // Keep a listener alive and let the reconcile answer arrive, instead of
      // awaiting the provider's future (which would hang if the provider were
      // rebuilt before its first emission).
      final ProviderSubscription<AsyncValue<SubscriptionStatus>> subscription =
          container.listen(subscriptionStatusProvider, (
            AsyncValue<SubscriptionStatus>? _,
            AsyncValue<SubscriptionStatus> _,
          ) {
            // Listener only: the value is read after the reconcile lands.
          });
      addTearDown(subscription.close);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final SubscriptionStatus? live = container
          .read(subscriptionStatusProvider)
          .value;
      expect(live, isNotNull);
      expect(live!.isPro, isFalse);
      expect(
        container.read(featureGateProvider).entitlements.isPro,
        isFalse,
        reason: 'the gate follows the downgrade without a restart',
      );
    });
  });
}
