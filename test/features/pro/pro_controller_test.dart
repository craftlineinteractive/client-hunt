import 'dart:async';

import 'package:clienthunt/app/providers.dart';
import 'package:clienthunt/core/constants/app_strings.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/entitlements/pro_args.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/subscription/subscription_status.dart';
import 'package:clienthunt/features/pro/pro_controller.dart';
import 'package:clienthunt/features/pro/pro_preferences.dart';
import 'package:clienthunt/features/pro/pro_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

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

  ProviderContainer containerWith(FakeSubscriptionRepository repository) {
    final ProviderContainer container = ProviderContainer(
      overrides: [subscriptionRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<({ProController controller, ProState state, List<ProUiEvent> events})>
  open(ProviderContainer container, {ProArgs args = const ProArgs()}) async {
    final provider = proControllerProvider(args);
    container.listen<ProState>(provider, (ProState? _, ProState _) {});
    final List<ProUiEvent> events = <ProUiEvent>[];
    final StreamSubscription<ProUiEvent> sub = container
        .read(provider.notifier)
        .events
        .listen(events.add);
    addTearDown(sub.cancel);
    for (int attempt = 0; attempt < 50; attempt++) {
      if (container.read(provider).phase != ProPhase.loadingOffers) {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
    return (
      controller: container.read(provider.notifier),
      state: container.read(provider),
      events: events,
    );
  }

  test('offers load into ready with the yearly plan selected', () async {
    final ProviderContainer container = containerWith(fake());
    final result = await open(
      container,
      args: const ProArgs(reason: LockReason.sourceRequiresPro),
    );

    expect(result.state.phase, ProPhase.ready);
    expect(result.state.offers, hasLength(3));
    expect(result.state.selectedOffer?.period, BillingPeriod.yearly);
    expect(result.state.savingsPercent, 16);
    expect(result.state.yearlyPerMonth, 250);
    expect(result.state.pitch.subtitle, ProStrings.reasonSocialSources);
    expect(result.state.orderedBenefits.first.id.name, 'socialSources');
  });

  test('a failed offers load retries into ready', () async {
    final FakeSubscriptionRepository repository = fake(
      offers: FakeOffersOutcome.fail,
    );
    final ProviderContainer container = containerWith(repository);
    final result = await open(container);

    expect(result.state.phase, ProPhase.offersFailed);
    expect(result.state.canContinue, isFalse);
    expect(result.state.failureMessage, isNotNull);

    repository.setOffersOutcome(FakeOffersOutcome.success);
    await result.controller.retry();
    expect(
      container.read(proControllerProvider(const ProArgs())).phase,
      ProPhase.ready,
    );
  });

  test(
    'selection defaults to yearly and is remembered for the session',
    () async {
      final ProviderContainer container = containerWith(fake());
      final result = await open(container);
      final String monthlyId = result.state.offers
          .firstWhere((offer) => offer.period == BillingPeriod.monthly)
          .planId;

      result.controller.selectPlan(monthlyId);
      expect(result.controller.state.selectedPlanId, monthlyId);
      expect(container.read(proPlanPreferenceProvider), monthlyId);

      // A second visit in the same session starts on the remembered plan.
      final result2 = await open(container);
      expect(result2.state.selectedPlanId, monthlyId);
    },
  );

  test('a double tap cannot start two purchases', () async {
    final FakeSubscriptionRepository repository = fake(
      latency: const Duration(milliseconds: 60),
    );
    final ProviderContainer container = containerWith(repository);
    final result = await open(container);

    final Future<void> first = result.controller.continuePurchase();
    final Future<void> second = result.controller.continuePurchase();
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(result.controller.state.phase, ProPhase.purchasing);
    expect(result.controller.state.canContinue, isFalse);

    await Future.wait(<Future<void>>[first, second]);
    expect(repository.purchaseAttempts, 1);
    expect(result.controller.state.phase, ProPhase.success);
  });

  test('success grants Pro and entitlements follow', () async {
    final ProviderContainer container = containerWith(fake());
    container.listen<AsyncValue<Entitlements>>(
      entitlementsProvider,
      (AsyncValue<Entitlements>? _, AsyncValue<Entitlements> _) {},
    );
    final result = await open(container);
    await result.controller.continuePurchase();
    await Future<void>.delayed(Duration.zero);

    expect(result.controller.state.phase, ProPhase.success);
    expect(result.controller.state.status.isPro, isTrue);
    expect(result.controller.state.status.plan?.id, 'pro_yearly');
    expect(container.read(entitlementsProvider).value, proEntitlements);
  });

  test('cancelled returns to ready with a message', () async {
    final ProviderContainer container = containerWith(
      fake(purchase: FakePurchaseOutcome.cancelled),
    );
    final result = await open(container);
    expect(result.controller.state.phase, ProPhase.ready);
    expect(result.controller.state.selectedOffer, isNotNull);
    expect(result.controller.state.canContinue, isTrue);
    await result.controller.continuePurchase();
    await Future<void>.delayed(Duration.zero);

    expect(result.controller.state.phase, ProPhase.ready);
    expect(result.controller.state.status.isPro, isFalse);
    expect(
      result.events.whereType<ProMessage>().single.text,
      ProStrings.purchaseCancelled,
    );
  });

  test('pending does not grant Pro', () async {
    final ProviderContainer container = containerWith(
      fake(purchase: FakePurchaseOutcome.pending),
    );
    final result = await open(container);
    await result.controller.continuePurchase();
    await Future<void>.delayed(Duration.zero);

    expect(result.controller.state.phase, ProPhase.pending);
    expect(result.controller.state.status.isPro, isFalse);
    expect(result.controller.state.canContinue, isFalse);
  });

  test('failure returns to ready with the store message', () async {
    final ProviderContainer container = containerWith(
      fake(purchase: FakePurchaseOutcome.failed),
    );
    final result = await open(container);
    await result.controller.continuePurchase();
    await Future<void>.delayed(Duration.zero);

    expect(result.controller.state.phase, ProPhase.ready);
    expect(result.controller.state.status.isPro, isFalse);
    expect(
      result.events.whereType<ProMessage>().single.text,
      ProStrings.purchaseFailed,
    );
  });

  test('already owned shows the success view', () async {
    final ProviderContainer container = containerWith(
      fake(purchase: FakePurchaseOutcome.alreadyOwned),
    );
    final result = await open(container);
    await result.controller.continuePurchase();
    await Future<void>.delayed(Duration.zero);

    expect(result.controller.state.phase, ProPhase.success);
    expect(result.controller.state.status.isPro, isTrue);
  });

  test('restore found, nothing and failed', () async {
    final ProviderContainer found = containerWith(
      fake(restore: FakeRestoreOutcome.found),
    );
    final result = await open(found);
    await result.controller.restore();
    await Future<void>.delayed(Duration.zero);
    expect(result.controller.state.phase, ProPhase.success);
    expect(result.controller.state.status.isPro, isTrue);

    final ProviderContainer nothing = containerWith(fake());
    final result2 = await open(nothing);
    await result2.controller.restore();
    await Future<void>.delayed(Duration.zero);
    expect(result2.controller.state.phase, ProPhase.ready);
    expect(
      result2.events.whereType<ProMessage>().single.text,
      ProStrings.restoredNothing,
    );

    final ProviderContainer failed = containerWith(
      fake(restore: FakeRestoreOutcome.failed),
    );
    final result3 = await open(failed);
    await result3.controller.restore();
    await Future<void>.delayed(Duration.zero);
    expect(result3.controller.state.phase, ProPhase.ready);
    expect(
      result3.events.whereType<ProMessage>().single.text,
      ProStrings.restoreFailed,
    );
  });

  test(
    'close is blocked while purchasing and pops with the final state',
    () async {
      final ProviderContainer container = containerWith(
        fake(latency: const Duration(milliseconds: 60)),
      );
      final result = await open(container);

      unawaited(result.controller.continuePurchase());
      await Future<void>.delayed(const Duration(milliseconds: 5));
      result.controller.close();
      expect(result.events.whereType<ProPop>(), isEmpty);

      await Future<void>.delayed(const Duration(milliseconds: 80));
      result.controller.close();
      await Future<void>.delayed(Duration.zero);
      expect(result.events.whereType<ProPop>().single.isPro, isTrue);
    },
  );

  test('a Pro account opens on the already-Pro view', () async {
    final ProviderContainer container = containerWith(
      fake(
        status: SubscriptionStatus.pro(
          plan: ProPlan.weekly,
          renewsAt: now.add(const Duration(days: 7)),
          autoRenewing: false,
        ),
      ),
    );
    final result = await open(container);

    expect(result.state.phase, ProPhase.alreadyPro);
    expect(result.state.currentPlanName, ProStrings.planWeekly);
    expect(result.state.offers, isEmpty);
  });

  test('status changes move the phase live', () async {
    final FakeSubscriptionRepository repository = fake();
    final ProviderContainer container = containerWith(repository);
    final result = await open(container);
    expect(result.controller.state.phase, ProPhase.ready);

    repository.setPro(true);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(result.controller.state.phase, ProPhase.alreadyPro);

    repository.setStatusPreset(FakeStatusPreset.free);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(result.controller.state.phase, ProPhase.ready);
  });
}
