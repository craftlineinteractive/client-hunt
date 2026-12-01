import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/app_links.dart';
import '../../core/constants/app_strings.dart';
import '../../domain/entitlements/pro_args.dart';
import '../../domain/models/models.dart';
import '../../domain/subscription/plan_offer.dart';
import '../../domain/subscription/subscription_results.dart';
import '../../domain/subscription/subscription_status.dart';
import 'pro_preferences.dart';
import 'pro_state.dart';

/// One-shot things the paywall must do but the controller must not.
sealed class ProUiEvent {
  const ProUiEvent();
}

/// Show a snackbar with [text].
final class ProMessage extends ProUiEvent {
  const ProMessage(this.text);

  final String text;
}

/// Close the route with whether the account is Pro.
final class ProPop extends ProUiEvent {
  const ProPop(this.isPro);

  final bool isPro;
}

/// Open [url] in a browser through the contact launcher.
final class ProOpenLink extends ProUiEvent {
  const ProOpenLink(this.url);

  final String url;
}

/// Drives one `/pro` route.
///
/// It owns no widget, navigator or launcher: it emits [ProPop] and
/// [ProOpenLink], and the page performs them. Offers load once; the status
/// stream keeps the phase live, so a purchase, a restore or the debug preset
/// moves the screen without a rebuild trick.
class ProController extends Notifier<ProState> {
  ProController(this.args);

  /// The route's typed extra.
  final ProArgs args;

  final StreamController<ProUiEvent> _events =
      StreamController<ProUiEvent>.broadcast();

  bool _disposed = false;
  bool _purchaseInFlight = false;

  /// One-shot events; the page subscribes in `initState`.
  Stream<ProUiEvent> get events => _events.stream;

  @override
  ProState build() {
    ref.onDispose(() {
      _disposed = true;
      _events.close();
    });

    final SubscriptionStatus status =
        ref.read(subscriptionStatusProvider).value ??
        const SubscriptionStatus.free();

    final ProState initial = ProState(
      args: args,
      phase: status.isPro ? ProPhase.alreadyPro : ProPhase.loadingOffers,
      status: status,
    );

    ref.listen<AsyncValue<SubscriptionStatus>>(subscriptionStatusProvider, (
      AsyncValue<SubscriptionStatus>? previous,
      AsyncValue<SubscriptionStatus> next,
    ) {
      final SubscriptionStatus? live = next.value;
      if (live != null) {
        _applyStatus(live);
      }
    });

    if (!status.isPro) {
      // Deferred: loadOffers sets state, which is not allowed during build.
      unawaited(Future<void>.microtask(loadOffers));
    }
    return initial;
  }

  /// Loads (or reloads) the store's offers.
  Future<void> loadOffers() async {
    if (_disposed) {
      return;
    }
    if (state.status.isPro) {
      state = state.copyWith(phase: ProPhase.alreadyPro);
      return;
    }
    state = state.copyWith(phase: ProPhase.loadingOffers);

    final OffersResult result = await ref
        .read(subscriptionRepositoryProvider)
        .loadOffers();
    if (_disposed) {
      return;
    }

    switch (result) {
      case OffersSuccess(:final List<PlanOffer> offers):
        if (offers.isEmpty) {
          state = state.copyWith(
            phase: ProPhase.offersFailed,
            offers: const <PlanOffer>[],
            failureMessage: ProStrings.offersUnavailable,
          );
          return;
        }
        state = state.copyWith(
          phase: ProPhase.ready,
          offers: offers,
          selectedPlanId: _initialPlanId(offers),
        );
      case OffersFailure(:final String? message):
        state = state.copyWith(
          phase: ProPhase.offersFailed,
          failureMessage: message ?? ProStrings.offersUnavailable,
        );
    }
  }

  /// Retries a failed offers load.
  Future<void> retry() => loadOffers();

  /// Picks a plan. Ignored while purchasing or restoring.
  void selectPlan(String planId) {
    if (!state.canChoosePlan) {
      return;
    }
    if (!state.offers.any((PlanOffer offer) => offer.planId == planId)) {
      return;
    }
    state = state.copyWith(selectedPlanId: planId);
    ref.read(proPlanPreferenceProvider.notifier).select(planId);
  }

