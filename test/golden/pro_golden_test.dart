@Tags(<String>['golden'])
library;

import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/theme/app_theme.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:clienthunt/features/pro/pro_page.dart';
import 'package:clienthunt/features/pro/pro_reviews.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pixel snapshots of the Go Pro paywall: ready, Weekly, offers failed,
/// success, already Pro and the sample reviews, in light and dark at 390 x 844.
///
/// Regenerate on the machine that will verify them:
///
///     flutter test --update-goldens --tags golden
void main() {
  setUpAll(_loadBundledFonts);

  final DateTime now = DateTime(2026, 12, 1, 10);

  FakeSubscriptionRepository fake({
    FakeOffersOutcome offers = FakeOffersOutcome.success,
    SubscriptionStatus? status,
  }) {
    return FakeSubscriptionRepository(
      offersOutcome: offers,
      initialStatus: status,
      latency: Duration.zero,
      clock: () => now,
    );
  }

  Future<void> pumpPro(
    WidgetTester tester,
    ThemeMode mode, {
    FakeSubscriptionRepository? repository,
    bool showReviews = false,
    bool weekly = false,
    bool purchase = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionRepositoryProvider.overrideWithValue(
            repository ?? fake(),
          ),
          contactLauncherProvider.overrideWithValue(FakeContactLauncher()),
          showSampleProReviewsProvider.overrideWithValue(showReviews),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: mode,
          home: const ProPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    if (weekly) {
      await tester.tap(find.text(ProStrings.planWeekly));
      await tester.pumpAndSettle();
    }
    if (purchase) {
      await tester.tap(find.text(ProStrings.continueLabel));
      await tester.pumpAndSettle();
    }
    if (showReviews) {
      await tester.scrollUntilVisible(
        find.text(ProStrings.whatUsersSay),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
    }
  }

  for (final ThemeMode mode in <ThemeMode>[ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Pro ready, ${mode.name}', (WidgetTester tester) async {
      await pumpPro(tester, mode);
      await expectLater(
        find.byType(ProPage),
        matchesGoldenFile('goldens/pro_ready.${mode.name}.png'),
      );
    });

    testWidgets('Pro with Weekly chosen, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpPro(tester, mode, weekly: true);
      await expectLater(
        find.byType(ProPage),
        matchesGoldenFile('goldens/pro_weekly.${mode.name}.png'),
      );
    });

    testWidgets('Pro offers failed, ${mode.name}', (WidgetTester tester) async {
      await pumpPro(
        tester,
        mode,
        repository: fake(offers: FakeOffersOutcome.fail),
      );
      await expectLater(
        find.byType(ProPage),
        matchesGoldenFile('goldens/pro_failed.${mode.name}.png'),
      );
    });

    testWidgets('Pro success, ${mode.name}', (WidgetTester tester) async {
      await pumpPro(tester, mode, purchase: true);
      await expectLater(
        find.byType(ProPage),
        matchesGoldenFile('goldens/pro_success.${mode.name}.png'),
      );
    });

    testWidgets('Already Pro, ${mode.name}', (WidgetTester tester) async {
      await pumpPro(
        tester,
        mode,
        repository: fake(
          status: SubscriptionStatus.pro(
            plan: ProPlan.yearly,
            renewsAt: DateTime(2026, 12, 30),
          ),
        ),
      );
      await expectLater(
        find.byType(ProPage),
        matchesGoldenFile('goldens/pro_already.${mode.name}.png'),
      );
    });

    testWidgets('Pro sample reviews, ${mode.name}', (
      WidgetTester tester,
    ) async {
      await pumpPro(tester, mode, showReviews: true);
      await expectLater(
        find.byType(ProPage),
        matchesGoldenFile('goldens/pro_reviews.${mode.name}.png'),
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
