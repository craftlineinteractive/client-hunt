import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'app/app_startup.dart';
import 'app/providers.dart';
import 'core/legal/font_licenses.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerBundledFontLicenses();
  await SystemChrome.setPreferredOrientations(<DeviceOrientation>[
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Only the small pieces of state the first frame needs are read here, with a
  // hard timeout. The database is not opened: it stays lazy until first use.
  final AppStartup startup = await AppStartup.load();

  runApp(
    ProviderScope(
      overrides: [
        if (startup.store case final store?)
          preferencesStoreProvider.overrideWithValue(store),
        startupSettingsProvider.overrideWithValue(startup.settings),
        startupSubscriptionStatusProvider.overrideWithValue(
          startup.subscriptionStatus,
        ),
      ],
      child: const ClientHuntApp(),
    ),
  );
}
