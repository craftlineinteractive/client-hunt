import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_icons.dart';
import 'package:clienthunt/core/constants/app_links.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/core/theme/app_theme.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/entitlements/pro_args.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/ad_service.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:clienthunt/features/pro/pro_page.dart';
import 'package:clienthunt/features/pro/pro_reviews.dart';
import 'package:clienthunt/shared/widgets/app_button.dart';
import 'package:clienthunt/shared/widgets/bottom_action_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records nothing and proves the paywall never asks for an ad.
class _RecordingAdService implements AdService {
  int calls = 0;

  @override
  bool get isInterstitialReady => false;

  @override
  bool get isRewardedReady => false;

  @override
  Future<void> preloadInterstitial() async => calls++;

  @override
  Future<void> preloadRewarded() async => calls++;

  @override
  Future<bool> showInterstitial() async {
    calls++;
    return false;
  }

  @override
  Future<RewardedResult> showRewarded() async {
    calls++;
    return const RewardUnavailable('test');
  }
}

/// A host that pushes the paywall once so a pop result can be captured.
class _Host extends StatefulWidget {
  const _Host({
    required this.args,
    required this.onResult,
    this.isDark = false,
  });

  final ProArgs args;
  final ValueChanged<bool?> onResult;
  final bool isDark;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final bool? result = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (BuildContext context) => ProPage(args: widget.args),
        ),
      );
      widget.onResult(result);
    });
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('host'));
}

