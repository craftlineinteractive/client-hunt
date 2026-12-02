import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_links.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entitlements/feature_gate.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/contact_launcher.dart';
import '../../domain/subscription/subscription_status.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_dialog.dart';
import '../../shared/widgets/app_segmented_control.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/lock_badge.dart';
import '../../shared/widgets/pro_upsell_card.dart';
import '../../shared/widgets/settings_group.dart';
import '../../shared/widgets/toggle_row.dart';
import 'settings_controller.dart';

/// The Settings tab (`/settings`), the app's last UI screen.
///
/// A plain tab app bar, the Pro card, seven groups of rows, and (in debug builds
/// only) the developer tools group. Every value is live: the controller streams
/// settings, subscription, saved/list/history counts and the storage estimate.
class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  StreamSubscription<SettingsUiEvent>? _events;

  SettingsController get _controller =>
      ref.read(settingsControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _events = _controller.events.listen(_onEvent);
  }

  @override
  void dispose() {
    _events?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Events
  // ---------------------------------------------------------------------------

  void _onEvent(SettingsUiEvent event) {
    if (!mounted) {
      return;
    }
    switch (event) {
      case SettingsMessage(:final String text):
        _snack(text);
      case SettingsOpenPro(:final LockReason reason):
        unawaited(AppNavigator.openPro(context, reason: reason));
      case SettingsConfirmClearHistory():
        unawaited(_confirmClearHistory());
      case SettingsConfirmClearSaved(:final int count):
        unawaited(_confirmClearSaved(count));
      case SettingsConfirmReset():
        unawaited(_confirmReset());
      case SettingsOpenLink(:final String url):
        unawaited(_openLink(url));
      case SettingsOpenExport(:final ExportArgs args):
        unawaited(AppNavigator.openExport(context, args: args));
      case SettingsShowLicenses():
        _showLicenses();
      case SettingsOpenGallery():
        unawaited(AppNavigator.openDesignGallery(context));
    }
  }

  Future<void> _confirmClearHistory() async {
    final Object? answer = await showAppDialog(
      context,
      title: SettingsStrings.clearHistoryTitle,
      body: SettingsStrings.clearHistoryBody,
      actions: const <AppDialogAction>[
        AppDialogAction(
          label: CommonStrings.cancel,
          style: AppDialogActionStyle.ghost,
        ),
        AppDialogAction(
          label: HomeStrings.clearRecentConfirm,
          style: AppDialogActionStyle.primary,
          value: true,
        ),
      ],
    );
    if (answer == true && mounted) {
      await _controller.confirmClearHistory();
    }
  }

  Future<void> _confirmClearSaved(int count) async {
    if (count == 0) {
      _snack(SettingsStrings.noSavedLeads);
      return;
    }
    final Object? answer = await showAppDialog(
      context,
      title: SettingsStrings.clearSavedTitle(count),
      body: SettingsStrings.clearSavedBody,
      actions: const <AppDialogAction>[
        AppDialogAction(
          label: CommonStrings.cancel,
          style: AppDialogActionStyle.ghost,
        ),
        AppDialogAction(
          label: SettingsStrings.clearSavedConfirm,
          style: AppDialogActionStyle.primary,
          value: true,
        ),
      ],
    );
    if (answer == true && mounted) {
      await _controller.confirmClearSaved();
    }
  }

  Future<void> _confirmReset() async {
    final Object? answer = await showAppDialog(
      context,
      title: SettingsStrings.resetTitle,
      body: SettingsStrings.resetBody,
      actions: const <AppDialogAction>[
        AppDialogAction(
          label: CommonStrings.cancel,
          style: AppDialogActionStyle.ghost,
        ),
        AppDialogAction(
          label: SettingsStrings.resetConfirm,
          style: AppDialogActionStyle.primary,
          value: true,
        ),
      ],
    );
    if (answer == true && mounted) {
      await _controller.confirmReset();
    }
  }

  Future<void> _openLink(String url) async {
    final ContactLaunchResult result = await ref
        .read(contactLauncherProvider)
        .openUrl(url);
    if (!mounted) {
      return;
    }
    _reportLaunch(result);
  }

  void _reportLaunch(ContactLaunchResult result) {
    switch (result) {
      case ContactLaunchResult.launched:
        break;
      case ContactLaunchResult.unavailable:
        _snack(CommonStrings.contactUnavailable);
      case ContactLaunchResult.failed:
        _snack(CommonStrings.contactFailed);
    }
  }

  void _showLicenses() {
    final SettingsState state = ref.read(settingsControllerProvider);
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => LicensePage(
          applicationName: AppStrings.appName,
          applicationVersion: state.appVersion,
        ),
      ),
    );
  }

  void _snack(String text) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------------------------------------------------------------------------
  // Sheets
  // ---------------------------------------------------------------------------

  Future<void> _openDefaultSourcesSheet(SettingsState state) async {
    final Set<LeadSource>? result = await showModalBottomSheet<Set<LeadSource>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (BuildContext sheetContext) => _DefaultSourcesSheet(
        initial: state.settings.defaultSources,
        gate: state.gate,
        onLocked: (LockReason reason) {
          Navigator.of(sheetContext).pop();
          unawaited(AppNavigator.openPro(context, reason: reason));
        },
      ),
    );
    if (result != null && mounted) {
      await _controller.setDefaultSources(result);
    }
  }

  Future<void> _openMaxResultsSheet(SettingsState state) async {
    final int? result = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useRootNavigator: true,
      builder: (BuildContext sheetContext) => _MaxResultsSheet(
        selected: state.settings.maxResults,
        gate: state.gate,
        onLocked: (LockReason reason) {
          Navigator.of(sheetContext).pop();
          unawaited(AppNavigator.openPro(context, reason: reason));
        },
      ),
    );
    if (result != null && mounted) {
      await _controller.setDefaultMaxResults(result);
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final SettingsState state = ref.watch(settingsControllerProvider);
    final AppColors colors = AppColors.of(context);
    final bool showDebugTools = ref.watch(debugToolsEnabledProvider);

    return Scaffold(
      backgroundColor: colors.background,
      appBar: const AppTopBar.tab(title: SettingsStrings.title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xxxl,
        ),
        children: <Widget>[
          _ProCard(
            state: state,
            onManage: () => _openLink(AppLinks.playSubscriptions),
          ),
          const SizedBox(height: AppSpacing.xl),
          _AppearanceGroup(
            settings: state.settings,
            onThemeChanged: (ThemeMode mode) => _controller.setTheme(mode),
          ),
          const SizedBox(height: AppSpacing.xl),
          _SearchDefaultsGroup(
            state: state,
            onSources: () => _openDefaultSourcesSheet(state),
            onMaxResults: () => _openMaxResultsSheet(state),
            onDedupe: (bool value) => _controller.toggleDedupe(value),
            onSkipSaved: (bool value) => _controller.toggleSkipSaved(value),
          ),
          const SizedBox(height: AppSpacing.xl),
          _DataGroup(
            state: state,
            onExport: () => _controller.exportAllSaved(),
            onClearHistory: _controller.requestClearHistory,
            onClearSaved: _controller.requestClearSaved,
            onReset: _controller.requestReset,
          ),
          if (!state.isPro) ...<Widget>[
            const SizedBox(height: AppSpacing.xl),
            _PrivacyGroup(
              state: state,
              onPersonalization: (bool value) =>
                  _controller.toggleAdPersonalization(value),
              onResetAdId: () => _controller.resetAdvertisingId(),
              onPrivacyChoices: () => _controller.showPrivacyOptions(),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          _SupportGroup(state: state, controller: _controller),
          const SizedBox(height: AppSpacing.xl),
          _AboutGroup(
            state: state,
            onPrivacy: _controller.openPrivacy,
            onTerms: _controller.openTerms,
            onLicenses: _controller.showLicenses,
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            AppStrings.madeBy,
            textAlign: TextAlign.center,
            style: AppTypography.bodySm.copyWith(color: colors.textMuted),
          ),
          if (showDebugTools) ...<Widget>[
            const SizedBox(height: AppSpacing.xl),
            SettingsGroup(
              title: SettingsStrings.developerTools,
              children: <Widget>[
                SettingsRow(
                  label: SettingsStrings.designGallery,
                  icon: AppIcons.code,
                  onTap: _controller.openGallery,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Pro card
// -----------------------------------------------------------------------------

class _ProCard extends StatelessWidget {
  const _ProCard({required this.state, required this.onManage});

  final SettingsState state;
  final VoidCallback onManage;

  @override
  Widget build(BuildContext context) {
    if (!state.isPro) {
      return ProUpsellCard(
        title: SettingsStrings.proCardTitle,
        body: SettingsStrings.proCardBody,
        onTap: () => AppNavigator.openPro(context),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _ProStatusCard(status: state.status),
        _ManageRow(onTap: onManage),
      ],
    );
  }
}

class _ProStatusCard extends StatelessWidget {
  const _ProStatusCard({required this.status});

  final SubscriptionStatus status;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final Color foreground = colors.onInverseSurface;
    final ProPlan? plan = status.plan;
    final DateTime? date = status.renewsAt;
    final String? line = plan == null
        ? null
        : date == null
        ? plan.name
        : (status.autoRenewing
              ? SettingsStrings.planRenews(
                  plan.name,
                  MaterialLocalizations.of(context).formatMediumDate(date),
                )
              : SettingsStrings.planEnds(
                  plan.name,
                  MaterialLocalizations.of(context).formatMediumDate(date),
                ));
    return Material(
      color: colors.inverseSurface,
      borderRadius: AppRadius.lgAll,
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          borderRadius: AppRadius.lgAll,
          border: Border.all(color: colors.border.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: foreground.withValues(alpha: 0.08),
                borderRadius: AppRadius.mdAll,
                border: Border.all(color: foreground.withValues(alpha: 0.2)),
              ),
              alignment: Alignment.center,
              child: Icon(AppIcons.pro, size: 20, color: foreground),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    SettingsStrings.proCardTitle,
                    style: AppTypography.titleSm.copyWith(color: foreground),
                  ),
                  if (line != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      line,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySm.copyWith(
                        color: foreground.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The "Manage subscription" row below the Pro card; opens the Play page.
class _ManageRow extends StatelessWidget {
  const _ManageRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: SettingsStrings.manageSubscription,
      child: InkWell(
        onTap: onTap,
        splashColor: colors.overlayPressed,
        highlightColor: colors.overlayHover,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Flexible(
                  child: Text(
                    SettingsStrings.manageSubscription,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodySm.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(AppIcons.chevronRight, size: 16, color: colors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Appearance
// -----------------------------------------------------------------------------

class _AppearanceGroup extends StatelessWidget {
  const _AppearanceGroup({
    required this.settings,
    required this.onThemeChanged,
  });

  final AppSettings settings;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SettingsGroup(
          title: SettingsStrings.appearance,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const _IconTile(icon: AppIcons.palette),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        SettingsStrings.theme,
                        style: AppTypography.bodyMd.copyWith(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppSegmentedControl<ThemeMode>(
                    options: const <AppSegmentOption<ThemeMode>>[
                      AppSegmentOption<ThemeMode>(
                        value: ThemeMode.light,
                        label: SettingsStrings.themeLight,
                      ),
                      AppSegmentOption<ThemeMode>(
                        value: ThemeMode.dark,
                        label: SettingsStrings.themeDark,
                      ),
                      AppSegmentOption<ThemeMode>(
                        value: ThemeMode.system,
                        label: SettingsStrings.themeSystem,
                      ),
                    ],
                    selected: settings.themeMode,
                    onChanged: onThemeChanged,
                  ),
                ],
              ),
            ),
            SettingsRow(
              label: SettingsStrings.defaultCountry,
              icon: AppIcons.globe,
              value: settings.defaultCountry,
              trailing: SettingsTrailing.none,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        const _Caption(text: SettingsStrings.moreCountries),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Search defaults
// -----------------------------------------------------------------------------

class _SearchDefaultsGroup extends StatelessWidget {
  const _SearchDefaultsGroup({
    required this.state,
    required this.onSources,
    required this.onMaxResults,
    required this.onDedupe,
    required this.onSkipSaved,
  });

  final SettingsState state;
  final VoidCallback onSources;
  final VoidCallback onMaxResults;
  final ValueChanged<bool> onDedupe;
  final ValueChanged<bool> onSkipSaved;

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: SettingsStrings.searchDefaults,
      children: <Widget>[
        SettingsRow(
          label: SettingsStrings.defaultSources,
          icon: AppIcons.layers,
          value: state.sourcesValue,
          onTap: onSources,
        ),
        SettingsRow(
          label: SettingsStrings.maxResults,
          icon: AppIcons.numbers,
          value: '${state.settings.maxResults}',
          isMonoValue: true,
          onTap: onMaxResults,
        ),
        ToggleRow(
          label: SettingsStrings.removeDuplicates,
          icon: AppIcons.copyStack,
          value: state.settings.dedupe,
          onChanged: onDedupe,
        ),
        ToggleRow(
          label: SettingsStrings.skipSaved,
          icon: AppIcons.saved,
          value: state.settings.skipSaved,
          onChanged: onSkipSaved,
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Data
// -----------------------------------------------------------------------------

class _DataGroup extends StatelessWidget {
  const _DataGroup({
    required this.state,
    required this.onExport,
    required this.onClearHistory,
    required this.onClearSaved,
    required this.onReset,
  });

  final SettingsState state;
  final VoidCallback onExport;
  final VoidCallback onClearHistory;
  final VoidCallback onClearSaved;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        SettingsGroup(
          title: SettingsStrings.dataStorage,
          children: <Widget>[
            SettingsRow(
              label: SettingsStrings.storageUsed,
              icon: AppIcons.database,
              value: state.storage.label,
              isMonoValue: true,
              trailing: SettingsTrailing.none,
            ),
            SettingsRow(
              label: SettingsStrings.exportAllSaved,
              icon: AppIcons.exportAll,
              onTap: onExport,
            ),
            SettingsRow(
              label: SettingsStrings.clearSearchHistory,
              icon: AppIcons.clearHistory,
              onTap: onClearHistory,
            ),
            SettingsRow(
              label: SettingsStrings.clearSavedLeads,
              icon: AppIcons.clearAll,
              onTap: onClearSaved,
            ),
            SettingsRow(
              label: SettingsStrings.resetSettings,
              icon: AppIcons.refresh,
              onTap: onReset,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        const _Caption(
          text: SettingsStrings.storedOnDeviceCaption,
          icon: AppIcons.lock,
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Privacy and ads (Free only)
// -----------------------------------------------------------------------------

class _PrivacyGroup extends StatelessWidget {
  const _PrivacyGroup({
    required this.state,
    required this.onPersonalization,
    required this.onResetAdId,
    required this.onPrivacyChoices,
  });

  final SettingsState state;
  final ValueChanged<bool> onPersonalization;
  final VoidCallback onResetAdId;
  final VoidCallback onPrivacyChoices;

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: SettingsStrings.privacyAds,
      children: <Widget>[
        ToggleRow(
          label: SettingsStrings.adPersonalization,
          icon: AppIcons.ad,
          subtitle: SettingsStrings.adPersonalizationNote,
          value: state.settings.adPersonalization,
          onChanged: onPersonalization,
        ),
        SettingsRow(
          label: SettingsStrings.resetAdId,
          icon: AppIcons.refresh,
          trailing: SettingsTrailing.external,
          onTap: onResetAdId,
        ),
        if (state.privacyOptionsRequired)
          SettingsRow(
            label: SettingsStrings.privacyChoices,
            icon: AppIcons.shield,
            onTap: onPrivacyChoices,
          ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Support
// -----------------------------------------------------------------------------

class _SupportGroup extends StatelessWidget {
  const _SupportGroup({required this.state, required this.controller});

  final SettingsState state;
  final SettingsController controller;

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: SettingsStrings.support,
      children: <Widget>[
        SettingsRow(
          label: SettingsStrings.rateApp,
          icon: AppIcons.rate,
          trailing: SettingsTrailing.external,
          onTap: controller.rate,
        ),
        SettingsRow(
          label: SettingsStrings.shareApp,
          icon: AppIcons.share,
          onTap: controller.share,
        ),
        SettingsRow(
          label: SettingsStrings.sendFeedback,
          icon: AppIcons.feedback,
          trailing: SettingsTrailing.external,
          onTap: controller.sendFeedback,
        ),
        SettingsRow(
          label: SettingsStrings.contactSupport,
          icon: AppIcons.support,
          value: AppLinks.supportEmail,
          isMonoValue: true,
          trailing: SettingsTrailing.external,
          onTap: controller.contactSupport,
        ),
        SettingsRow(
          label: SettingsStrings.helpFaq,
          icon: AppIcons.help,
          trailing: SettingsTrailing.external,
          onTap: controller.help,
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// About and legal
// -----------------------------------------------------------------------------

class _AboutGroup extends StatelessWidget {
  const _AboutGroup({
    required this.state,
    required this.onPrivacy,
    required this.onTerms,
    required this.onLicenses,
  });

  final SettingsState state;
  final VoidCallback onPrivacy;
  final VoidCallback onTerms;
  final VoidCallback onLicenses;

  @override
  Widget build(BuildContext context) {
    return SettingsGroup(
      title: SettingsStrings.aboutLegal,
      children: <Widget>[
        SettingsRow(
          label: SettingsStrings.privacyPolicy,
          icon: AppIcons.document,
          trailing: SettingsTrailing.external,
          onTap: onPrivacy,
        ),
        SettingsRow(
          label: SettingsStrings.termsOfUse,
          icon: AppIcons.balance,
          trailing: SettingsTrailing.external,
          onTap: onTerms,
        ),
        SettingsRow(
          label: SettingsStrings.licenses,
          icon: AppIcons.code,
          onTap: onLicenses,
        ),
        SettingsRow(
          label: SettingsStrings.appVersion,
          icon: AppIcons.version,
          value: state.appVersion,
          isMonoValue: true,
          trailing: SettingsTrailing.none,
        ),
      ],
    );
  }
}

// -----------------------------------------------------------------------------
// Shared pieces
// -----------------------------------------------------------------------------

class _IconTile extends StatelessWidget {
  const _IconTile({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.sm),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 16, color: colors.textPrimary),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption({required this.text, this.icon});

  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(icon, size: 14, color: colors.textMuted),
            const SizedBox(width: AppSpacing.xs),
          ],
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySm.copyWith(color: colors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Sheets
// -----------------------------------------------------------------------------

/// Multi-select default sources. Free sources select normally; a locked one
/// closes the sheet and opens the paywall with `sourceRequiresPro`.
class _DefaultSourcesSheet extends StatefulWidget {
  const _DefaultSourcesSheet({
    required this.initial,
    required this.gate,
    required this.onLocked,
  });

  final Set<LeadSource> initial;
  final FeatureGate gate;
  final ValueChanged<LockReason> onLocked;

  @override
  State<_DefaultSourcesSheet> createState() => _DefaultSourcesSheetState();
}

class _DefaultSourcesSheetState extends State<_DefaultSourcesSheet> {
  late final Set<LeadSource> _draft = <LeadSource>{...widget.initial};

  void _toggle(LeadSource source) {
    if (!widget.gate.canUseSource(source)) {
      widget.onLocked(LockReason.sourceRequiresPro);
      return;
    }
    setState(() {
      if (_draft.contains(source)) {
        if (_draft.length == 1) {
          return;
        }
        _draft.remove(source);
      } else {
        _draft.add(source);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final List<LeadSource> sources = <LeadSource>[
      LeadSource.maps,
      LeadSource.instagram,
      LeadSource.linkedin,
      LeadSource.facebook,
      LeadSource.x,
    ];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              SettingsStrings.defaultSources,
              style: AppTypography.titleSm.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final LeadSource source in sources)
              Semantics(
                button: true,
                selected: _draft.contains(source),
                label: widget.gate.canUseSource(source)
                    ? source.displayName
                    : '${source.displayName}, '
                          '${HomeStrings.lockedSourceSemantics}',
                child: InkWell(
                  onTap: () => _toggle(source),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            source.displayName,
                            style: AppTypography.bodyMd.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        if (!widget.gate.canUseSource(source))
                          const LockBadge()
                        else if (_draft.contains(source))
                          Icon(AppIcons.check, size: 20, color: colors.primary),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: CommonStrings.done,
              onPressed: () =>
                  Navigator.of(context).pop(Set<LeadSource>.of(_draft)),
            ),
          ],
        ),
      ),
    );
  }
}

/// The result-cap sheet. Locked caps close the sheet and open the paywall with
/// `maxResultsRequiresPro`; allowed caps apply immediately.
class _MaxResultsSheet extends StatelessWidget {
  const _MaxResultsSheet({
    required this.selected,
    required this.gate,
    required this.onLocked,
  });

  final int selected;
  final FeatureGate gate;
  final ValueChanged<LockReason> onLocked;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              SettingsStrings.maxResults,
              style: AppTypography.titleSm.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final MaxResultsOption option in gate.maxResultsOptions)
              Semantics(
                button: true,
                selected: option.value == selected,
                enabled: !option.isLocked,
                label: option.isLocked
                    ? '${option.value}, ${HomeStrings.lockedSourceSemantics}'
                    : '${option.value}',
                child: InkWell(
                  onTap: () {
                    if (option.isLocked) {
                      onLocked(LockReason.maxResultsRequiresPro);
                    } else {
                      Navigator.of(context).pop(option.value);
                    }
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            '${option.value}',
                            style: AppTypography.monoMd.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                        if (option.isLocked)
                          const LockBadge()
                        else if (option.value == selected)
                          Icon(AppIcons.check, size: 20, color: colors.primary),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
