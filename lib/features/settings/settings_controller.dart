import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/app_links.dart';
import '../../core/constants/app_strings.dart';
import '../../domain/entitlements/entitlements.dart';
import '../../domain/entitlements/feature_gate.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/contact_launcher.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/saved/saved_query.dart';
import '../../domain/settings/ad_privacy_service.dart';
import '../../domain/settings/app_info.dart';
import '../../domain/settings/data_maintenance.dart';
import '../../domain/settings/storage_estimator.dart';
import '../../domain/subscription/subscription_status.dart';

/// One-shot things the Settings screen must do but the controller must not.
sealed class SettingsUiEvent {
  const SettingsUiEvent();
}

/// Show a snackbar with [text].
final class SettingsMessage extends SettingsUiEvent {
  const SettingsMessage(this.text);

  final String text;
}

/// Open the paywall with [reason].
final class SettingsOpenPro extends SettingsUiEvent {
  const SettingsOpenPro(this.reason);

  final LockReason reason;
}

/// Ask the page to show the clear-history confirmation.
final class SettingsConfirmClearHistory extends SettingsUiEvent {
  const SettingsConfirmClearHistory();
}

/// Ask the page to confirm deleting [count] saved leads.
final class SettingsConfirmClearSaved extends SettingsUiEvent {
  const SettingsConfirmClearSaved(this.count);

  final int count;
}

/// Ask the page to confirm the settings reset.
final class SettingsConfirmReset extends SettingsUiEvent {
  const SettingsConfirmReset();
}

/// Open [url] through the contact launcher.
final class SettingsOpenLink extends SettingsUiEvent {
  const SettingsOpenLink(this.url);

  final String url;
}

/// Push the Export screen with [args].
final class SettingsOpenExport extends SettingsUiEvent {
  const SettingsOpenExport(this.args);

  final ExportArgs args;
}

/// Open Flutter's license page.
final class SettingsShowLicenses extends SettingsUiEvent {
  const SettingsShowLicenses();
}

/// Push the debug design gallery (debug builds only).
final class SettingsOpenGallery extends SettingsUiEvent {
  const SettingsOpenGallery();
}

/// Everything the Settings screen draws.
@immutable
class SettingsState {
  const SettingsState({
    required this.settings,
    required this.status,
    required this.entitlements,
    required this.savedCount,
    required this.listCount,
    required this.historyCount,
    required this.storage,
    this.appInfo,
    this.privacyOptionsRequired = false,
  });

  /// The live settings value.
  final AppSettings settings;

  /// Live subscription status; the Pro card reads plan and renewal shape.
  final SubscriptionStatus status;

  /// Live entitlements; gates the search-default sheets.
  final Entitlements entitlements;

  /// How many leads are saved.
  final int savedCount;

  /// How many lists exist (they survive clearing leads).
  final int listCount;

  /// How many recent searches exist.
  final int historyCount;

  /// The "about N KB" estimate for those counts.
  final StorageEstimate storage;

  /// Name and version, once loaded.
  final AppInfo? appInfo;

  /// True when the ad SDK requires a privacy-options entry point.
  final bool privacyOptionsRequired;

  /// True for Pro; hides the Privacy and ads group and swaps the Pro card.
  bool get isPro => status.isPro;

  /// The gate the sheets use.
  FeatureGate get gate => FeatureGate(entitlements);

  /// "1.0.0 (1)" once loaded, otherwise the app's known version.
  String get appVersion => appInfo?.displayVersion ?? AppStrings.version;

  /// The value shown beside "Default sources".
  String get sourcesValue {
    final List<String> names = <String>[
      for (final LeadSource source in LeadSource.values)
        if (settings.defaultSources.contains(source)) source.displayName,
    ];
    return names.isEmpty ? LeadSource.maps.displayName : names.join(', ');
  }

  @override
  String toString() =>
      'SettingsState(${isPro ? 'Pro' : 'Free'}, $savedCount saved, '
      '${storage.label})';
}

/// Drives the Settings tab.
///
/// It reads live streams for settings, subscription, saved leads, lists and
/// history, so every count and the storage estimate update after a clear without
/// a reload. All side effects leave as [SettingsUiEvent]s; the page owns copy,
/// dialogs, snackbars and navigation.
class SettingsController extends Notifier<SettingsState> {
  /// Loaded once per controller, not once per stream emission.
  AppInfo? _cachedInfo;

  /// One-shot events; the page subscribes in `initState`.
  ///
  /// The bus is a separate provider so a rebuild of this controller (every live
  /// count emission rebuilds it) never closes the page's subscription.
  Stream<SettingsUiEvent> get events =>
      ref.read(_settingsEventBusProvider).stream;

