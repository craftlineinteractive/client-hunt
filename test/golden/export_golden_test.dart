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
import 'package:clienthunt/domain/repositories/lead_search_engine.dart';
import 'package:clienthunt/features/export/export_page.dart';
import 'package:clienthunt/features/results/lead_session.dart';
import 'package:clienthunt/shared/widgets/app_bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pixel snapshots of Export: defaults, a selection, VCF, an unresolved pool and
/// an export in progress, in light and dark, at 390 x 844.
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

  final DateTime now = DateTime(2026, 11, 29, 9);

  Future<void> pumpExport(
    WidgetTester tester,
    ThemeMode mode, {
    int selectedCount = 0,
    FakeExportService? service,
    ExportArgs? args,
    bool tapExport = false,
    bool tapVcf = false,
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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          themeModeProvider.overrideWith(() => _FixedThemeMode(mode)),
          entitlementsProvider.overrideWith(
            (Ref ref) => Stream<Entitlements>.value(freeEntitlements),
          ),
          leadRepositoryProvider.overrideWithValue(repository),
          exportServiceProvider.overrideWithValue(
            service ?? const FakeExportService(latency: Duration.zero),
          ),
          exportClockProvider.overrideWithValue(() => now),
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

    final ProviderContainer container = ProviderScope.containerOf(
      tester.element(find.byType(AppBottomNav)),
      listen: false,
    );
    container
        .read(leadSessionProvider.notifier)
        .set(
          LeadSession(
            request: const SearchRequest(
              id: 'export-golden',
              query: SearchQuery(
                niches: <String>['Dentists'],
                locations: <String>['Ahmedabad'],
              ),
            ),
            leads: data.dentistResults,
            status: LeadSessionStatus.completed,
          ),
        );

    final ExportArgs resolvedArgs =
        args ??
        ExportArgs(
          title: 'Dentists in Ahmedabad',
          leadIds: <String>[
            for (final Lead lead in data.dentistResults) lead.id,
          ],
          selectedIds: <String>[
            for (final Lead lead in data.dentistResults.take(selectedCount))
              lead.id,
          ],
          resultCount: 42,
          withEmail: 31,
          withPhone: 40,
        );

    unawaited(
      AppNavigator.openExport(
        tester.element(find.byType(AppBottomNav)),
        args: resolvedArgs,
      ),
    );
    await tester.pumpAndSettle();

    if (tapVcf) {
      await tester.tap(find.text('VCF'));
      await tester.pumpAndSettle();
    }
    if (tapExport) {
      await tester.tap(find.text(ExportStrings.exportLabel('CSV')));
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Export defaults, ${mode.name}', (WidgetTester tester) async {
      await pumpExport(tester, mode);

      await expectLater(
        find.byType(ExportPage),
        matchesGoldenFile('goldens/export_default.${mode.name}.png'),
      );
    });

    testWidgets('Export with a selection, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpExport(tester, mode, selectedCount: 5);

      await expectLater(
        find.byType(ExportPage),
        matchesGoldenFile('goldens/export_selection.${mode.name}.png'),
      );
    });

    testWidgets('Export as VCF, ${mode.name}', (WidgetTester tester) async {
      await pumpExport(tester, mode, tapVcf: true);

      await expectLater(
        find.byType(ExportPage),
        matchesGoldenFile('goldens/export_vcf.${mode.name}.png'),
      );
    });

    testWidgets('Export with an unresolved pool, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpExport(
        tester,
        mode,
        args: const ExportArgs(
          title: 'Cold start',
          leadIds: <String>['missing-1', 'missing-2'],
        ),
      );

      await expectLater(
        find.byType(ExportPage),
        matchesGoldenFile('goldens/export_empty.${mode.name}.png'),
      );
    });

    testWidgets('Export in progress, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpExport(
        tester,
        mode,
        service: const FakeExportService(latency: Duration(milliseconds: 500)),
        tapExport: true,
      );

      await expectLater(
        find.byType(ExportPage),
        matchesGoldenFile('goldens/export_exporting.${mode.name}.png'),
      );

      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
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
