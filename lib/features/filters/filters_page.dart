import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_icons.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/entitlements/feature_gate.dart';
import '../../domain/filters/filter_rules.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/shared.dart';
import 'filters_args.dart';
import 'filters_controller.dart';
import 'filters_state.dart';

/// The Filters screen, pushed from Home and Results.
///
/// Edits a sanitized draft; Apply pops with the draft and any other exit pops
/// with `null` (after confirming when there are unapplied changes). Every lock
/// comes from the live gate, so the screen never compares plans itself.
class FiltersPage extends ConsumerStatefulWidget {
  const FiltersPage({required this.args, super.key});

  /// The route's typed extra.
  final FiltersArgs args;

  /// Reads the route extra, falling back to defaults when the route was restored
  /// without one.
  static FiltersArgs argsFrom(Object? extra) => extra is FiltersArgs
      ? extra
      : const FiltersArgs(
          initial: SearchFilters.defaults,
          sources: <LeadSource>{LeadSource.maps},
        );

  @override
  ConsumerState<FiltersPage> createState() => _FiltersPageState();
}

class _FiltersPageState extends ConsumerState<FiltersPage> {
  @override
  void initState() {
    super.initState();
    final FiltersController controller = ref.read(
      filtersControllerProvider(widget.args).notifier,
    );
    controller.events.listen(_handleEvent);
  }

  FiltersController get _controller =>
      ref.read(filtersControllerProvider(widget.args).notifier);

