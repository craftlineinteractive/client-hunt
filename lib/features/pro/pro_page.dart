import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entitlements/pro_args.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/contact_launcher.dart';
import '../../domain/subscription/plan_math.dart';
import '../../domain/subscription/plan_offer.dart';
import '../../domain/subscription/pro_benefits.dart';
import '../../domain/subscription/subscription_status.dart';
import '../../shared/widgets/shared.dart';
import 'pro_controller.dart';
import 'pro_reviews.dart';
import 'pro_state.dart';

/// The ClientHunt Pro paywall (`/pro`).
///
/// One screen for every reason the user arrived, and for every state the store
/// can be in: loading, unavailable, ready, purchasing, pending, success and
/// already Pro. The page renders; [ProController] owns the rules. It never
/// touches ads, and closing pops with whether the account is Pro so a caller can
/// react.
class ProPage extends ConsumerStatefulWidget {
  const ProPage({this.args = const ProArgs(), super.key});

  /// The typed route extra.
  final ProArgs args;

  /// Reads the route extra safely (a restored route has none).
  static ProArgs argsFrom(Object? extra) => ProArgs.from(extra);

  @override
  ConsumerState<ProPage> createState() => _ProPageState();
}

class _ProPageState extends ConsumerState<ProPage> {
  StreamSubscription<ProUiEvent>? _events;

  ProController get _controller =>
      ref.read(proControllerProvider(widget.args).notifier);