  /// Starts the purchase. A double tap cannot start two charges.
  Future<void> continuePurchase() async {
    if (!state.canContinue || _purchaseInFlight) {
      return;
    }
    final PlanOffer? offer = state.selectedOffer;
    if (offer == null) {
      return;
    }
    _purchaseInFlight = true;
    state = state.copyWith(phase: ProPhase.purchasing);

    try {
      final PurchaseResult result = await ref
          .read(subscriptionRepositoryProvider)
          .purchase(offer.planId);
      if (_disposed) {
        return;
      }
      switch (result) {
        case PurchaseSuccess(:final SubscriptionStatus status):
          state = state.copyWith(phase: ProPhase.success, status: status);
        case PurchaseAlreadyOwned(:final SubscriptionStatus status):
          state = state.copyWith(phase: ProPhase.success, status: status);
        case PurchaseCancelled():
          state = state.copyWith(phase: ProPhase.ready);
          _emit(const ProMessage(ProStrings.purchaseCancelled));
        case PurchasePending():
          // Pending is not success: the account stays Free until the store
          // confirms, and the screen says so.
          state = state.copyWith(phase: ProPhase.pending);
        case PurchaseFailed(:final String message):
          state = state.copyWith(phase: ProPhase.ready);
          _emit(
            ProMessage(message.isEmpty ? ProStrings.purchaseFailed : message),
          );
      }
    } finally {
      _purchaseInFlight = false;
    }
  }

  /// Restores an existing purchase.
  Future<void> restore() async {
    if (state.isPurchasing || state.isRestoring) {
      return;
    }
    state = state.copyWith(isRestoring: true);
    final RestoreResult result = await ref
        .read(subscriptionRepositoryProvider)
        .restore();
    if (_disposed) {
      return;
    }
    switch (result) {
      case RestoreFound(:final SubscriptionStatus status):
        state = state.copyWith(
          phase: ProPhase.success,
          status: status,
          isRestoring: false,
        );
      case RestoreNothing():
        state = state.copyWith(isRestoring: false);
        _emit(const ProMessage(ProStrings.restoredNothing));
      case RestoreFailed(:final String message):
        state = state.copyWith(isRestoring: false);
        _emit(ProMessage(message.isEmpty ? ProStrings.restoreFailed : message));
    }
  }

  /// Opens the Play subscriptions page.
  void manageSubscription() {
    if (state.isPurchasing) {
      return;
    }
    _emit(const ProOpenLink(AppLinks.playSubscriptions));
  }

  /// Opens the hosted Terms of Use.
  void openTerms() => _emit(const ProOpenLink(AppLinks.terms));

  /// Opens the hosted Privacy Policy.
  void openPrivacy() => _emit(const ProOpenLink(AppLinks.privacy));

  /// Closes the route. Blocked while a purchase is in flight.
  void close() {
    if (state.isPurchasing) {
      return;
    }
    _emit(ProPop(state.status.isPro));
  }

  /// Leaves the success view as a Pro user.
  void done() => _emit(const ProPop(true));

  /// Keeps the phase live when the status changes outside this controller.
  void _applyStatus(SubscriptionStatus status) {
    if (_disposed) {
      return;
    }
    if (status.isPro) {
      if (state.phase == ProPhase.success) {
        state = state.copyWith(status: status);
        return;
      }
      state = state.copyWith(phase: ProPhase.alreadyPro, status: status);
      return;
    }
    if (state.phase == ProPhase.alreadyPro || state.phase == ProPhase.success) {
      // A lapsed subscription (or the debug switch) returns to the picker.
      state = state.copyWith(
        phase: state.offers.isEmpty ? ProPhase.loadingOffers : ProPhase.ready,
        status: status,
      );
      if (state.offers.isEmpty) {
        unawaited(Future<void>.microtask(loadOffers));
      }
    } else {
      state = state.copyWith(status: status);
    }
  }

  String _initialPlanId(List<PlanOffer> offers) {
    final String? remembered = ref.read(proPlanPreferenceProvider);
    if (remembered != null &&
        offers.any((PlanOffer offer) => offer.planId == remembered)) {
      return remembered;
    }
    for (final PlanOffer offer in offers) {
      if (offer.period == BillingPeriod.yearly) {
        return offer.planId;
      }
    }
    return offers.first.planId;
  }

  void _emit(ProUiEvent event) {
    if (!_events.isClosed) {
      _events.add(event);
    }
  }
}

/// One controller per Pro route, alive only while the screen watches it.
final proControllerProvider = NotifierProvider.autoDispose
    .family<ProController, ProState, ProArgs>(ProController.new);
