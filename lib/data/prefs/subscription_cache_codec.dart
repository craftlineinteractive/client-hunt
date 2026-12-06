import '../../domain/models/models.dart';
import '../../domain/subscription/subscription_status.dart';
import '../../domain/subscription/subscription_trust.dart';
import 'key_value_store.dart';

/// Stores the subscription cache next to the other preferences.
///
/// A tier that no longer parses, a missing verification time or an unknown plan
/// all read back as **Free with no verification**: the safe direction. A corrupt
/// cache must never grant Pro.
class SubscriptionCacheCodec {
  const SubscriptionCacheCodec._();

  static const String tierKey = 'subscription.tier';
  static const String planIdKey = 'subscription.planId';
  static const String renewsAtKey = 'subscription.renewsAt';
  static const String autoRenewingKey = 'subscription.autoRenewing';
  static const String lastVerifiedAtKey = 'subscription.lastVerifiedAt';
  static const String offersKey = 'subscription.offers';
  static const String offersFetchedAtKey = 'subscription.offersFetchedAt';

  static const List<String> keys = <String>[
    tierKey,
    planIdKey,
    renewsAtKey,
    autoRenewingKey,
    lastVerifiedAtKey,
    offersKey,
    offersFetchedAtKey,
  ];

  /// Reads the cache; anything unreadable is Free and unverified.
  static SubscriptionCache read(KeyValueStore store) {
    final String? tier = store.getString(tierKey);
    final DateTime? verifiedAt = _time(store.getInt(lastVerifiedAtKey));
    if (tier != SubscriptionTier.pro.name || verifiedAt == null) {
      return SubscriptionCache(
        lastVerifiedAt: verifiedAt,
        offersSnapshot: _offers(store.getString(offersKey)),
        offersFetchedAt: _time(store.getInt(offersFetchedAtKey)),
      );
    }
    return SubscriptionCache(
      status: SubscriptionStatus(
        tier: SubscriptionTier.pro,
        plan: _plan(store.getString(planIdKey)),
        renewsAt: _time(store.getInt(renewsAtKey)),
        autoRenewing: store.getBool(autoRenewingKey) ?? false,
      ),
      lastVerifiedAt: verifiedAt,
      offersSnapshot: _offers(store.getString(offersKey)),
      offersFetchedAt: _time(store.getInt(offersFetchedAtKey)),
    );
  }

  /// Writes [cache]. A null [SubscriptionCache.lastVerifiedAt] removes the key,
  /// so "never verified" survives a restart as itself.
  static Future<void> write(
    KeyValueStore store,
    SubscriptionCache cache,
  ) async {
    final SubscriptionStatus status = cache.status;
    await store.setString(tierKey, status.tier.name);
    await _putString(store, planIdKey, status.plan?.id);
    await _putInt(store, renewsAtKey, status.renewsAt?.millisecondsSinceEpoch);
    await store.setBool(autoRenewingKey, status.autoRenewing);
    await _putInt(
      store,
      lastVerifiedAtKey,
      cache.lastVerifiedAt?.millisecondsSinceEpoch,
    );
    await store.setString(offersKey, _encodeOffers(cache.offersSnapshot));
    await _putInt(
      store,
      offersFetchedAtKey,
      cache.offersFetchedAt?.millisecondsSinceEpoch,
    );
  }

  static Future<void> _putInt(
    KeyValueStore store,
    String key,
    int? value,
  ) async {
    if (value == null) {
      await store.remove(key);
      return;
    }
    await store.setInt(key, value);
  }

  static Future<void> _putString(
    KeyValueStore store,
    String key,
    String? value,
  ) async {
    if (value == null) {
      await store.remove(key);
      return;
    }
    await store.setString(key, value);
  }

  static DateTime? _time(int? millis) =>
      millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);

  static ProPlan? _plan(String? id) {
    if (id == null) {
      return null;
    }
    for (final ProPlan plan in ProPlan.all) {
      if (plan.id == id) {
        return plan;
      }
    }
    return null;
  }

  /// Offers are stored as `planId|rupees|formattedPrice` lines.
  static String _encodeOffers(List<CachedOffer> offers) => offers
      .map(
        (CachedOffer offer) =>
            '${offer.planId}|${offer.amountRupees}|${offer.formattedPrice}',
      )
      .join('\n');

  static List<CachedOffer> _offers(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const <CachedOffer>[];
    }
    final List<CachedOffer> offers = <CachedOffer>[];
    for (final String line in raw.split('\n')) {
      final List<String> parts = line.split('|');
      if (parts.length != 3) {
        continue;
      }
      final int? amount = int.tryParse(parts[1]);
      if (amount == null || parts[0].isEmpty) {
        continue;
      }
      offers.add(
        CachedOffer(
          planId: parts[0],
          amountRupees: amount,
          formattedPrice: parts[2],
        ),
      );
    }
    return List<CachedOffer>.unmodifiable(offers);
  }

  /// Removes every subscription key (Reset data does **not** use this: the plan
  /// is not the user's to clear).
  static Future<void> clear(KeyValueStore store) => store.removeAll(keys);

  /// Writes a plan id, kept for symmetry with [_putInt].
  static Future<void> putPlanId(KeyValueStore store, String? planId) =>
      _putString(store, planIdKey, planId);
}