void main() {
  final DateTime now = DateTime(2026, 12, 1, 10);

  FakeSubscriptionRepository fake({
    FakeOffersOutcome offers = FakeOffersOutcome.success,
    FakePurchaseOutcome purchase = FakePurchaseOutcome.success,
    FakeRestoreOutcome restore = FakeRestoreOutcome.nothing,
    Duration latency = Duration.zero,
    SubscriptionStatus? status,
  }) {
    return FakeSubscriptionRepository(
      offersOutcome: offers,
      purchaseOutcome: purchase,
      restoreOutcome: restore,
      initialStatus: status,
      latency: latency,
      slowLatency: Duration.zero,
      clock: () => now,
    );
  }

  Future<ProviderContainer> pumpPro(
    WidgetTester tester, {
    ProArgs args = const ProArgs(),
    FakeSubscriptionRepository? repository,
    FakeContactLauncher? launcher,
    bool showReviews = false,
    Size size = const Size(390, 2000),
    double textScale = 1,
    bool isDark = false,
    ValueChanged<bool?>? onResult,
    _RecordingAdService? ads,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          subscriptionRepositoryProvider.overrideWithValue(
            repository ?? fake(),
          ),
          contactLauncherProvider.overrideWithValue(
            launcher ?? FakeContactLauncher(),
          ),
          showSampleProReviewsProvider.overrideWithValue(showReviews),
          if (ads != null) adServiceProvider.overrideWithValue(ads),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          home: _Host(
            args: args,
            isDark: isDark,
            onResult: onResult ?? (bool? _) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(
      tester.element(find.byType(ProPage)),
      listen: false,
    );
  }

  group('plan picker', () {
    testWidgets('shows the derived labels and the default yearly billing', (
      WidgetTester tester,
    ) async {
      await pumpPro(tester);

      expect(find.text(ProStrings.title), findsWidgets);
      expect(find.text('₹2,999 / year'), findsOneWidget);
      expect(find.text('₹299 / month'), findsOneWidget);
      expect(find.text('₹99 / week'), findsOneWidget);
      expect(find.text('Save 16%'), findsOneWidget);
      expect(find.text('About ₹250 / month'), findsOneWidget);
      expect(find.text('₹2,999 billed yearly'), findsOneWidget);
      expect(find.text(ProStrings.continueLabel), findsOneWidget);
    });

    testWidgets('choosing a plan updates the bottom billing line', (
      WidgetTester tester,
    ) async {
      await pumpPro(tester);

      await tester.tap(find.text('Weekly'));
      await tester.pumpAndSettle();

      expect(find.text('₹99 billed weekly'), findsOneWidget);
      expect(find.text(ProStrings.continueLabel), findsOneWidget);
    });

    testWidgets('a reason puts its benefit first and weight, not color', (
      WidgetTester tester,
    ) async {
      await pumpPro(
        tester,
        args: const ProArgs(reason: LockReason.savedLeadLimitReached),
      );

      final Finder saved = find.text(ProStrings.benefitSavedUnlimited);
      final Finder social = find.text(
        'Search Instagram, LinkedIn, Facebook and X',
      );
      expect(saved, findsOneWidget);
      expect(social, findsOneWidget);
      expect(
        tester.getTopLeft(saved).dy,
        lessThan(tester.getTopLeft(social).dy),
      );
      expect(find.text(ProStrings.reasonSavedLimit), findsOneWidget);
    });

    testWidgets('the comparison has generated values and no stale claims', (
      WidgetTester tester,
    ) async {
      await pumpPro(tester);

      expect(find.text(ProStrings.comparisonTitle), findsOneWidget);
      expect(find.text('Priority support'), findsNothing);
      expect(find.textContaining('Export to CSV'), findsNothing);
      expect(find.text('50'), findsWidgets);
      expect(find.text('200'), findsOneWidget);
      expect(find.text(ProStrings.comparisonUnlimited), findsWidgets);
    });

    testWidgets('the legal lines name the selected price and period', (
      WidgetTester tester,
    ) async {
      await pumpPro(tester);

      expect(
        find.text(ProStrings.legalBilling('₹2,999', 'yearly')),
        findsOneWidget,
      );
      expect(find.text(ProStrings.legalCancel), findsOneWidget);
      expect(find.text(ProStrings.terms), findsOneWidget);
      expect(find.text(ProStrings.privacyPolicy), findsOneWidget);
      expect(find.text(ProStrings.restorePurchases), findsOneWidget);
    });
  });

  group('states', () {
    testWidgets('offers failure offers Retry and disables Continue', (
      WidgetTester tester,
    ) async {
      final FakeSubscriptionRepository repository = fake(
        offers: FakeOffersOutcome.fail,
      );
      await pumpPro(tester, repository: repository);

      expect(find.text(ProStrings.offersUnavailable), findsWidgets);
      expect(find.text(CommonStrings.retry), findsOneWidget);
      // The bar has no price line while offers are missing.
      final BottomActionBar bar = tester.widget<BottomActionBar>(
        find.byType(BottomActionBar),
      );
      expect(bar.caption, isNull);
      expect(
        tester
            .widget<AppButton>(
              find.widgetWithText(AppButton, ProStrings.continueLabel),
            )
            .onPressed,
        isNull,
      );

      repository.setOffersOutcome(FakeOffersOutcome.success);
      await tester.tap(find.text(CommonStrings.retry));
      await tester.pumpAndSettle();
      expect(find.text('Save 16%'), findsOneWidget);
    });

    testWidgets('processing disables the picker and the close button', (
      WidgetTester tester,
    ) async {
      final FakeSubscriptionRepository repository = fake(
        latency: const Duration(milliseconds: 120),
      );
      await pumpPro(tester, repository: repository);

      await tester.tap(find.text(ProStrings.continueLabel));
      await tester.pump(const Duration(milliseconds: 10));

      expect(find.text(ProStrings.processing), findsOneWidget);
      final IconButton close = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, AppIcons.close),
      );
      expect(close.onPressed, isNull);

      // A plan tap is ignored while the charge is in flight.
      await tester.tap(find.text('Monthly'));
      await tester.pump();
      expect(find.text('₹2,999 billed yearly'), findsOneWidget);

      await tester.pumpAndSettle();
    });

    testWidgets('pending says so and does not grant Pro', (
      WidgetTester tester,
    ) async {
      final FakeSubscriptionRepository repository = fake(
        purchase: FakePurchaseOutcome.pending,
      );
      await pumpPro(tester, repository: repository);

      await tester.tap(find.text(ProStrings.continueLabel));
      await tester.pumpAndSettle();

      expect(find.text(ProStrings.pendingNote), findsOneWidget);
      expect(find.text(ProStrings.successTitle), findsNothing);
      final AppButton button = tester.widget<AppButton>(find.byType(AppButton));
      expect(button.onPressed, isNull);
    });

    testWidgets('success shows the plan and Done pops true', (
      WidgetTester tester,
    ) async {
      bool? popped;
      await pumpPro(tester, onResult: (bool? result) => popped = result);

      await tester.tap(find.text(ProStrings.continueLabel));
      await tester.pumpAndSettle();

      expect(find.text(ProStrings.successTitle), findsOneWidget);
      expect(find.text(ProStrings.planYearly), findsOneWidget);
      expect(find.textContaining(ProStrings.renewedOnPrefix), findsOneWidget);

      await tester.tap(find.byKey(const Key('pro-done')));
      await tester.pumpAndSettle();
      expect(popped, isTrue);
    });

    testWidgets('already Pro shows the plan, end date and Manage', (
      WidgetTester tester,
    ) async {
      final FakeContactLauncher launcher = FakeContactLauncher();
      await pumpPro(
        tester,
        launcher: launcher,
        repository: fake(
          status: SubscriptionStatus.pro(
            plan: ProPlan.weekly,
            renewsAt: DateTime(2026, 12, 8),
            autoRenewing: false,
          ),
        ),
      );

      expect(find.text(ProStrings.successTitle), findsOneWidget);
      expect(find.text(ProStrings.planWeekly), findsOneWidget);
      expect(find.textContaining(ProStrings.endsOnPrefix), findsOneWidget);
      expect(find.text('Save 16%'), findsNothing);

      await tester.tap(find.byKey(const Key('pro-manage')));
      await tester.pumpAndSettle();
      expect(launcher.lastCall?.value, AppLinks.playSubscriptions);
    });

    testWidgets('restore found shows success; nothing explains', (
      WidgetTester tester,
    ) async {
      await pumpPro(
        tester,
        repository: fake(restore: FakeRestoreOutcome.found),
      );

      await tester.tap(find.text(ProStrings.restore));
      await tester.pumpAndSettle();
      expect(find.text(ProStrings.successTitle), findsOneWidget);

      await pumpPro(tester);
      await tester.tap(find.text(ProStrings.restore));
      await tester.pumpAndSettle();
      expect(find.text(ProStrings.restoredNothing), findsOneWidget);
    });
  });

  group('reviews and safety', () {
    testWidgets('sample reviews are absent when the flag is false', (
      WidgetTester tester,
    ) async {
      await pumpPro(tester);
      expect(find.text(ProStrings.whatUsersSay), findsNothing);
      expect(find.text(kSampleProRating), findsNothing);
      expect(find.text(ProStrings.sampleReviewsCaption), findsNothing);
    });

    testWidgets('sample reviews show the caption when the flag is true', (
      WidgetTester tester,
    ) async {
      await pumpPro(tester, showReviews: true);
      expect(find.text(ProStrings.whatUsersSay), findsOneWidget);
      expect(find.text(kSampleProRating), findsOneWidget);
      expect(find.text(ProStrings.sampleReviewsCaption), findsOneWidget);
    });

    testWidgets('no ad is requested when the paywall closes', (
      WidgetTester tester,
    ) async {
      final _RecordingAdService ads = _RecordingAdService();
      bool? popped;
      await pumpPro(
        tester,
        ads: ads,
        onResult: (bool? result) => popped = result,
      );

      await tester.tap(find.byTooltip(CommonStrings.closeTooltip));
      await tester.pumpAndSettle();

      expect(popped, isFalse);
      expect(ads.calls, 0);
    });

    testWidgets('nothing overflows at 320–411 dp and 1.3 text', (
      WidgetTester tester,
    ) async {
      for (final double width in <double>[320, 360, 390, 411]) {
        await pumpPro(
          tester,
          size: Size(width, 844),
          textScale: 1.3,
          showReviews: true,
          args: const ProArgs(reason: LockReason.sourceRequiresPro),
        );
        expect(
          tester.takeException(),
          isNull,
          reason: 'width $width overflowed',
        );
      }
    });

    testWidgets('the dark theme renders the same sections', (
      WidgetTester tester,
    ) async {
      await pumpPro(tester, isDark: true, showReviews: true);
      expect(find.text('Save 16%'), findsOneWidget);
      expect(find.text(ProStrings.comparisonTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
