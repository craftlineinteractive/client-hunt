import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/data/prefs/caching_subscription_repository.dart';
import 'package:clienthunt/data/prefs/key_value_store.dart';
import 'package:clienthunt/data/prefs/persistent_quota_repository.dart';
import 'package:clienthunt/data/prefs/subscription_cache_codec.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:clienthunt/domain/subscription/subscription_trust.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The debug controls must reach the real rules, not a copy of them: the quota
/// day key and the 48 hour grace window are what the gallery walks through.
void main() {
  group('the debug clock', () {
    test('is the real clock until the offset is moved', () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);

      final DateTime before = DateTime.now();
      final DateTime read = container.read(debugClockProvider)();
      final DateTime after = DateTime.now();
      expect(
        read.isBefore(before.subtract(const Duration(seconds: 1))),
        isFalse,
      );
      expect(read.isAfter(after.add(const Duration(seconds: 1))), isFalse);
    });

    test('moves forward by whole days', () {
      final ProviderContainer container = ProviderContainer();
      addTearDown(container.dispose);

      container.read(clockOffsetDaysProvider.notifier).setDays(2);
      final DateTime now = container.read(debugClockProvider)();
      final int hours = now.difference(DateTime.now()).inHours;

      expect(hours, closeTo(48, 1));
    });

    test('starts a new quota day once the offset crosses midnight', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final ProviderContainer container = ProviderContainer(
        overrides: [preferencesStoreProvider.overrideWithValue(store)],
      );
      addTearDown(container.dispose);

      final PersistentQuotaRepository today =
          container.read(quotaRepositoryProvider) as PersistentQuotaRepository;
      expect(await today.consumeOne(), 4);

      container.read(clockOffsetDaysProvider.notifier).setDays(1);
      final PersistentQuotaRepository tomorrow =
          container.read(quotaRepositoryProvider) as PersistentQuotaRepository;
      expect(tomorrow.remainingToday, 5);
    });
  });

  group('the verification age control', () {
    final DateTime verifiedAt = DateTime(2026, 12, 7, 9);

    Future<CachingSubscriptionRepository> buildRepository(
      MemoryKeyValueStore store,
    ) async {
      await SubscriptionCacheCodec.write(
        store,
        SubscriptionCache(
          status: const SubscriptionStatus.pro(plan: ProPlan.monthly),
          lastVerifiedAt: verifiedAt,
        ),
      );
      return CachingSubscriptionRepository(
        source: FakeSubscriptionRepository(),
        reconciler: FakeSubscriptionReconciler(
          outcome: ReconcileOutcome.unreachable,
        ),
        store: store,
        clock: () => verifiedAt,
      );
    }

    test('keeps Pro at 47 hours and drops to Free at 49', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final CachingSubscriptionRepository repository = await buildRepository(
        store,
      );
      addTearDown(repository.dispose);

      await repository.debugAgeVerification(const Duration(hours: 47));
      expect(repository.currentStatus.isPro, isTrue);

      await repository.debugAgeVerification(const Duration(hours: 49));
      expect(repository.currentStatus.isPro, isFalse);

      // The lapsed window is persisted, so the next launch cannot undo it.
      expect(SubscriptionCacheCodec.read(store).status.isPro, isFalse);
    });

    test('0 hours keeps the subscription', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final CachingSubscriptionRepository repository = await buildRepository(
        store,
      );
      addTearDown(repository.dispose);

      await repository.debugAgeVerification(Duration.zero);
      expect(repository.currentStatus.isPro, isTrue);
    });
  });
}
