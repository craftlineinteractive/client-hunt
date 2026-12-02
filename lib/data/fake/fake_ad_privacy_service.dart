import '../../domain/repositories/contact_launcher.dart';
import '../../domain/settings/ad_privacy_service.dart';

/// The ad SDK's privacy options, faked for B8.
///
/// [privacyOptionsRequired] is a debug switch so both Settings variants are
/// reachable without a real consent SDK. Prompt E replaces this fake and keeps
/// the "Privacy choices" row driven by the real requirement.
class FakeAdPrivacyService implements AdPrivacyService {
  FakeAdPrivacyService({
    this.privacyOptionsRequired = false,
    this.result = ContactLaunchResult.launched,
  });

  @override
  final bool privacyOptionsRequired;

  /// What [showPrivacyOptions] returns.
  final ContactLaunchResult result;

  int _showCalls = 0;

  /// How many times the form was requested.
  int get showCalls => _showCalls;

  /// Forgets the recorded calls (tests).
  void clear() => _showCalls = 0;

  @override
  Future<ContactLaunchResult> showPrivacyOptions() async {
    _showCalls++;
    return result;
  }
}