  @override
  SettingsState build() {
    final AppSettings settings =
        ref.watch(settingsProvider).value ?? AppSettings.defaults;
    final SubscriptionStatus status =
        ref.watch(subscriptionStatusProvider).value ??
        const SubscriptionStatus.free();
    final Entitlements entitlements = ref.watch(currentEntitlementsProvider);
    final int savedCount = ref.watch(savedLeadCountProvider).value ?? 0;
    final int listCount = ref.watch(savedListCountProvider).value ?? 0;
    final int historyCount = ref.watch(searchHistoryCountProvider).value ?? 0;
    final AdPrivacyService adPrivacy = ref.watch(adPrivacyServiceProvider);

    final SettingsState initial = SettingsState(
      settings: settings,
      status: status,
      entitlements: entitlements,
      savedCount: savedCount,
      listCount: listCount,
      historyCount: historyCount,
      storage: StorageEstimator.estimate(
        savedLeadCount: savedCount,
        listCount: listCount,
        historyCount: historyCount,
        settings: settings,
      ),
      privacyOptionsRequired: adPrivacy.privacyOptionsRequired,
      appInfo: _cachedInfo,
    );

    // Version arrives asynchronously; the placeholder matches pubspec.yaml.
    if (_cachedInfo == null) {
      unawaited(_loadAppInfo());
    }
    return initial;
  }

  Future<void> _loadAppInfo() async {
    try {
      final AppInfo info = await ref.read(appInfoServiceProvider).load();
      if (!ref.mounted) {
        return;
      }
      _cachedInfo = info;
      state = SettingsState(
        settings: state.settings,
        status: state.status,
        entitlements: state.entitlements,
        savedCount: state.savedCount,
        listCount: state.listCount,
        historyCount: state.historyCount,
        storage: state.storage,
        appInfo: info,
        privacyOptionsRequired: state.privacyOptionsRequired,
      );
    } catch (_) {
      // The row falls back to AppStrings.version; nothing to report.
    }
  }

  // ---------------------------------------------------------------------------
  // Appearance and search defaults
  // ---------------------------------------------------------------------------

  /// Writes the theme mode; `themeModeProvider` derives from the same value.
  Future<void> setTheme(ThemeMode mode) async {
    // Also tell Android, so the launch window of the next start matches the
    // choice instead of flashing the system's theme.
    await _mutate((AppSettings settings) => settings.copyWith(themeMode: mode));
    await ref.read(appNightModeProvider).apply(mode);
  }

  /// Sets the default sources.
  ///
  /// At least one source stays selected, and a locked source opens the paywall
  /// with `sourceRequiresPro` instead of being written.
  Future<void> setDefaultSources(Set<LeadSource> sources) async {
    if (sources.isEmpty) {
      _emit(const SettingsMessage(SettingsStrings.lastSourceRequired));
      return;
    }
    final FeatureGate gate = state.gate;
    for (final LeadSource source in sources) {
      final LockReason? reason = gate.reasonForSource(source);
      if (reason != null) {
        _emit(SettingsOpenPro(reason));
        return;
      }
    }
    await _mutate(
      (AppSettings settings) => settings.copyWith(
        defaultSources: Set<LeadSource>.unmodifiable(sources),
      ),
    );
  }

  /// Sets the default result cap; a locked cap opens the paywall and changes
  /// nothing.
  Future<void> setDefaultMaxResults(int value) async {
    final LockReason? reason = state.gate.reasonForMaxResults(value);
    if (reason != null) {
      _emit(SettingsOpenPro(reason));
      return;
    }
    await _mutate(
      (AppSettings settings) => settings.copyWith(maxResults: value),
    );
  }

  /// Flips "Remove duplicates".
  Future<void> toggleDedupe(bool value) =>
      _mutate((AppSettings settings) => settings.copyWith(dedupe: value));

  /// Flips "Skip leads I already saved".
  Future<void> toggleSkipSaved(bool value) =>
      _mutate((AppSettings settings) => settings.copyWith(skipSaved: value));

  /// Flips "Ad personalization". Free only in the UI; the write is harmless.
  Future<void> toggleAdPersonalization(bool value) => _mutate(
    (AppSettings settings) => settings.copyWith(adPersonalization: value),
  );

  // ---------------------------------------------------------------------------
  // Data
  // ---------------------------------------------------------------------------

  /// Asks the page to confirm clearing history.
  void requestClearHistory() => _emit(const SettingsConfirmClearHistory());

  /// Clears history after confirmation. Saved leads stay.
  Future<void> confirmClearHistory() async {
    final DataMaintenanceResult result = await ref
        .read(dataMaintenanceProvider)
        .clearHistory();
    if (!ref.mounted || !result.clearedHistory) {
      return;
    }
    _emit(const SettingsMessage(SettingsStrings.historyClearedToast));
  }

  /// Asks the page to confirm deleting every saved lead.
  void requestClearSaved() =>
      _emit(SettingsConfirmClearSaved(state.savedCount));

  /// Deletes every saved lead after confirmation; lists stay, empty.
  Future<void> confirmClearSaved() async {
    final DataMaintenanceResult result = await ref
        .read(dataMaintenanceProvider)
        .clearSavedLeads();
    if (!ref.mounted) {
      return;
    }
    _emit(
      SettingsMessage(
        SettingsStrings.leadsClearedToast(result.deletedSavedLeads),
      ),
    );
  }

  /// Asks the page to confirm the settings reset.
  void requestReset() => _emit(const SettingsConfirmReset());

