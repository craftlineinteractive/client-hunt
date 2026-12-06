import 'package:clienthunt/data/prefs/key_value_store.dart';
import 'package:clienthunt/data/prefs/persistent_quota_repository.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/quota/quota_day.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  DateTime day1(int hour, int minute) => DateTime(2026, 12, 4, hour, minute);
  DateTime day2(int hour, [int minute = 0]) =>
      DateTime(2026, 12, 5, hour, minute);

  group('the date key', () {
    test('is the local calendar date, zero padded', () {
      expect(QuotaDay.of(DateTime(2026, 1, 9, 23, 59)), '2026-01-09');
      expect(QuotaDay.of(DateTime(2026, 12, 4, 0, 1)), '2026-12-04');
    });

    test('compares as dates', () {
      expect(QuotaDay.isAfter('2026-12-05', '2026-12-04'), isTrue);
      expect(QuotaDay.isAfter('2026-12-04', '2026-12-04'), isFalse);
      expect(QuotaDay.isBefore('2026-12-03', '2026-12-04'), isTrue);
    });
  });

  group('the daily count', () {
    test('a first run has the full allowance', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentQuotaRepository quota = PersistentQuotaRepository(
        store,
        clock: () => day1(9, 0),
      );

      expect(quota.remainingToday, 5);
      expect(await quota.watchRemainingToday().first, 5);
      await quota.dispose();
    });

    test('consuming persists before returning the new count', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentQuotaRepository quota = PersistentQuotaRepository(
        store,
        clock: () => day1(9, 0),
      );

      expect(await quota.consumeOne(), 4);
      expect(store.getString(PersistentQuotaRepository.dateKey), '2026-12-04');
      expect(store.getInt(PersistentQuotaRepository.usedKey), 1);
      await quota.dispose();
    });

    test('the count survives a restart on the same day', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentQuotaRepository first = PersistentQuotaRepository(
        store,
        clock: () => day1(9, 0),
      );
      await first.consumeOne();
      await first.consumeOne();
      await first.dispose();

      final PersistentQuotaRepository reopened = PersistentQuotaRepository(
        store,
        clock: () => day1(18, 0),
      );
      expect(reopened.remainingToday, 3);
      await reopened.dispose();
    });

    test('a new local date starts a fresh allowance', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentQuotaRepository quota = PersistentQuotaRepository(
        store,
        clock: () => day1(22, 0),
      );
      await quota.consumeOne();
      await quota.consumeOne();
      expect(quota.remainingToday, 3);

      final PersistentQuotaRepository tomorrow = PersistentQuotaRepository(
        store,
        clock: () => day2(8),
      );
      expect(tomorrow.remainingToday, 5);
      expect(await tomorrow.consumeOne(), 4);
      expect(store.getString(PersistentQuotaRepository.dateKey), '2026-12-05');
      await quota.dispose();
      await tomorrow.dispose();
    });

    test('midnight crossing while running resets without a restart', () async {
      DateTime now = day1(23, 59);
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentQuotaRepository quota = PersistentQuotaRepository(
        store,
        clock: () => now,
      );
      await quota.consumeOne();
      await quota.consumeOne();
      expect(quota.remainingToday, 3);

      now = day2(0, 1);

      expect(quota.remainingToday, 5);
      expect(await quota.consumeOne(), 4);
      await quota.dispose();
    });

    test(
      'a timezone change to a later date resets, to an earlier date does not',
      () async {
        final MemoryKeyValueStore store = MemoryKeyValueStore();
        final PersistentQuotaRepository quota = PersistentQuotaRepository(
          store,
          clock: () => day2(12),
        );
        await quota.consumeOne();
        expect(quota.remainingToday, 4);

        // Same instant, an earlier local day: no refund.
        final PersistentQuotaRepository westward = PersistentQuotaRepository(
          store,
          clock: () => day1(12, 0),
        );
        expect(westward.remainingToday, 4);

        // A later local day is a new allowance.
        final PersistentQuotaRepository eastward = PersistentQuotaRepository(
          store,
          clock: () => DateTime(2026, 12, 6, 1),
        );
        expect(eastward.remainingToday, 5);
        await quota.dispose();
        await westward.dispose();
        await eastward.dispose();
      },
    );

    test('a backwards clock never refunds used searches', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentQuotaRepository quota = PersistentQuotaRepository(
        store,
        clock: () => day2(10),
      );
      await quota.consumeOne();
      await quota.consumeOne();
      await quota.consumeOne();
      expect(quota.remainingToday, 2);

      final MemoryKeyValueStore reloaded = store;
      final PersistentQuotaRepository rewind = PersistentQuotaRepository(
        reloaded,
        clock: () => day1(10, 0),
      );

      expect(rewind.remainingToday, 2);
      expect(await rewind.consumeOne(), 1);
      expect(store.getString(PersistentQuotaRepository.dateKey), '2026-12-05');
      expect(store.getInt(PersistentQuotaRepository.usedKey), 4);
      await quota.dispose();
      await rewind.dispose();
    });

    test('concurrent consumes never lose a search', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentQuotaRepository quota = PersistentQuotaRepository(
        store,
        clock: () => day1(9, 0),
      );

      final List<int> counts = await Future.wait(<Future<int>>[
        quota.consumeOne(),
        quota.consumeOne(),
        quota.consumeOne(),
      ]);

      expect(store.getInt(PersistentQuotaRepository.usedKey), 3);
      expect(counts.last, 2);
      expect(quota.remainingToday, 2);
      await quota.dispose();
    });

    test('the allowance never goes below zero', () async {
      final MemoryKeyValueStore store = MemoryKeyValueStore();
      final PersistentQuotaRepository quota = PersistentQuotaRepository(
        store,
        clock: () => day1(9, 0),
        limit: 2,
      );

      expect(await quota.consumeOne(), 1);
      expect(await quota.consumeOne(), 0);
      expect(await quota.consumeOne(), 0);
      expect(store.getInt(PersistentQuotaRepository.usedKey), 2);
      await quota.dispose();
    });

    test('Pro has no quota: the policy field is unlimited', () {
      expect(freeEntitlements.freeSearchesPerDay, 5);
      expect(proEntitlements.freeSearchesPerDay, isNull);
    });
  });
}
