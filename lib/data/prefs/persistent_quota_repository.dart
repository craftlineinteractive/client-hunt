import 'dart:async';
import 'dart:math' as math;

import '../../domain/entitlements/entitlements.dart';
import '../../domain/quota/quota_day.dart';
import '../../domain/repositories/quota_repository.dart';
import 'key_value_store.dart';

/// [QuotaRepository] persisted in key-value storage, keyed by local date.
///
/// **Two stored values:** the date the count belongs to and the highest number
/// of searches used on that date. That is all the state the rule needs:
///
/// - a later local date starts a fresh allowance, even if the app was closed at
///   midnight (the date is compared on every read, not reset by a timer);
/// - an earlier local date (the clock moved **backwards**) does not refund
///   anything: the stored maximum is kept and the date is not rewritten;
/// - consuming is serialised through a queue and persisted **before** the new
///   count is emitted, so two taps in the same frame can never both read the
///   same starting count.
///
/// Accepted v1 limitation, by design: a user who changes the device clock can
/// gain searches. Enforcing this needs a server-side counter, which needs a
/// backend; the app ships without one.
class PersistentQuotaRepository implements QuotaRepository {
  PersistentQuotaRepository(
    this._store, {
    DateTime Function()? clock,
    int? limit,
  }) : _clock = clock ?? DateTime.now,
       limit = limit ?? freeEntitlements.freeSearchesPerDay ?? 5;

  /// The storage key for the counted date.
  static const String dateKey = 'quota.date';

  /// The storage key for the maximum used on that date.
  static const String usedKey = 'quota.used';

  final KeyValueStore _store;
  final DateTime Function() _clock;

  /// Searches per day before the allowance is exhausted.
  final int limit;

  final StreamController<int> _changes = StreamController<int>.broadcast();
  Future<void> _queue = Future<void>.value();
  late int _latest = remainingToday;

  /// The count without subscribing, read from the store now.
  int get remainingToday => math.max(0, limit - _usedFor(_today));

  String get _today => QuotaDay.of(_clock());

  int _usedFor(String today) {
    final String? storedDate = _store.getString(dateKey);
    final int used = _store.getInt(usedKey) ?? 0;
    if (storedDate == null) {
      return 0;
    }
    if (today == storedDate) {
      return used;
    }
    if (QuotaDay.isAfter(today, storedDate)) {
      return 0;
    }
    // The clock moved back before the stored date: no refund.
    return used;
  }

  @override
  Stream<int> watchRemainingToday() {
    return Stream<int>.multi((MultiStreamController<int> controller) {
      _latest = remainingToday;
      controller.add(_latest);
      final StreamSubscription<int> subscription = _changes.stream.listen(
        controller.add,
        onError: controller.addError,
      );
      controller.onCancel = subscription.cancel;
    });
  }

  @override
  Future<int> consumeOne() {
    // Serialise: each call starts only after the previous one has persisted.
    final Future<int> next = _queue.then((_) => _consume());
    _queue = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<int> _consume() async {
    final String today = _today;
    final int used = _usedFor(today);
    final int nextUsed = math.min(used + 1, limit);

    final String? storedDate = _store.getString(dateKey);
    final String dateToStore =
        storedDate != null && QuotaDay.isBefore(today, storedDate)
        ? storedDate
        : today;

    await _store.setString(dateKey, dateToStore);
    await _store.setInt(usedKey, nextUsed);

    final int remaining = math.max(0, limit - nextUsed);
    _latest = remaining;
    if (!_changes.isClosed) {
      _changes.add(remaining);
    }
    return remaining;
  }

  /// Releases the change stream.
  Future<void> dispose() => _changes.close();
}
