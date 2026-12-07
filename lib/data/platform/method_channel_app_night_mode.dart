import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/platform/app_night_mode.dart';

/// Applies the app theme to Android's per-app night mode over a channel.
///
/// The Kotlin side is a few lines in [MainActivity]; below Android 12 it does
/// nothing, because the platform has no per-app switch there.
class MethodChannelAppNightMode implements AppNightMode {
  const MethodChannelAppNightMode({this.channel = _defaultChannel});

  static const MethodChannel _defaultChannel = MethodChannel(
    'clienthunt/app_night_mode',
  );

  final MethodChannel channel;

  @override
  Future<void> apply(ThemeMode mode) async {
    try {
      await channel.invokeMethod<void>(
        'apply',
        AndroidNightMode.from(mode).wireName,
      );
    } on MissingPluginException {
      // Tests and non-Android hosts: nothing to apply. Deliberately silent;
      // every widget test would otherwise log this once per frame.
    } catch (error) {
      debugPrint('[night] could not apply the app night mode: $error');
    }
  }
}
