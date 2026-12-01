/// External links used by the paywall.
///
/// **TODO(release):** [terms] and [privacy] are placeholders. A hosted Terms of
/// Use and Privacy Policy must exist before launch, and these constants must be
/// replaced with the real URLs. The Google Play subscription page is real and is
/// where cancellation and payment management happen.
abstract final class AppLinks {
  /// TODO(release): replace with the hosted Terms of Use.
  static const String terms = 'https://example.com/clienthunt/terms';

  /// TODO(release): replace with the hosted Privacy Policy.
  static const String privacy = 'https://example.com/clienthunt/privacy';

  /// The Play Store's subscriptions page for the signed-in account.
  static const String playSubscriptions =
      'https://play.google.com/store/account/subscriptions';
}
