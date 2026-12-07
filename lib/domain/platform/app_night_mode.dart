import 'package:flutter/material.dart';

/// Tells Android which night mode this app's resources should use.
///
/// The launch window is drawn by Android before Flutter runs, from the app's
/// resources. Without this, a user who picks Dark inside the app on a Light
/// system sees the white `LaunchTheme` for a moment.
///
/// Android 31 and later can scope the night mode to one app
/// (`UiModeManager.setApplicationNightMode`); the call persists, so the next
/// launch picks the matching `values-night` resources. On API 24 to 30 there is
/// no per-app switch: the launch window follows the system only, so a brief
/// light flash remains there and is documented in the README.
abstract interface class AppNightMode {
  /// Applies [mode]; failures are swallowed, the theme is not worth crashing.
  Future<void> apply(ThemeMode mode);
}

/// The night mode Android should use for a given [ThemeMode].
///
/// Kept pure so the mapping is unit-tested without a platform channel.
enum AndroidNightMode {
  /// Follow the system setting.
  system('system'),

  /// Force light resources.
  light('light'),

  /// Force night resources.
  dark('dark');

  const AndroidNightMode(this.wireName);

  /// The value sent over the channel.
  final String wireName;

  /// Maps the app's theme choice to Android's.
  static AndroidNightMode from(ThemeMode mode) => switch (mode) {
    ThemeMode.dark => AndroidNightMode.dark,
    ThemeMode.light => AndroidNightMode.light,
    ThemeMode.system => AndroidNightMode.system,
  };
}