  Future<void> _handleEvent(FiltersUiEvent event) async {
    if (!mounted) {
      return;
    }
    switch (event) {
      case FiltersMessage(:final String text):
        ScaffoldMessenger.of(context)
          ..removeCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(text)));
      case FiltersOpenPro(:final reason):
        await AppNavigator.openPro(context, reason: reason.name);
      case FiltersConfirmDiscard():
        await _confirmDiscard();
      case FiltersPop(:final SearchFilters? result):
        if (mounted) {
          Navigator.of(context).pop(result);
        }
    }
  }

  Future<void> _confirmDiscard() async {
    final Object? answer = await showAppDialog(
      context,
      title: FiltersStrings.discardTitle,
      body: FiltersStrings.discardBody,
      actions: const <AppDialogAction>[
        AppDialogAction(label: FiltersStrings.keepEditing),
        AppDialogAction(
          label: FiltersStrings.discardAction,
          style: AppDialogActionStyle.primary,
          value: true,
        ),
      ],
    );
    if (answer == true && mounted) {
      _controller.discard();
    }
  }

  void _openSortSheet(FiltersState state) {
    FocusScope.of(context).unfocus();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text(
                FiltersStrings.sortBy,
                style: AppTypography.titleSm.copyWith(
                  color: AppColors.of(sheetContext).textPrimary,
                ),
              ),
            ),
            for (final SortOption option in ResultsSortOptions.values)
              _SortRow(
                label: _sortLabel(option),
                isSelected: state.draft.sortBy == option,
                onTap: () {
                  _controller.setSort(option);
                  Navigator.of(sheetContext).pop();
                },
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final FiltersState state = ref.watch(
      filtersControllerProvider(widget.args),
    );
    final AppColors colors = AppColors.of(context);
    final bool isDefault = state.isDefault;
    final String caption = state.activeCount == 0
        ? FiltersStrings.noneActive
        : state.activeCount == 1
        ? FiltersStrings.oneActive
        : FiltersStrings.activeCount(state.activeCount);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          _controller.requestClose();
        }
      },
      child: Scaffold(
        backgroundColor: colors.canvas,
        appBar: AppTopBar.pushed(
          title: FiltersStrings.title,
          leadingIcon: AppIcons.close,
          onLeading: _controller.requestClose,
          actions: <Widget>[
            _ResetAction(onPressed: isDefault ? null : _controller.reset),
          ],
        ),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => FocusScope.of(context).unfocus(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            children: <Widget>[
              _section(
                icon: AppIcons.email,
                title: FiltersStrings.contact,
                children: <Widget>[
                  _toggle(
                    label: FiltersStrings.hasEmail,
                    value: state.draft.hasEmail,
                    onChanged: (_) =>
                        _controller.toggleContact(FiltersContactField.hasEmail),
                  ),
                  _toggle(
                    label: FiltersStrings.hasPhone,
                    value: state.draft.hasPhone,
                    onChanged: (_) =>
                        _controller.toggleContact(FiltersContactField.hasPhone),
                  ),
                  _toggle(
                    label: FiltersStrings.hasWebsite,
                    value: state.draft.hasWebsite,
                    onChanged: (_) => _controller.toggleContact(
                      FiltersContactField.hasWebsite,
                    ),
                  ),
                  _toggle(
                    label: FiltersStrings.hasWhatsApp,
                    value: state.draft.hasWhatsApp,
                    onChanged: (_) => _controller.toggleContact(
                      FiltersContactField.hasWhatsApp,
                    ),
                  ),
                  _toggle(
                    label: FiltersStrings.hasSocial,
                    value: state.draft.hasSocial,
                    onChanged: (_) => _controller.toggleContact(
                      FiltersContactField.hasSocial,
                    ),
                  ),
                  Opacity(
                    opacity: state.noWebsiteLockReason == null ? 1 : 0.4,
                    child: ToggleRow(
                      label: FiltersStrings.noWebsite,
                      subtitle: FiltersStrings.noWebsiteHint,
                      value: state.draft.noWebsite,
                      onChanged: (_) => _controller.toggleContact(
                        FiltersContactField.noWebsite,
                      ),
                      badge: state.noWebsiteLockReason == null
                          ? null
                          : const _LockBadge(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                icon: AppIcons.star,
                title: FiltersStrings.businessQuality,
                children: <Widget>[
                  if (state.showMapsOnlyNote) ...<Widget>[
                    const InfoNote(
                      text: FiltersStrings.mapsOnlyNote,
                      padding: EdgeInsets.zero,
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _label(FiltersStrings.minimumRating),
                  OptionPillRow<double>(
                    options: const <OptionPillOption<double>>[
                      OptionPillOption<double>(
                        value: 0,
                        label: FiltersStrings.any,
                      ),
                      OptionPillOption<double>(value: 3.0, label: '3.0+'),
                      OptionPillOption<double>(value: 3.5, label: '3.5+'),
                      OptionPillOption<double>(value: 4.0, label: '4.0+'),
                      OptionPillOption<double>(value: 4.5, label: '4.5+'),
                    ],
                    selected: state.draft.minRating ?? 0,
                    onChanged: (double value) =>
                        _controller.setMinRating(value == 0 ? null : value),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _label(FiltersStrings.minimumReviews),
                  OptionPillRow<int>(
                    options: const <OptionPillOption<int>>[
                      OptionPillOption<int>(
                        value: 0,
                        label: FiltersStrings.any,
                      ),
                      OptionPillOption<int>(value: 10, label: '10+'),
                      OptionPillOption<int>(value: 50, label: '50+'),
                      OptionPillOption<int>(value: 100, label: '100+'),
                    ],
                    selected: state.draft.minReviews ?? 0,
                    onChanged: (int value) =>
                        _controller.setMinReviews(value == 0 ? null : value),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _label(FiltersStrings.status),
                  AppSegmentedControl<OpenStatus>(
                    options: const <AppSegmentOption<OpenStatus>>[
                      AppSegmentOption<OpenStatus>(
                        value: OpenStatus.any,
                        label: FiltersStrings.any,
                      ),
                      AppSegmentOption<OpenStatus>(
                        value: OpenStatus.openNow,
                        label: FiltersStrings.openNow,
                      ),
                    ],
                    selected: state.draft.openStatus,
                    onChanged: _controller.setOpenStatus,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                icon: AppIcons.keywords,
                title: FiltersStrings.keywords,
                children: <Widget>[
                  _keywordField(
                    label: FiltersStrings.mustInclude,
                    semanticLabel: FiltersStrings.mustIncludeSemantic,
                    tags: state.draft.mustInclude,
                    error: state.includeError,
                    otherList: FiltersStrings.exclude,
                    target: KeywordTarget.include,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _keywordField(
                    label: FiltersStrings.exclude,
                    semanticLabel: FiltersStrings.excludeSemantic,
                    tags: state.draft.exclude,
                    error: state.excludeError,
                    otherList: FiltersStrings.mustInclude,
                    target: KeywordTarget.exclude,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                icon: AppIcons.location,
                title: FiltersStrings.area,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          FiltersStrings.country,
                          style: AppTypography.bodyMd.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Text(
                        kSupportedCountries.first,
                        style: AppTypography.bodyMd.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    FiltersStrings.countryCaption,
                    style: AppTypography.bodySm.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: <Widget>[
                      Expanded(child: _label(FiltersStrings.radius)),
                      _ValuePill(
                        label: FiltersStrings.radiusValue(state.draft.radiusKm),
                      ),
                    ],
                  ),
                  Semantics(
                    slider: true,
                    label: FiltersStrings.radius,
                    value: FiltersStrings.radiusValue(state.draft.radiusKm),
                    increasedValue: FiltersStrings.radiusValue(
                      (state.draft.radiusKm + 5).clamp(
                        kMinRadiusKm,
                        kMaxRadiusKm,
                      ),
                    ),
                    decreasedValue: FiltersStrings.radiusValue(
                      (state.draft.radiusKm - 5).clamp(
                        kMinRadiusKm,
                        kMaxRadiusKm,
                      ),
                    ),
                    onIncrease: () =>
                        _controller.setRadius(state.draft.radiusKm + 5),
                    onDecrease: () =>
                        _controller.setRadius(state.draft.radiusKm - 5),
                    child: Slider(
                      value: state.draft.radiusKm.toDouble(),
                      min: kMinRadiusKm.toDouble(),
                      max: kMaxRadiusKm.toDouble(),
                      divisions: kMaxRadiusKm - kMinRadiusKm,
                      label: FiltersStrings.radiusValue(state.draft.radiusKm),
                      onChanged: (double value) =>
                          _controller.setRadius(value.round()),
                    ),
                  ),
                  Text(
                    FiltersStrings.radiusNote,
                    style: AppTypography.bodySm.copyWith(
                      color: colors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                icon: AppIcons.results,
                title: FiltersStrings.results,
                children: <Widget>[
                  _label(FiltersStrings.searchDepth),
                  const SizedBox(height: AppSpacing.sm),
                  Opacity(
                    opacity: state.deepLockReason == null ? 1 : 0.4,
                    child: RadioTile(
                      title: FiltersStrings.fast,
                      subtitle: FiltersStrings.fastSubtitle,
                      isSelected: state.draft.depth == SearchDepth.fast,
                      onTap: () => _controller.setDepth(SearchDepth.fast),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Opacity(
                    opacity: state.deepLockReason == null ? 1 : 0.4,
                    child: RadioTile(
                      title: FiltersStrings.deep,
                      subtitle: FiltersStrings.deepSubtitle,
                      isSelected: state.draft.depth == SearchDepth.deep,
                      isLocked: state.deepLockReason != null,
                      badge: state.deepLockReason == null
                          ? null
                          : const _LockBadge(),
                      onTap: () => _controller.setDepth(SearchDepth.deep),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _label(FiltersStrings.maxResults),
                  const SizedBox(height: AppSpacing.sm),
                  OptionPillRow<int>(
                    options: <OptionPillOption<int>>[
                      for (final MaxResultsOption option
                          in state.maxResultsOptions)
                        OptionPillOption<int>(
                          value: option.value,
                          label: '${option.value}',
                          isLocked: option.isLocked,
                        ),
                    ],
                    selected: state.draft.maxResults,
                    onChanged: _controller.setMaxResults,
                    onLocked: _controller.setMaxResults,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _sortRow(state),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              _section(
                icon: AppIcons.clearance,
                title: FiltersStrings.cleanup,
                children: <Widget>[
                  _toggle(
                    label: FiltersStrings.removeDuplicates,
                    value: state.draft.dedupe,
                    onChanged: (_) =>
                        _controller.toggleCleanup(FiltersCleanupField.dedupe),
                  ),
                  _toggle(
                    label: FiltersStrings.skipSaved,
                    value: state.draft.skipSaved,
                    onChanged: (_) => _controller.toggleCleanup(
                      FiltersCleanupField.skipSaved,
                    ),
                  ),
                  _toggle(
                    label: FiltersStrings.removeInvalidPhones,
                    value: state.draft.removeInvalidPhones,
                    onChanged: (_) => _controller.toggleCleanup(
                      FiltersCleanupField.removeInvalidPhones,
                    ),
                  ),
                  _toggle(
                    label: FiltersStrings.groupByCity,
                    value: state.draft.groupByCity,
                    onChanged: (_) => _controller.toggleCleanup(
                      FiltersCleanupField.groupByCity,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
          ),
        ),
        bottomNavigationBar: BottomActionBar(
          caption: caption,
          captionIcon: AppIcons.filters,
          primaryLabel: FiltersStrings.applyFilters,
          primaryIcon: AppIcons.check,
          onPrimary: state.hasChanges ? _controller.apply : null,
        ),
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          SectionHeader(icon: icon, title: title),
          const SizedBox(height: AppSpacing.sm),
          ...children,
        ],
      ),
    );
  }

  Widget _toggle({
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ToggleRow(label: label, value: value, onChanged: onChanged);
  }

  Widget _label(String text) {
    final AppColors colors = AppColors.of(context);
    return Text(
      text,
      style: AppTypography.labelMd.copyWith(
        color: colors.textSecondary,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _keywordField({
    required String label,
    required String semanticLabel,
    required List<String> tags,
    required KeywordError? error,
    required String otherList,
    required KeywordTarget target,
  }) {
    final AppColors colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: _label(label)),
            Text(
              FiltersStrings.keywordCount(tags.length),
              style: AppTypography.monoSm.copyWith(color: colors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        TagInput(
          tags: tags,
          hintText: FiltersStrings.keywordHint,
          semanticLabel: semanticLabel,
          onAdd: (String raw) => _controller.addKeyword(target, raw),
          onRemove: (String keyword) =>
              _controller.removeKeyword(target, keyword),
        ),
        if (error != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Icon(AppIcons.info, size: 14, color: colors.textSecondary),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  _keywordErrorText(error, otherList),
                  style: AppTypography.bodySm.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String _keywordErrorText(KeywordError error, String otherList) =>
      switch (error) {
        KeywordError.empty => FiltersStrings.keywordEmpty,
        KeywordError.tooShort => FiltersStrings.keywordTooShort,
        KeywordError.tooLong => FiltersStrings.keywordTooLong,
        KeywordError.invalidCharacters => FiltersStrings.keywordInvalid,
        KeywordError.tooMany => FiltersStrings.keywordTooMany,
        KeywordError.duplicate => FiltersStrings.keywordDuplicate,
        KeywordError.inOtherList => FiltersStrings.keywordInOther(otherList),
      };

  Widget _sortRow(FiltersState state) {
    final AppColors colors = AppColors.of(context);
    return Semantics(
      button: true,
      label: '${FiltersStrings.sortBy}: ${_sortLabel(state.draft.sortBy)}',
      child: InkWell(
        onTap: () => _openSortSheet(state),
        borderRadius: AppRadius.mdAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    FiltersStrings.sortBy,
                    style: AppTypography.bodyMd.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Text(
                  _sortLabel(state.draft.sortBy),
                  style: AppTypography.bodySm.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(AppIcons.chevronRight, size: 18, color: colors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _sortLabel(SortOption option) => switch (option) {
  SortOption.relevance => FiltersStrings.sortRelevance,
  SortOption.rating => FiltersStrings.sortRating,
  SortOption.reviews => FiltersStrings.sortReviews,
  SortOption.newest => ResultsStrings.sortNewest,
  SortOption.name => FiltersStrings.sortNameAZ,
};

/// The sort menu's options, in display order.
abstract final class ResultsSortOptions {
  static const List<SortOption> values = <SortOption>[
    SortOption.relevance,
    SortOption.rating,
    SortOption.reviews,
    SortOption.name,
  ];
}

/// The Reset text action. Disabled (muted) when the draft is already default.
class _ResetAction extends StatelessWidget {
  const _ResetAction({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: colors.textSecondary,
      ),
      child: Text(
        FiltersStrings.resetAction,
        style: AppTypography.labelMd.copyWith(
          color: onPressed == null ? colors.textMuted : colors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _SortRow extends StatelessWidget {
  const _SortRow({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Semantics(
      button: true,
      selected: isSelected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    label,
                    style: AppTypography.bodyMd.copyWith(
                      color: colors.textPrimary,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ),
                if (isSelected)
                  Icon(AppIcons.check, size: 18, color: colors.textPrimary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The padlock + Pro badge on a locked control.
class _LockBadge extends StatelessWidget {
  const _LockBadge();

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(AppIcons.lock, size: 14, color: colors.textSecondary),
        const SizedBox(width: AppSpacing.xs),
        const ProBadge(),
      ],
    );
  }
}

/// The mono value pill beside a control label ("25 km").
class _ValuePill extends StatelessWidget {
  const _ValuePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.smAll,
        border: Border.all(color: colors.border),
      ),
      child: Text(
        label,
        style: AppTypography.monoSm.copyWith(color: colors.textPrimary),
      ),
    );
  }
}
