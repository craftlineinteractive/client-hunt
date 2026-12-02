import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/models.dart';

/// The active [ThemeMode], derived from the settings store.
///
/// Settings edits the one `AppSettings.themeMode` value and this provider reads
/// it back, so the Settings segmented control and the app theme cannot disagree.
/// Defaults to [ThemeMode.system] until the first settings value arrives.
///
/// Write through `SettingsRepository.update(settings.copyWith(themeMode: …))`,
/// never through a second notifier.
final Provider<ThemeMode> themeModeProvider = Provider<ThemeMode>((Ref ref) {
  final AppSettings settings =
      ref.watch(settingsProvider).value ?? AppSettings.defaults;
  return settings.themeMode;
});
