@Tags(<String>['golden'])
library;

import 'dart:async';

import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/core/theme/theme_mode_provider.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/features/filters/filters_page.dart';
import 'package:clienthunt/shared/widgets/app_bottom_nav.dart';
import 'package:clienthunt/shared/widgets/toggle_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pixel snapshots of Filters: defaults, a heavily filtered draft and a Free
/// draft that was sanitized on open, in light and dark, at 390 x 844.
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

  Future<void> pumpFilters(
    WidgetTester tester,
    ThemeMode mode, {
    bool isPro = false,
    SearchFilters initial = SearchFilters.defaults,
    Set<LeadSource> sources = const <LeadSource>{LeadSource.maps},
  }) async {
    appRouter.go(AppRoutes.search);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final DateTime now = DateTime(2026, 11, 26, 9);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeProvider.overrideWith(() => _FixedThemeMode(mode)),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(
              isPro ? proEntitlements : freeEntitlements,
            ),
          ),
          leadRepositoryProvider.overrideWithValue(
            FakeLeadRepository(
              data: DummyData.build(now: now),
              latency: Duration.zero,
              clock: () => now,
            ),
          ),
          contactLauncherProvider.overrideWithValue(FakeContactLauncher()),
          adServiceProvider.overrideWithValue(
            FakeAdService(config: instantAds, navigatorKey: rootNavigatorKey),
          ),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    unawaited(
      AppNavigator.openFilters(
        tester.element(find.byType(AppBottomNav)),
        initial: initial,
        sources: sources,
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 200));
  }

  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Filters defaults, ${mode.name}', (WidgetTester tester) async {
      await pumpFilters(tester, mode);

      await expectLater(
        find.byType(FiltersPage),
        matchesGoldenFile('goldens/filters_default.${mode.name}.png'),
      );
    });

    testWidgets('Filters with many active, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpFilters(
        tester,
        mode,
        isPro: true,
        initial: SearchFilters.defaults.copyWith(
          hasEmail: false,
          hasWebsite: true,
          hasWhatsApp: true,
          minRating: 4,
          mustInclude: const <String>['dental'],
          radiusKm: 60,
          openStatus: OpenStatus.openNow,
        ),
      );
      // One extra edit so the golden shows a changed draft with Apply enabled.
      await tester.tap(
        find.descendant(
          of: find.widgetWithText(ToggleRow, FiltersStrings.hasEmail),
          matching: find.byType(Switch),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(FiltersPage),
        matchesGoldenFile('goldens/filters_active.${mode.name}.png'),
      );
    });

    testWidgets('Filters Free with a locked initial, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpFilters(
        tester,
        mode,
        initial: const SearchFilters(
          maxResults: 200,
          depth: SearchDepth.deep,
          noWebsite: true,
          minReviews: 100,
        ),
      );

      await expectLater(
        find.byType(FiltersPage),
        matchesGoldenFile('goldens/filters_free_locked.${mode.name}.png'),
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
