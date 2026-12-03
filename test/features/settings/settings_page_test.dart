import 'package:clienthunt/app.dart';
import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_links.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/legal/font_licenses.dart';
import 'package:clienthunt/core/router/app_router.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:clienthunt/features/home/home_controller.dart';
import 'package:clienthunt/features/home/home_state.dart';
import 'package:clienthunt/features/pro/pro_page.dart';
import 'package:clienthunt/features/settings/settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    appRouter.go(AppRoutes.settings);
  });

  Future<FakeSettingsRepository> pumpSettings(
    WidgetTester tester, {
    bool isPro = false,
    FakeLeadRepository? leads,
    FakeSearchHistoryRepository? history,
    FakeSettingsRepository? settings,
    FakeContactLauncher? launcher,
    FakeShareService? share,
    FakeStoreActions? stores,
    bool? debugTools,
    bool privacyRequired = false,
    Size size = const Size(390, 1400),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final FakeSettingsRepository settingsRepo =
        settings ?? FakeSettingsRepository(latency: Duration.zero);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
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
          settingsRepositoryProvider.overrideWithValue(settingsRepo),
          leadRepositoryProvider.overrideWithValue(
            leads ?? FakeLeadRepository(latency: Duration.zero),
          ),
          searchHistoryRepositoryProvider.overrideWithValue(
            history ?? FakeSearchHistoryRepository(latency: Duration.zero),
          ),
          if (launcher != null)
            contactLauncherProvider.overrideWithValue(launcher),
          if (share != null) shareServiceProvider.overrideWithValue(share),
          if (stores != null) storeActionsProvider.overrideWithValue(stores),
          adPrivacyServiceProvider.overrideWithValue(
            FakeAdPrivacyService(privacyOptionsRequired: privacyRequired),
          ),
          if (debugTools != null)
            debugToolsEnabledProvider.overrideWithValue(debugTools),
        ],
        child: const ClientHuntApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    appRouter.go(AppRoutes.settings);
    await tester.pumpAndSettle();
    return settingsRepo;
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      220,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Free shows every group with the Pro upsell and no Manage', (
    WidgetTester tester,
  ) async {
    await pumpSettings(tester);

    expect(find.byType(SettingsPage), findsOneWidget);
    expect(find.text(SettingsStrings.proCardTitle), findsOneWidget);
    expect(find.text(SettingsStrings.proCardBody), findsOneWidget);
    expect(find.text(SettingsStrings.manageSubscription), findsNothing);
    expect(find.text(SettingsStrings.appearance), findsOneWidget);
    expect(find.text(SettingsStrings.searchDefaults), findsOneWidget);

    await scrollTo(tester, find.text(SettingsStrings.dataStorage));
    expect(find.text(SettingsStrings.storageUsed), findsOneWidget);
    expect(find.text(SettingsStrings.exportAllSaved), findsOneWidget);
    expect(find.text(SettingsStrings.clearSearchHistory), findsOneWidget);
    expect(find.text(SettingsStrings.clearSavedLeads), findsOneWidget);
    expect(find.text(SettingsStrings.resetSettings), findsOneWidget);
    expect(find.text(SettingsStrings.storedOnDeviceCaption), findsOneWidget);

    await scrollTo(tester, find.text(SettingsStrings.privacyAds));
    expect(find.text(SettingsStrings.adPersonalization), findsOneWidget);
    expect(find.text(SettingsStrings.resetAdId), findsOneWidget);

    await scrollTo(tester, find.text(SettingsStrings.support));
    expect(find.text(SettingsStrings.rateApp), findsOneWidget);
    expect(find.text(SettingsStrings.shareApp), findsOneWidget);
    expect(find.text(SettingsStrings.sendFeedback), findsOneWidget);
    expect(find.text(SettingsStrings.contactSupport), findsOneWidget);
    expect(find.text(SettingsStrings.helpFaq), findsOneWidget);

    await scrollTo(tester, find.text(SettingsStrings.aboutLegal));
    expect(find.text(SettingsStrings.privacyPolicy), findsOneWidget);
    expect(find.text(SettingsStrings.termsOfUse), findsOneWidget);
    expect(find.text(SettingsStrings.licenses), findsOneWidget);
    expect(find.text(AppStrings.version), findsOneWidget);
    await scrollTo(tester, find.text(AppStrings.madeBy));
  });

  testWidgets('Pro shows the plan, renewal date and Manage; hides ads group', (
    WidgetTester tester,
  ) async {
    await pumpSettings(tester, isPro: true);

    expect(find.text(SettingsStrings.manageSubscription), findsOneWidget);
    expect(find.textContaining('Renews on'), findsOneWidget);
    expect(find.text(SettingsStrings.proCardBody), findsNothing);
    expect(find.text(SettingsStrings.privacyAds), findsNothing);
  });

  testWidgets('the debug tools row follows the injectable flag', (
    WidgetTester tester,
  ) async {
    await pumpSettings(tester, debugTools: false);
    await scrollTo(tester, find.text(AppStrings.madeBy));
    expect(find.text(SettingsStrings.developerTools), findsNothing);

    await pumpSettings(tester, debugTools: true);
    await scrollTo(tester, find.text(SettingsStrings.developerTools));
    expect(find.text(SettingsStrings.designGallery), findsOneWidget);
  });

  testWidgets('Free taps a locked default source into the paywall', (
    WidgetTester tester,
  ) async {
    await pumpSettings(tester);

    await tester.tap(find.text(SettingsStrings.defaultSources));
    await tester.pumpAndSettle();
    expect(find.text(LeadSource.instagram.displayName), findsOneWidget);

    await tester.tap(find.text(LeadSource.instagram.displayName));
    await tester.pumpAndSettle();
    expect(find.byType(ProPage), findsOneWidget);
  });

  testWidgets('Pro picks 100 results and Home keeps a zero badge', (
    WidgetTester tester,
  ) async {
    final FakeSettingsRepository settings = await pumpSettings(
      tester,
      isPro: true,
    );
    await tester.tap(find.text(SettingsStrings.maxResults));
    await tester.pumpAndSettle();
    await tester.tap(find.text('100'));
    await tester.pumpAndSettle();

    expect(settings.value.maxResults, 100);
    expect(find.text('100'), findsOneWidget);

    appRouter.go(AppRoutes.search);
    await tester.pumpAndSettle();
    // Home preloads the rewarded ad; let the fake finish so no timer leaks.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(HomeStrings.question), findsOneWidget);
    final HomeState home = ProviderScope.containerOf(
      tester.element(find.text(HomeStrings.question)),
      listen: false,
    ).read(homeControllerProvider);
    expect(home.filters.maxResults, 100);
    expect(home.activeFilterCount, 0);
  });

  testWidgets('clear history and clear saved use the exact copy and counts', (
    WidgetTester tester,
  ) async {
    await pumpSettings(tester);

    await scrollTo(tester, find.text(SettingsStrings.clearSearchHistory));
    await tester.tap(find.text(SettingsStrings.clearSearchHistory));
    await tester.pumpAndSettle();
    expect(find.text(SettingsStrings.clearHistoryTitle), findsOneWidget);
    expect(find.text(SettingsStrings.clearHistoryBody), findsOneWidget);
    await tester.tap(find.text(CommonStrings.cancel));
    await tester.pumpAndSettle();

    await tester.tap(find.text(SettingsStrings.clearSavedLeads));
    await tester.pumpAndSettle();
    expect(find.text(SettingsStrings.clearSavedTitle(128)), findsOneWidget);
    expect(find.text(SettingsStrings.clearSavedBody), findsOneWidget);
    await tester.tap(find.text(SettingsStrings.clearSavedConfirm));
    await tester.pumpAndSettle();

    expect(find.text(SettingsStrings.leadsClearedToast(128)), findsOneWidget);
  });

  testWidgets('reset restores the defaults and only the defaults', (
    WidgetTester tester,
  ) async {
    final FakeSettingsRepository settings = await pumpSettings(
      tester,
      settings: FakeSettingsRepository(
        initial: const AppSettings(themeMode: ThemeMode.dark, maxResults: 100),
        latency: Duration.zero,
      ),
    );
    await scrollTo(tester, find.text(SettingsStrings.resetSettings));
    await tester.tap(find.text(SettingsStrings.resetSettings));
    await tester.pumpAndSettle();
    expect(find.text(SettingsStrings.resetTitle), findsOneWidget);
    expect(find.text(SettingsStrings.resetBody), findsOneWidget);
    await tester.tap(find.text(SettingsStrings.resetConfirm));
    await tester.pumpAndSettle();

    expect(settings.value, AppSettings.defaults);
    expect(find.text(SettingsStrings.settingsResetToast), findsOneWidget);
  });

  testWidgets('the privacy options row follows the service requirement', (
    WidgetTester tester,
  ) async {
    await pumpSettings(tester);
    await scrollTo(tester, find.text(SettingsStrings.privacyAds));
    expect(find.text(SettingsStrings.privacyChoices), findsNothing);

    await pumpSettings(tester, privacyRequired: true);
    await scrollTo(tester, find.text(SettingsStrings.privacyChoices));
    expect(find.text(SettingsStrings.privacyChoices), findsOneWidget);
  });

  testWidgets('open source licenses opens the page with the bundled fonts', (
    WidgetTester tester,
  ) async {
    registerBundledFontLicenses();
    await pumpSettings(tester);
    await scrollTo(tester, find.text(SettingsStrings.licenses));
    await tester.tap(find.text(SettingsStrings.licenses));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Plus Jakarta Sans'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Plus Jakarta Sans'), findsOneWidget);
  });

  testWidgets('support and legal rows reach their services', (
    WidgetTester tester,
  ) async {
    final FakeStoreActions stores = FakeStoreActions();
    final FakeContactLauncher launcher = FakeContactLauncher();
    final FakeShareService share = FakeShareService();
    await pumpSettings(
      tester,
      stores: stores,
      launcher: launcher,
      share: share,
    );

    await scrollTo(tester, find.text(SettingsStrings.rateApp));
    await tester.tap(find.text(SettingsStrings.rateApp));
    await tester.pumpAndSettle();
    await tester.tap(find.text(SettingsStrings.shareApp));
    await tester.pumpAndSettle();
    await tester.tap(find.text(SettingsStrings.sendFeedback));
    await tester.pumpAndSettle();
    await tester.tap(find.text(SettingsStrings.contactSupport));
    await tester.pumpAndSettle();
    await tester.tap(find.text(SettingsStrings.helpFaq));
    await tester.pumpAndSettle();

    expect(stores.rateCalls, 1);
    expect(share.shared, hasLength(1));
    expect(launcher.calls.length, 3); // feedback, support, help

    await scrollTo(tester, find.text(SettingsStrings.privacyPolicy));
    await tester.tap(find.text(SettingsStrings.privacyPolicy));
    await tester.pumpAndSettle();
    await tester.tap(find.text(SettingsStrings.termsOfUse));
    await tester.pumpAndSettle();
    expect(launcher.calls.length, 5);
  });

  testWidgets('nothing overflows at 320, 360, 390 and 411 dp in dark mode', (
    WidgetTester tester,
  ) async {
    for (final double width in <double>[320, 360, 390, 411]) {
      await pumpSettings(
        tester,
        isPro: true,
        size: Size(width, 900),
        textScale: 1.3,
        settings: FakeSettingsRepository(
          initial: const AppSettings(themeMode: ThemeMode.dark),
          latency: Duration.zero,
        ),
      );
      expect(tester.takeException(), isNull, reason: 'width $width');
      await scrollTo(tester, find.text(AppStrings.madeBy));
      expect(tester.takeException(), isNull, reason: 'width $width bottom');
    }
  });

  group('Pro card and support row layout', () {
    for (final double width in <double>[320, 360, 390, 411]) {
      for (final double scale in <double>[1, 1.3]) {
        testWidgets('Go Pro card at $width dp and $scale text closes up', (
          WidgetTester tester,
        ) async {
          await pumpSettings(
            tester,
            size: Size(width, 1400),
            textScale: scale,
          );

          expect(tester.takeException(), isNull);
          final Rect title = tester.getRect(
            find.text(SettingsStrings.proCardTitle),
          );
          final Rect body = tester.getRect(
            find.text(SettingsStrings.proCardBody),
          );
          final Rect action = tester.getRect(find.text('Go Pro'));

          // Narrower than 340 dp or above 1.15 text: the pill moves under the
          // copy, which then uses the card's full width. Otherwise it stays on
          // the same line, to the right of the text.
          final bool stacked = width - 32 < 340 || scale > 1.15;
          if (stacked) {
            expect(
              action.top,
              greaterThanOrEqualTo(body.bottom),
              reason: 'width $width scale $scale',
            );
            expect(title.left, lessThan(action.left));
          } else {
            expect(
              action.left,
              greaterThan(title.left),
              reason: 'width $width scale $scale',
            );
            expect(action.top, lessThan(body.bottom));
          }
        });
      }
    }

    testWidgets(
      'the support address drops below its label at 320 dp and 1.3 text',
      (WidgetTester tester) async {
        await pumpSettings(
          tester,
          size: const Size(320, 1600),
          textScale: 1.3,
        );
        await scrollTo(tester, find.text(AppLinks.supportEmail));

        final Rect label = tester.getRect(
          find.text(SettingsStrings.contactSupport),
        );
        final Rect value = tester.getRect(find.text(AppLinks.supportEmail));

        expect(value.top, greaterThanOrEqualTo(label.bottom));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
