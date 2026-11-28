@Tags(<String>['golden'])
library;

import 'dart:async';

import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/core/theme/theme_mode_provider.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/shared/widgets/app_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pixel snapshots of Lead Detail: the loaded lead with full data, a long note,
/// the loading skeleton and the not-found state, in light and dark, at 390 x 844.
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
  final DummyDataSet data = DummyData.build(now: now);
  final Lead full = data.sampleLeads.firstWhere(
    (Lead lead) => lead.id == DummyData.sampleFullLeadId,
  );

  Future<void> pumpLead(
    WidgetTester tester,
    ThemeMode mode, {
    String id = DummyData.sampleFullLeadId,
    Lead? saved,
    Duration latency = Duration.zero,
    bool settle = true,
  }) async {
    appRouter.go(AppRoutes.search);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeProvider.overrideWith(() => _FixedThemeMode(mode)),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(freeEntitlements),
          ),
          leadRepositoryProvider.overrideWithValue(
            FakeLeadRepository(
              data: DummyDataSet(
                dentistResults: data.dentistResults,
                savedLeads: <Lead>[?saved],
                lists: const <LeadList>[],
                recentSearches: data.recentSearches,
                searchesRemainingToday: 3,
                sampleLeads: data.sampleLeads,
              ),
              latency: latency,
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

    unawaited(
      AppNavigator.goToLead(tester.element(find.byType(AppBottomNav)), id),
    );
    if (settle) {
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));
    } else {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Lead detail loaded, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpLead(tester, mode, saved: full);

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/lead_detail_loaded.${mode.name}.png'),
      );
    });

    testWidgets('Lead detail with a long note, ${mode.name}', (
      WidgetTester tester,
    ) async {
      final String note = List<String>.filled(
        40,
        'Called the owner about a monthly package.',
      ).join(' ');
      await pumpLead(
        tester,
        mode,
        saved: full.copyWith(note: note, isSaved: true, savedAt: now),
      );

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/lead_detail_long_note.${mode.name}.png'),
      );
    });

    testWidgets('Lead detail loading, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpLead(
        tester,
        mode,
        latency: const Duration(seconds: 5),
        settle: false,
      );

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/lead_detail_loading.${mode.name}.png'),
      );

      // Let the delayed repository answer so no timer is left pending.
      for (int index = 0; index < 8; index++) {
        await tester.pump(const Duration(seconds: 2));
      }
    });

    testWidgets('Lead detail not found, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpLead(tester, mode, id: 'lead-that-never-existed');

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/lead_detail_not_found.${mode.name}.png'),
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
