import '../../domain/repositories/contact_launcher.dart';
import '../../domain/settings/store_actions.dart';

/// Records store actions instead of opening anything.
///
/// Tests assert the row wired the right action; the gallery shows the outcome
/// snackbars. Prompt E supplies the real review flow and advertising settings
/// intent behind the same interface.
class FakeStoreActions implements StoreActions {
  FakeStoreActions({
    this.result = ContactLaunchResult.launched,
    this.latency = Duration.zero,
  });

  /// What every action returns.
  final ContactLaunchResult result;

  /// Simulated platform latency.
  final Duration latency;

  int _rateCalls = 0;
  int _adSettingsCalls = 0;

  /// How many times the rating flow was requested.
  int get rateCalls => _rateCalls;

  /// How many times the ad settings screen was requested.
  int get adSettingsCalls => _adSettingsCalls;

  /// Forgets the recorded calls (tests).
  void clear() {
    _rateCalls = 0;
    _adSettingsCalls = 0;
  }

  @override
  Future<ContactLaunchResult> rateApp() async {
    _rateCalls++;
    await _pause();
    return result;
  }

  @override
  Future<ContactLaunchResult> openAdvertisingSettings() async {
    _adSettingsCalls++;
    await _pause();
    return result;
  }

  Future<void> _pause() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }
}
