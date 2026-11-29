@Tags(<String>['golden'])
library;

import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/core/theme/theme_mode_provider.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/features/saved/saved_controller.dart';
import 'package:clienthunt/shared/widgets/lead_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pixel snapshots of Saved leads: loaded comfortable, loaded with the
/// selection bar, compact density, no saved leads and a filtered-empty list, in
/// light and dark, at 390 x 844.
///
/// Regenerate on the machine that will verify them:
///
///     flutter test --update-goldens --tags golden
void main() {
  setUpAll(_loadBundledFonts);

  const FakeAdConfig instantAds = FakeAdConfig(
    loadDelay: Duration.zero,
    showDelay: Duration.zero,
    useTestAdPage: false,
  );

  final DateTime now = DateTime(2026, 11, 26, 9);

  Future<void> pumpSaved(
    WidgetTester tester,
    ThemeMode mode, {
    int saved = 128,
    int lists = 4,
  }) async {
    appRouter.go(AppRoutes.search);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final DummyDataSet data = DummyData.build(now: now);
    final FakeLeadRepository repository = FakeLeadRepository(
      data: data,
      latency: Duration.zero,
      clock: () => now,
    );
    repository.replaceSaved(
      leads: DummyData.savedPreset(saved),
      lists: DummyData.listsPreset(lists),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeProvider.overrideWith(() => _FixedThemeMode(mode)),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(freeEntitlements),
          ),
          leadRepositoryProvider.overrideWithValue(repository),
          contactLauncherProvider.overrideWithValue(FakeContactLauncher()),
          adServiceProvider.overrideWithValue(
            FakeAdService(config: instantAds, navigatorKey: rootNavigatorKey),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    appRouter.go(AppRoutes.saved);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 200));
  }

  SavedController controllerOf(WidgetTester tester) {
    return ProviderScope.containerOf(
      tester.element(find.byType(LeadCard).first),
      listen: false,
    ).read(savedControllerProvider.notifier);
  }

  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Saved leads loaded, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpSaved(tester, mode);

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/saved_leads_loaded.${mode.name}.png'),
      );
    });

    testWidgets('Saved leads with a selection, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpSaved(tester, mode);
      await tester.longPress(find.byType(LeadCard).first);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/saved_leads_selected.${mode.name}.png'),
      );
    });

    testWidgets('Saved leads compact density, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpSaved(tester, mode);
      await tester.tap(find.byTooltip(SavedStrings.densityCompact));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/saved_leads_compact.${mode.name}.png'),
      );
    });

    testWidgets('Saved leads empty, ${mode.name}', (WidgetTester tester) async {
      await pumpSaved(tester, mode, saved: 0, lists: 0);

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/saved_leads_empty.${mode.name}.png'),
      );
    });

    testWidgets('Saved leads filtered empty, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpSaved(tester, mode);
      controllerOf(tester).setTags(<String>{'No such tag'});
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          'goldens/saved_leads_filtered_empty.${mode.name}.png',
        ),
      );
    });
  }
}

/// Forces a fixed theme mode for a golden.
class _FixedThemeMode extends ThemeModeNotifier {
  _FixedThemeMode(this.mode);

  final ThemeMode mode;

  @override
  ThemeMode build() => mode;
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