  /// Resets AppSettings only, after confirmation.
  Future<void> confirmReset() async {
    final DataMaintenanceResult result = await ref
        .read(dataMaintenanceProvider)
        .resetSettings();
    if (!ref.mounted || !result.didResetSettings) {
      return;
    }
    _emit(const SettingsMessage(SettingsStrings.settingsResetToast));
  }

  /// Opens Export with every saved lead as the pool.
  Future<void> exportAllSaved() async {
    final SavedSnapshot snapshot = await ref
        .read(leadRepositoryProvider)
        .watchSaved(const SavedQuery())
        .first;
    if (!ref.mounted) {
      return;
    }
    if (snapshot.leads.isEmpty) {
      _emit(const SettingsMessage(SettingsStrings.noSavedLeads));
      return;
    }
    _emit(
      SettingsOpenExport(
        ExportArgs(
          title: SavedStrings.title,
          leadIds: <String>[for (final Lead lead in snapshot.leads) lead.id],
          resultCount: snapshot.totalSaved,
          withEmail: snapshot.leads.where((Lead lead) => lead.hasEmail).length,
          withPhone: snapshot.leads.where((Lead lead) => lead.hasPhone).length,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Support, legal and debug
  // ---------------------------------------------------------------------------

  /// Opens Play's rating flow.
  Future<void> rate() async {
    _report(await ref.read(storeActionsProvider).rateApp());
  }

  /// Opens the share sheet with a short sentence and the listing URL.
  Future<void> share() async {
    _report(
      await ref
          .read(shareServiceProvider)
          .shareText(
            '${SettingsStrings.shareMessage}${AppLinks.playStoreListing}',
          ),
    );
  }

  /// Composes feedback to the support address.
  Future<void> sendFeedback() async {
    _report(
      await ref.read(contactLauncherProvider).email(AppLinks.supportEmail),
    );
  }

  /// Composes a support message to the same address.
  Future<void> contactSupport() async {
    _report(
      await ref.read(contactLauncherProvider).email(AppLinks.supportEmail),
    );
  }

  /// Opens the help page.
  void help() => _emit(const SettingsOpenLink(AppLinks.help));

  /// Opens the privacy policy.
  void openPrivacy() => _emit(const SettingsOpenLink(AppLinks.privacy));

  /// Opens the terms of use.
  void openTerms() => _emit(const SettingsOpenLink(AppLinks.terms));

  /// Opens the system advertising-ID settings screen.
  Future<void> resetAdvertisingId() async {
    _report(await ref.read(storeActionsProvider).openAdvertisingSettings());
  }

  /// Opens the ad SDK's privacy options form.
  Future<void> showPrivacyOptions() async {
    final ContactLaunchResult result = await ref
        .read(adPrivacyServiceProvider)
        .showPrivacyOptions();
    _report(result);
  }

  /// Opens Flutter's license page.
  void showLicenses() => _emit(const SettingsShowLicenses());

  /// Pushes the design gallery. Debug builds only, guarded twice: the row is
  /// hidden without [debugToolsEnabledProvider] and this no-ops as well.
  void openGallery() {
    if (!ref.read(debugToolsEnabledProvider)) {
      return;
    }
    _emit(const SettingsOpenGallery());
  }

  // ---------------------------------------------------------------------------

  /// Reads the persisted value, applies [transform] and writes it back.
  ///
  /// Reading first (instead of using [state]) matters when two quick taps land
  /// before the settings stream has re-emitted: the second write would otherwise
  /// start from stale copy and undo the first.
  Future<void> _mutate(
    AppSettings Function(AppSettings settings) transform,
  ) async {
    final SettingsRepository repository = ref.read(settingsRepositoryProvider);
    final AppSettings current = await repository.watch().first;
    await repository.update(transform(current));
  }

  /// Standard launch-result snackbars: silence on success, a message otherwise.
  void _report(ContactLaunchResult result) {
    switch (result) {
      case ContactLaunchResult.launched:
        break;
      case ContactLaunchResult.unavailable:
        _emit(const SettingsMessage(CommonStrings.contactUnavailable));
      case ContactLaunchResult.failed:
        _emit(const SettingsMessage(CommonStrings.contactFailed));
    }
  }

  void _emit(SettingsUiEvent event) {
    final StreamController<SettingsUiEvent> bus = ref.read(
      _settingsEventBusProvider,
    );
    if (!bus.isClosed) {
      bus.add(event);
    }
  }
}

/// The Settings screen's one-shot event bus, owned by the provider graph.
final Provider<StreamController<SettingsUiEvent>> _settingsEventBusProvider =
    Provider<StreamController<SettingsUiEvent>>((Ref ref) {
      final StreamController<SettingsUiEvent> controller =
          StreamController<SettingsUiEvent>.broadcast();
      ref.onDispose(controller.close);
      return controller;
    });

/// The Settings controller; alive for the tab's lifetime.
final NotifierProvider<SettingsController, SettingsState>
settingsControllerProvider =
    NotifierProvider<SettingsController, SettingsState>(SettingsController.new);
