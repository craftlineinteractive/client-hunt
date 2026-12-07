import 'package:flutter/material.dart';

import '../../domain/platform/app_night_mode.dart';

/// Records the night mode the app asked Android for.
class FakeAppNightMode implements AppNightMode {
  final List<ThemeMode> applied = <ThemeMode>[];

  @override
  Future<void> apply(ThemeMode mode) async {
    applied.add(mode);
  }
}
