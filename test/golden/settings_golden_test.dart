@Tags(<String>['golden'])
library;

import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/core/theme/theme_mode_provider.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pixel snapshots of Settings: Free, Pro, the default-sources sheet and the
/// clear-saved-leads dialog, in light and dark, at 390 x 844.
///
/// Regenerate with:
///
///     flutter test --update-goldens test/golden/settings_golden_test.dart
void main() {
  setUpAll(_loadBundledFonts);

  Future<void> pumpSettings(
    WidgetTester tester,
    ThemeMode mode, {
    bool isPro = false,
  }) async {
    appRouter.go(AppRoutes.search);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeProvider.overrideWithValue(mode),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(
              isPro ? proEntitlements : freeEntitlements,
            ),
          ),
          subscriptionStatusProvider.overrideWith(
            (Ref ref) => Stream<SubscriptionStatus>.value(
              isPro
                  ? SubscriptionStatus.pro(
                      plan: ProPlan.yearly,
                      renewsAt: DateTime(2027, 1, 12),
                    )
                  : const SubscriptionStatus.free(),
            ),
          ),
          settingsRepositoryProvider.overrideWithValue(
            FakeSettingsRepository(latency: Duration.zero),
          ),
          leadRepositoryProvider.overrideWithValue(
            FakeLeadRepository(latency: Duration.zero),
          ),
          searchHistoryRepositoryProvider.overrideWithValue(
            FakeSearchHistoryRepository(latency: Duration.zero),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    appRouter.go(AppRoutes.settings);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));
  }

  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Settings Free, ${mode.name}', (WidgetTester tester) async {
      await pumpSettings(tester, mode);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/settings_free.${mode.name}.png'),
      );
    });

    testWidgets('Settings Pro, ${mode.name}', (WidgetTester tester) async {
      await pumpSettings(tester, mode, isPro: true);
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/settings_pro.${mode.name}.png'),
      );
    });

    testWidgets('Default sources sheet, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, mode);
      await tester.tap(find.text(SettingsStrings.defaultSources));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/settings_sources_sheet.${mode.name}.png'),
      );
    });

    testWidgets('Clear saved leads dialog, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpSettings(tester, mode);
      await tester.scrollUntilVisible(
        find.text(SettingsStrings.clearSavedLeads),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(SettingsStrings.clearSavedLeads));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/settings_clear_dialog.${mode.name}.png'),
      );
    });
  }
}

/// Registers the bundled font families for the test renderer.
Future<void> _loadBundledFonts() async {
  Future<void> load(String family, String asset) async {
    final FontLoader loader = FontLoader(family)
      ..addFont(rootBundle.load(asset));
    await loader.load();
  }

  await load(
    'Plus Jakarta Sans',
    'assets/fonts/plus_jakarta_sans/PlusJakartaSans-Variable.ttf',
  );
  await load('Inter', 'assets/fonts/inter/Inter-Variable.ttf');
  await load(
    'JetBrains Mono',
    'assets/fonts/jetbrains_mono/JetBrainsMono-Variable.ttf',
  );
  await load('MaterialIcons', 'fonts/MaterialIcons-Regular.otf');
}
