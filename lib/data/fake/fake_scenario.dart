import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'fake_ad_service.dart';
import 'fake_location_service.dart';

/// Which behaviour the fake engine shows on the next search.
///
/// This is how the B prompts check every state without a network: loading,
/// partial results, empty and both error kinds. Debug builds switch it from the
/// design gallery's "Fake data" panel.
enum FakeScenario {
  /// ~700 ms search that returns the 42 Dentists leads.
  normal(displayName: 'Normal'),

  /// The same run at roughly triple the latency, to see loading states.
  slow(displayName: 'Slow'),

  /// 200 leads, delivered in batches of 8, for long-list and scroll checks.
  large(displayName: 'Large: 200 leads'),

  /// Fails with `noResults`, as the engine does when nothing matched.
  empty(displayName: 'Empty: no results'),

  /// **Completes with zero leads.** The difference from [empty] matters: a
  /// completed search still finalises, but consumes no quota and writes no
  /// history.
  emptyCompleted(displayName: 'Empty: completed'),

  /// Fails immediately with no network.
  errorNoNetwork(displayName: 'Error: no network'),

  /// Fails after the first stage with a rate-limit error.
  errorRateLimited(displayName: 'Error: rate limited'),

  /// Maps succeeds, a social source is blocked: partial degradation.
  partialSourceBlocked(displayName: 'Partial: source blocked');

  const FakeScenario({required this.displayName});

  /// Label for the debug panel.
  final String displayName;
}

/// The scenario the next search uses. Debug-only in practice; harmless in release
/// because it defaults to [FakeScenario.normal].
class FakeScenarioController extends Notifier<FakeScenario> {
  @override
  FakeScenario build() => FakeScenario.normal;

  /// Selects a scenario for the next searches.
  void set(FakeScenario scenario) => state = scenario;
}

/// Current fake search scenario.
final NotifierProvider<FakeScenarioController, FakeScenario>
fakeScenarioProvider = NotifierProvider<FakeScenarioController, FakeScenario>(
  FakeScenarioController.new,
);

/// Ad outcomes used by the fake ad service.
///
/// Changing any of these rebuilds the fake service, which is exactly what the
/// next ad should pick up.
class FakeAdConfigController extends Notifier<FakeAdConfig> {
  @override
  FakeAdConfig build() => const FakeAdConfig();

  /// Replaces the whole configuration.
  void set(FakeAdConfig config) => state = config;

  /// Picks the rewarded outcome.
  void setRewarded(FakeRewardedOutcome outcome) =>
      state = state.copyWith(rewarded: outcome);

  /// Picks the interstitial outcome.
  void setInterstitial(FakeInterstitialOutcome outcome) =>
      state = state.copyWith(interstitial: outcome);
}

/// Current fake ad configuration.
final NotifierProvider<FakeAdConfigController, FakeAdConfig>
fakeAdConfigProvider = NotifierProvider<FakeAdConfigController, FakeAdConfig>(
  FakeAdConfigController.new,
);

/// Debug switch that makes the next [AdTrigger] show an interstitial even when
/// the 35% roll and the action counter would refuse.
///
/// The rest of the policy still applies: Pro and `isBusy` always win.
class ForcedInterstitialController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Turns the override on or off.
  void set(bool value) => state = value;
}

/// Debug "force the next interstitial" switch.
final NotifierProvider<ForcedInterstitialController, bool>
forcedInterstitialProvider =
    NotifierProvider<ForcedInterstitialController, bool>(
      ForcedInterstitialController.new,
    );

/// Location outcome used by the fake location service.
class FakeLocationController extends Notifier<FakeLocationOutcome> {
  @override
  FakeLocationOutcome build() => FakeLocationOutcome.found;

  /// Chooses found, denied or unavailable.
  void set(FakeLocationOutcome outcome) => state = outcome;
}

/// Current fake location outcome.
final NotifierProvider<FakeLocationController, FakeLocationOutcome>
fakeLocationOutcomeProvider =
    NotifierProvider<FakeLocationController, FakeLocationOutcome>(
      FakeLocationController.new,
    );

/// Debug switch for the ad SDK's privacy-options requirement.
///
/// The real value comes from the consent SDK in prompt E; here it lets the
/// Settings privacy row be shown and hidden on a device.
class FakeAdPrivacyRequiredController extends Notifier<bool> {
  @override
  bool build() => false;

  /// Turns the privacy-options row requirement on or off.
  void set(bool value) => state = value;
}

/// Whether "Privacy choices" is required, for the fake ad privacy service.
final NotifierProvider<FakeAdPrivacyRequiredController, bool>
fakeAdPrivacyRequiredProvider =
    NotifierProvider<FakeAdPrivacyRequiredController, bool>(
      FakeAdPrivacyRequiredController.new,
    );

/// What the fake export and share services should do.
///
/// Debug-only switches, so the export screen's progress, failure and
/// share-unavailable states can be seen without a device problem.
@immutable
class FakeExportConfig {
  const FakeExportConfig({
    this.isSlow = false,
    this.fails = false,
    this.shareUnavailable = false,
  });

  /// Makes an export take a few seconds.
  final bool isSlow;

  /// Makes every export fail as if the disk were full.
  final bool fails;

  /// Makes the share sheet report that no target is available.
  final bool shareUnavailable;

  /// Copy with selected fields replaced.
  FakeExportConfig copyWith({
    bool? isSlow,
    bool? fails,
    bool? shareUnavailable,
  }) {
    return FakeExportConfig(
      isSlow: isSlow ?? this.isSlow,
      fails: fails ?? this.fails,
      shareUnavailable: shareUnavailable ?? this.shareUnavailable,
    );
  }
}

/// Holds the fake export switches.
class FakeExportConfigController extends Notifier<FakeExportConfig> {
  @override
  FakeExportConfig build() => const FakeExportConfig();

  /// Replaces the slow or failing switch.
  void set({bool? isSlow, bool? fails}) {
    state = state.copyWith(isSlow: isSlow, fails: fails);
  }

  /// Turns the share-unavailable outcome on or off.
  void setShareUnavailable(bool value) {
    state = state.copyWith(shareUnavailable: value);
  }
}

/// Current fake export configuration.
final NotifierProvider<FakeExportConfigController, FakeExportConfig>
fakeExportConfigProvider =
    NotifierProvider<FakeExportConfigController, FakeExportConfig>(
      FakeExportConfigController.new,
    );
