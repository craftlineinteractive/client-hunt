import '../repositories/contact_launcher.dart';

/// Advertising privacy controls.
///
/// [privacyOptionsRequired] follows the ad SDK's consent requirement (for
/// example a region that requires a privacy-options entry point). The fake lets
/// a debug build flip it so both Settings variants are reachable. Prompt E wires
/// the real SDK; until then the row opens a fake that reports success.
abstract interface class AdPrivacyService {
  /// True when the "Privacy choices" row must be shown.
  bool get privacyOptionsRequired;

  /// Opens the ad SDK's privacy options form.
  Future<ContactLaunchResult> showPrivacyOptions();
}
