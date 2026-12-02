/// External links used by Settings, the paywall and support.
///
/// **TODO(release):** [terms], [privacy], [help], [supportEmail] and
/// [playStoreListing] are placeholders. A hosted Terms of Use, Privacy Policy
/// and help page must exist before launch, and these constants must be replaced
/// with the real URLs and address. The Google Play subscription page is real and
/// is where cancellation and payment management happen.
abstract final class AppLinks {
  /// TODO(release): replace with the hosted Terms of Use.
  static const String terms = 'https://example.com/clienthunt/terms';

  /// TODO(release): replace with the hosted Privacy Policy.
  static const String privacy = 'https://example.com/clienthunt/privacy';

  /// TODO(release): replace with the hosted help and FAQ page.
  static const String help = 'https://example.com/clienthunt/help';

  /// TODO(release): replace with the real support address.
  static const String supportEmail = 'support@yourdomain';

  /// TODO(release): replace with the live Play Store listing once the app is
  /// published. The package id is final, so only the listing status is missing.
  static const String playStoreListing =
      'https://play.google.com/store/apps/details?id=com.craftlineinteractive.clienthunt';

  /// The Play Store's subscriptions page for the signed-in account.
  static const String playSubscriptions =
      'https://play.google.com/store/account/subscriptions';
}