  @override
  void initState() {
    super.initState();
    _events = _controller.events.listen(_handleEvent);
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  Future<void> _handleEvent(ProUiEvent event) async {
    if (!mounted) {
      return;
    }
    switch (event) {
      case ProMessage(:final String text):
        _snack(text);
      case ProPop(:final bool isPro):
        Navigator.of(context).pop(isPro);
      case ProOpenLink(:final String url):
        await _openLink(url);
    }
  }

  Future<void> _openLink(String url) async {
    final ContactLaunchResult result = await ref
        .read(contactLauncherProvider)
        .openUrl(url);
    if (!mounted) {
      return;
    }
    switch (result) {
      case ContactLaunchResult.launched:
        break;
      case ContactLaunchResult.unavailable:
        _snack(CommonStrings.contactUnavailable);
      case ContactLaunchResult.failed:
        _snack(CommonStrings.contactFailed);
    }
  }

  void _snack(String text) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final ProState state = ref.watch(proControllerProvider(widget.args));
    final bool isPicker = switch (state.phase) {
      ProPhase.loadingOffers ||
      ProPhase.offersFailed ||
      ProPhase.ready ||
      ProPhase.purchasing ||
      ProPhase.pending => true,
      ProPhase.success || ProPhase.alreadyPro => false,
    };

    return PopScope(
      // Every pop goes through the controller, which refuses while a purchase
      // is in flight and knows whether the account ended up Pro.
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          _controller.close();
        }
      },
      child: Scaffold(
        backgroundColor: colors.background,
        appBar: AppTopBar.pushed(
          title: '',
          leadingIcon: AppIcons.close,
          leadingEnabled: !state.isPurchasing,
          onLeading: _controller.close,
          actions: <Widget>[
            _RestoreAction(
              isBusy: state.isRestoring,
              isEnabled: !state.isPurchasing && !state.isRestoring,
              onPressed: _controller.restore,
            ),
          ],
        ),
        body: isPicker
            ? _pickerBody(state, colors)
            : _terminalBody(state, colors),
        bottomNavigationBar: isPicker ? _bottomBar(state) : null,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Picker states
  // ---------------------------------------------------------------------------

  Widget _pickerBody(ProState state, AppColors colors) {
    final bool isLoading = state.phase == ProPhase.loadingOffers;
    final bool isFailed = state.phase == ProPhase.offersFailed;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: <Widget>[
        _header(state, colors),
        const SizedBox(height: AppSpacing.xxl),
        Semantics(
          container: true,
          label: ProStrings.planGroup,
          child: Column(
            children: <Widget>[
              if (isLoading)
                for (int index = 0; index < 3; index++) ...<Widget>[
                  const _PlanSkeleton(),
                  if (index < 2) const SizedBox(height: AppSpacing.sm),
                ]
              else if (isFailed)
                _offersFailure(state, colors)
              else
                for (final PlanOffer offer in _orderedOffers(
                  state,
                )) ...<Widget>[
                  _PlanCard(
                    offer: offer,
                    isSelected: offer.planId == state.selectedPlanId,
                    state: state,
                    onTap: () => _controller.selectPlan(offer.planId),
                  ),
                  if (offer != _orderedOffers(state).last)
                    const SizedBox(height: AppSpacing.sm),
                ],
            ],
          ),
        ),
        if (state.phase == ProPhase.pending) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          const InfoNote(
            key: Key('pro-pending-note'),
            text: ProStrings.pendingNote,
            icon: AppIcons.hourglass,
            isEmphasized: true,
            maxLines: 4,
            padding: EdgeInsets.zero,
          ),
        ],
        if (!isLoading && !isFailed) ...<Widget>[
          const SizedBox(height: AppSpacing.xxl),
          _includedCard(state),
          const SizedBox(height: AppSpacing.lg),
          _comparisonCard(state),
          if (ref.watch(showSampleProReviewsProvider)) ...<Widget>[
            const SizedBox(height: AppSpacing.lg),
            _reviewsCard(colors),
          ],
          const SizedBox(height: AppSpacing.xl),
          _footer(state, colors),
        ],
      ],
    );
  }

  Widget _header(ProState state, AppColors colors) {
    return Column(
      children: <Widget>[
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(AppRadius.tile),
          ),
          child: Icon(AppIcons.pro, size: 28, color: colors.onPrimary),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          state.pitch.headline,
          textAlign: TextAlign.center,
          style: AppTypography.headlineMd.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          state.pitch.subtitle,
          textAlign: TextAlign.center,
          style: AppTypography.bodyMd.copyWith(color: colors.textSecondary),
        ),
      ],
    );
  }

  /// Yearly, monthly, weekly, then anything else the store returns.
  List<PlanOffer> _orderedOffers(ProState state) {
    int rank(BillingPeriod period) => switch (period) {
      BillingPeriod.yearly => 0,
      BillingPeriod.monthly => 1,
      BillingPeriod.weekly => 2,
    };
    final List<PlanOffer> offers = List<PlanOffer>.of(state.offers)
      ..sort(
        (PlanOffer a, PlanOffer b) => rank(a.period).compareTo(rank(b.period)),
      );
    return offers;
  }

  Widget _offersFailure(ProState state, AppColors colors) {
    return AppCard(
      key: const Key('pro-offers-failed'),
      child: Column(
        children: <Widget>[
          Icon(AppIcons.warning, size: 28, color: colors.textPrimary),
          const SizedBox(height: AppSpacing.sm),
          Text(
            state.failureMessage ?? ProStrings.offersUnavailable,
            textAlign: TextAlign.center,
            style: AppTypography.titleSm.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: CommonStrings.retry,
            onPressed: _controller.retry,
            variant: AppButtonVariant.secondary,
          ),
        ],
      ),
    );
  }

  Widget _includedCard(ProState state) {
    final AppColors colors = AppColors.of(context);
    final List<ProBenefit> benefits = state.orderedBenefits;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(
            title: ProStrings.includedHeader,
            icon: AppIcons.pro,
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final ProBenefit benefit in benefits)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm - 2),
              child: _benefitRow(
                benefit,
                isHighlighted: benefit.id == state.pitch.highlight,
                colors: colors,
              ),
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(height: 1),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(AppIcons.lock, size: 18, color: colors.textMuted),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  ProStrings.aiVerifyFeature,
                  style: AppTypography.bodyMd.copyWith(color: colors.textMuted),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const _OutlineBadge(text: ProStrings.comingSoon),
            ],
          ),
        ],
      ),
    );
  }

  Widget _benefitRow(
    ProBenefit benefit, {
    required bool isHighlighted,
    required AppColors colors,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Icon(
          isHighlighted ? AppIcons.star : AppIcons.checkCircle,
          size: 20,
          color: colors.primary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            benefit.text,
            style: AppTypography.bodyMd.copyWith(
              color: colors.textSecondary,
              fontWeight: isHighlighted ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }

  Widget _comparisonCard(ProState state) {
    final AppColors colors = AppColors.of(context);
    final List<ComparisonRow> rows = state.comparisonRows;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(
            title: ProStrings.comparisonTitle,
            icon: AppIcons.balance,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                flex: 5,
                child: Text(
                  ProStrings.comparisonFeatureHeader,
                  style: AppTypography.labelMd.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Center(
                  child: Text(
                    ProStrings.comparisonFreeHeader,
                    style: AppTypography.labelMd.copyWith(
                      color: colors.textSecondary,
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Center(
                  child: Container(
                    height: 24,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: AppRadius.pillAll,
                    ),
                    child: Text(
                      ProStrings.comparisonProHeader,
                      style: AppTypography.labelSm.copyWith(
                        color: colors.onPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          for (int index = 0; index < rows.length; index++) ...<Widget>[
            if (index > 0) Divider(height: 1, color: colors.dividerSubtle),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Row(
                children: <Widget>[
                  Expanded(
                    flex: 5,
                    child: Text(
                      rows[index].label,
                      style: AppTypography.bodySm.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: _ComparisonCell(value: rows[index].free),
                  ),
                  Expanded(
                    flex: 2,
                    child: _ComparisonCell(value: rows[index].pro, isPro: true),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _reviewsCard(AppColors colors) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(
            title: ProStrings.whatUsersSay,
            icon: AppIcons.reviewsList,
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: <Widget>[
              Icon(AppIcons.star, size: 16, color: colors.textPrimary),
              const SizedBox(width: AppSpacing.xs),
              Text(
                kSampleProRating,
                style: AppTypography.titleSm.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                ProStrings.playStore,
                style: AppTypography.bodySm.copyWith(color: colors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 230,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: kSampleProReviews.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(width: AppSpacing.sm),
              itemBuilder: (BuildContext context, int index) {
                final review = kSampleProReviews[index];
                return _ReviewCard(review: review);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: Text(
              ProStrings.sampleReviewsCaption,
              style: AppTypography.bodySm.copyWith(color: colors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _footer(ProState state, AppColors colors) {
    final PlanOffer? offer = state.selectedOffer;
    final String billing = offer == null
        ? ProStrings.legalRenewal
        : ProStrings.legalBilling(
            offer.formattedPrice,
            ProState.billingAdverb(offer.period),
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        InfoNote(text: billing, maxLines: 3, padding: EdgeInsets.zero),
        const SizedBox(height: AppSpacing.xs),
        Text(
          ProStrings.legalCancel,
          style: AppTypography.bodySm.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.lg,
          children: <Widget>[
            _FooterLink(label: ProStrings.terms, onTap: _controller.openTerms),
            _FooterLink(
              label: ProStrings.privacyPolicy,
              onTap: _controller.openPrivacy,
            ),
            _FooterLink(
              label: ProStrings.restorePurchases,
              onTap: _controller.restore,
            ),
          ],
        ),
      ],
    );
  }

  Widget _bottomBar(ProState state) {
    final PlanOffer? offer = state.selectedOffer;
    final String? caption = switch (state.phase) {
      ProPhase.loadingOffers => ProStrings.loadingPlans,
      // The failure message lives in the body; the bar shows only the disabled
      // Continue button, with no price line to imply a plan can be bought.
      ProPhase.offersFailed => null,
      _ =>
        offer == null
            ? null
            : ProStrings.billedPrice(
                offer.formattedPrice,
                ProState.billingAdverb(offer.period),
              ),
    };
    final bool isPurchasing = state.phase == ProPhase.purchasing;

    return BottomActionBar(
      caption: caption,
      primaryLabel: isPurchasing
          ? ProStrings.processing
          : ProStrings.continueLabel,
      primaryIcon: isPurchasing ? null : AppIcons.arrowForward,
      isPrimaryLoading: isPurchasing,
      onPrimary: state.canContinue ? _controller.continuePurchase : null,
    );
  }

  // ---------------------------------------------------------------------------
  // Terminal states
  // ---------------------------------------------------------------------------

  Widget _terminalBody(ProState state, AppColors colors) {
    final bool isSuccess = state.phase == ProPhase.success;
    final ProPlan? plan = state.status.plan;
    final String? planName = state.currentPlanName;
    final String? dateLabel = _dateLabel(state.status);
    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(AppIcons.checkCircle, size: 48, color: colors.primary),
              const SizedBox(height: AppSpacing.lg),
              Text(
                ProStrings.successTitle,
                textAlign: TextAlign.center,
                style: AppTypography.headlineMd.copyWith(
                  color: colors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                isSuccess ? ProStrings.successBody : ProStrings.alreadyProBody,
                textAlign: TextAlign.center,
                style: AppTypography.bodyMd.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              if (planName != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Text(
                  planName,
                  style: AppTypography.titleSm.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
              if (dateLabel != null) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  dateLabel,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySm.copyWith(color: colors.textMuted),
                ),
              ],
              if (plan == null) const SizedBox.shrink(),
              const SizedBox(height: AppSpacing.xxl),
              if (isSuccess)
                AppButton(
                  key: const Key('pro-done'),
                  label: ProStrings.done,
                  onPressed: _controller.done,
                  expand: false,
                )
              else
                AppButton(
                  key: const Key('pro-manage'),
                  label: ProStrings.manageSubscription,
                  onPressed: _controller.manageSubscription,
                  variant: AppButtonVariant.secondary,
                  expand: false,
                ),
            ],
          ),
        ),
      ),
    );
  }

  String? _dateLabel(SubscriptionStatus status) {
    final DateTime? date = status.renewsAt;
    if (date == null) {
      return null;
    }
    final String formatted = MaterialLocalizations.of(
      context,
    ).formatMediumDate(date);
    return status.autoRenewing
        ? '${ProStrings.renewedOnPrefix} $formatted'
        : '${ProStrings.endsOnPrefix} $formatted';
  }
}

// -----------------------------------------------------------------------------
// Pieces
// -----------------------------------------------------------------------------

class _RestoreAction extends StatelessWidget {
  const _RestoreAction({
    required this.isBusy,
    required this.isEnabled,
    required this.onPressed,
  });

  final bool isBusy;
  final bool isEnabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 64),
      child: TextButton(
        onPressed: isEnabled ? onPressed : null,
        style: TextButton.styleFrom(
          foregroundColor: colors.textSecondary,
          disabledForegroundColor: colors.disabledForeground,
          textStyle: AppTypography.labelLg.copyWith(
            fontWeight: FontWeight.w600,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        ),
        child: isBusy
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    colors.textSecondary,
                  ),
                ),
              )
            : const Text(ProStrings.restore),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.offer,
    required this.isSelected,
    required this.state,
    required this.onTap,
  });

  final PlanOffer offer;
  final bool isSelected;
  final ProState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final String name = ProState.planName(offer.period);
    final String period = offer.period.displayName;
    final String price = ProStrings.perPeriod(offer.formattedPrice, period);
    final String? subtitle = _subtitle();
    final bool canTap = state.canChoosePlan;

    return Semantics(
      button: true,
      selected: isSelected,
      inMutuallyExclusiveGroup: true,
      enabled: canTap,
      label: <String>[name, price, ?subtitle].join(', '),
      excludeSemantics: true,
      child: Material(
        color: isSelected ? colors.card : colors.cardSubtle,
        borderRadius: AppRadius.lgAll,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canTap ? onTap : null,
          splashColor: colors.overlayPressed,
          highlightColor: colors.overlayHover,
          child: Container(
            constraints: const BoxConstraints(minHeight: 72),
            padding: const EdgeInsets.all(AppSpacing.md + 2),
            decoration: BoxDecoration(
              borderRadius: AppRadius.lgAll,
              border: Border.all(
                color: isSelected ? colors.primary : colors.border,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: <BoxShadow>[
                if (isSelected && !colors.isDark)
                  BoxShadow(
                    color: colors.shadow,
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
              ],
            ),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                // At 320 dp with 1.3 text, the name and badges plus a full
                // price cannot share one line. The price drops to its own
                // right-aligned line instead of shrinking below 13 px.
                final bool stacksPrice =
                    constraints.maxWidth < 340 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.15;
                final Widget priceText = Text(
                  price,
                  maxLines: 1,
                  textAlign: TextAlign.end,
                  style: AppTypography.monoMd.copyWith(
                    color: colors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  ),
                );
                final Widget? subtitleText = subtitle == null
                    ? null
                    : Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySm.copyWith(
                          color: colors.textSecondary,
                        ),
                      );

                return Row(
                  children: <Widget>[
                    _PlanRadio(isSelected: isSelected),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Wrap(
                                  spacing: AppSpacing.sm,
                                  runSpacing: AppSpacing.xs,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: <Widget>[
                                    Text(
                                      name,
                                      style: AppTypography.titleXs.copyWith(
                                        color: colors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    if (offer.period ==
                                        BillingPeriod.yearly) ...<Widget>[
                                      const _FilledBadge(
                                        text: ProStrings.bestValue,
                                      ),
                                      if (state.savingsPercent != null)
                                        _OutlineBadge(
                                          text: ProStrings.savePercent(
                                            state.savingsPercent!,
                                          ),
                                        ),
                                    ],
                                    if (offer.hasTrial)
                                      _OutlineBadge(
                                        text: ProStrings.trialLine(
                                          offer.trialDays!,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (!stacksPrice) ...<Widget>[
                                const SizedBox(width: AppSpacing.sm),
                                priceText,
                              ],
                            ],
                          ),
                          if (stacksPrice) ...<Widget>[
                            if (subtitleText != null) ...<Widget>[
                              const SizedBox(height: 2),
                              subtitleText,
                            ],
                            Align(
                              alignment: Alignment.centerRight,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerRight,
                                child: priceText,
                              ),
                            ),
                          ] else if (subtitleText != null) ...<Widget>[
                            const SizedBox(height: 2),
                            subtitleText,
                          ],
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  String? _subtitle() => switch (offer.period) {
    BillingPeriod.yearly =>
      state.yearlyPerMonth == null
          ? null
          : ProStrings.aboutPerMonth(
              PlanMath.formatRupees(state.yearlyPerMonth!),
            ),
    BillingPeriod.monthly => ProStrings.billedEveryMonth,
    BillingPeriod.weekly => ProStrings.billedEveryWeek,
  };
}

class _PlanRadio extends StatelessWidget {
  const _PlanRadio({required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: isSelected ? colors.primary : colors.disabledForeground,
          width: 2,
        ),
      ),
      alignment: Alignment.center,
      child: isSelected
          ? Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
            )
          : null,
    );
  }
}

class _FilledBadge extends StatelessWidget {
  const _FilledBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: AppRadius.pillAll,
      ),
      child: Text(
        text,
        style: AppTypography.labelSm.copyWith(
          color: colors.onPrimary,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _OutlineBadge extends StatelessWidget {
  const _OutlineBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: colors.border),
      ),
      child: Text(
        text,
        style: AppTypography.labelSm.copyWith(
          color: colors.textSecondary,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

class _ComparisonCell extends StatelessWidget {
  const _ComparisonCell({required this.value, this.isPro = false});

  final ComparisonValue value;
  final bool isPro;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Center(
      child: switch (value.mark) {
        ComparisonMark.included => Icon(
          AppIcons.check,
          size: 18,
          color: colors.textPrimary,
        ),
        ComparisonMark.excluded => Text(
          ProStrings.comparisonDash,
          style: AppTypography.bodySm.copyWith(color: colors.textMuted),
        ),
        ComparisonMark.text => Text(
          value.text ?? '',
          textAlign: TextAlign.center,
          style: AppTypography.bodySm.copyWith(
            color: colors.textPrimary,
            fontWeight: isPro ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      },
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.review});

  final ({String text, String name, String role, String initials}) review;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Container(
      width: 264,
      padding: const EdgeInsets.all(AppSpacing.md + 2),
      decoration: BoxDecoration(
        color: colors.cardSubtle,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              for (int index = 0; index < 5; index++)
                Icon(AppIcons.star, size: 17, color: colors.textPrimary),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            review.text,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySm.copyWith(color: colors.textSecondary),
          ),
          const Spacer(),
          Row(
            children: <Widget>[
              InitialsAvatar(initials: review.initials, size: 32),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      review.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.labelMd.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      review.role,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(
                        color: colors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.xs),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              style: AppTypography.bodySm.copyWith(
                color: colors.textSecondary,
                decoration: TextDecoration.underline,
                decorationColor: colors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A plan-card placeholder that pulses only when animations are enabled.
class _PlanSkeleton extends StatefulWidget {
  const _PlanSkeleton();

  @override
  State<_PlanSkeleton> createState() => _PlanSkeletonState();
}

class _PlanSkeletonState extends State<_PlanSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    if (!MediaQuery.disableAnimationsOf(context)) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final Widget block = Container(
      height: 76,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: colors.border, width: 2),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(height: 12, width: 120, color: colors.border),
                const SizedBox(height: AppSpacing.sm),
                Container(height: 10, width: 80, color: colors.border),
              ],
            ),
          ),
          Container(height: 12, width: 70, color: colors.border),
        ],
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      return block;
    }
    return FadeTransition(
      opacity: Tween<double>(
        begin: 0.55,
        end: 1,
      ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
      child: block,
    );
  }
}
