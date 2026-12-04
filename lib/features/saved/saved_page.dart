import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/relative_time.dart';
import '../../data/db/saved_data_repair.dart';
import '../../domain/entitlements/feature_gate.dart';
import '../../domain/leads/crm_rules.dart';
import '../../domain/models/models.dart';
import '../../domain/results/contact_rules.dart';
import '../../domain/saved/saved.dart';
import '../../shared/widgets/shared.dart';
import 'saved_controller.dart';
import 'saved_state.dart';

/// The Saved tab: the on-device CRM over a single saved query.
///
/// Every count on this screen comes from one [SavedSnapshot] produced by
/// `LeadRepository.watchSaved`, so the header pill, the list chips, the status
/// segments and the cards cannot disagree. The controller owns the rules; this
/// page renders them and performs the one-shot events it receives (snackbars,
/// dialogs, navigation) — never the other way round.
class SavedPage extends ConsumerStatefulWidget {
  const SavedPage({super.key});

  @override
  ConsumerState<SavedPage> createState() => _SavedPageState();
}

class _SavedPageState extends ConsumerState<SavedPage> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  StreamSubscription<SavedUiEvent>? _events;

  SavedController get _controller => ref.read(savedControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _events = _controller.events.listen(_handleEvent);
  }

  @override
  void dispose() {
    _events?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _handleEvent(SavedUiEvent event) async {
    if (!mounted) {
      return;
    }
    switch (event) {
      case SavedMessage(:final String text):
        _snack(text);
      case SavedOpenPro(:final LockReason reason):
        await AppNavigator.openPro(context, reason: reason);
      case SavedConfirmDeleteLeads(:final int count):
        await _confirmDeleteLeads(count);
      case SavedConfirmDeleteList(:final String listId):
        await _confirmDeleteList(listId);
      case SavedMarkContactedOffer(:final String leadId):
        _offerMarkContacted(leadId);
      case SavedOpenExport(:final ExportArgs args):
        await AppNavigator.openExport(context, args: args);
    }
  }

  void _snack(String text) {
    if (!mounted) {
      return;
    }
    // Remove rather than hide: the newest message (for example the
    // mark-contacted offer after a launch confirmation) must replace the
    // previous one immediately instead of queueing behind its exit animation.
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _confirmDeleteLeads(int count) async {
    final Object? answer = await showAppDialog(
      context,
      title: SavedStrings.deleteLeadsTitle(count),
      body: SavedStrings.deleteLeadsBody(count),
      actions: const <AppDialogAction>[
        AppDialogAction(label: CommonStrings.cancel),
        AppDialogAction(
          label: CommonStrings.delete,
          style: AppDialogActionStyle.primary,
          value: true,
        ),
      ],
    );
    if (answer == true && mounted) {
      await _controller.confirmDeleteSelected();
    }
  }

  Future<void> _confirmDeleteList(String listId) async {
    final SavedState state = ref.read(savedControllerProvider);
    LeadList? list;
    for (final LeadList candidate in state.lists) {
      if (candidate.id == listId) {
        list = candidate;
        break;
      }
    }
    if (list == null) {
      return;
    }
    final Object? answer = await showAppDialog(
      context,
      title: SavedStrings.deleteListTitle(list.name),
      body: SavedStrings.deleteListBody(state.snapshot.countForList(list.id)),
      actions: const <AppDialogAction>[
        AppDialogAction(label: CommonStrings.cancel),
        AppDialogAction(
          label: CommonStrings.delete,
          style: AppDialogActionStyle.primary,
          value: true,
        ),
      ],
    );
    if (answer == true && mounted) {
      await _controller.confirmDeleteList(listId);
    }
  }

  void _offerMarkContacted(String leadId) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text(SavedStrings.markContactedQuestion),
          action: SnackBarAction(
            label: SavedStrings.markAction,
            onPressed: () => _controller.markContacted(leadId),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final SavedState state = ref.watch(savedControllerProvider);
    final SavedController controller = _controller;
    final bool hasSelection = state.selectedIds.isNotEmpty;

    return PopScope(
      // Selection first, then the inline search, then the app's normal back.
      canPop: !hasSelection && !state.isSearchMode,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (didPop) {
          return;
        }
        if (hasSelection) {
          controller.clearSelection();
        } else if (state.isSearchMode) {
          _searchController.clear();
          controller.setSearchMode(false);
        }
      },
      child: Scaffold(
        backgroundColor: colors.canvas,
        appBar: state.isSearchMode
            ? _searchBar(controller, colors)
            : _topBar(state, controller),
        body: Stack(
          children: <Widget>[
            _body(state, controller, colors),
            if (hasSelection)
              Positioned(
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                bottom: AppSpacing.lg,
                child: SelectionActionBar(
                  selectedCount: state.selectedIds.length,
                  actions: <SelectionAction>[
                    SelectionAction(
                      icon: AppIcons.exportAll,
                      tooltip: SavedStrings.exportSelectedTooltip,
                      onTap: controller.exportSelected,
                    ),
                    SelectionAction(
                      icon: AppIcons.addToList,
                      tooltip: SavedStrings.addToListTooltip,
                      onTap: () => _openAddToListSheet(state, controller),
                    ),
                    SelectionAction(
                      icon: AppIcons.tag,
                      tooltip: SavedStrings.tagTooltip,
                      onTap: () => _openTagSheet(state, controller),
                    ),
                    SelectionAction(
                      icon: AppIcons.delete,
                      tooltip: SavedStrings.deleteTooltip,
                      isDestructive: true,
                      onTap: controller.requestDeleteSelected,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Top bar
  // ---------------------------------------------------------------------------

  PreferredSizeWidget _topBar(SavedState state, SavedController controller) {
    return AppTopBar.tab(
      title: SavedStrings.title,
      trailing: CountPill(
        count: state.snapshot.totalSaved,
        height: 28,
        minWidth: 32,
      ),
      actions: <Widget>[
        AppIconButton(
          icon: AppIcons.search,
          tooltip: SavedStrings.searchTooltip,
          onPressed: () {
            controller.setSearchMode(true);
            _searchFocus.requestFocus();
          },
        ),
        PopupMenuButton<_MoreAction>(
          icon: const Icon(AppIcons.more),
          tooltip: SavedStrings.moreTooltip,
          onSelected: (_MoreAction action) {
            switch (action) {
              case _MoreAction.selectAll:
                controller.selectAllVisible();
              case _MoreAction.exportVisible:
                controller.exportVisible();
              case _MoreAction.clearFilters:
                controller.clearFilters();
            }
          },
          itemBuilder: (BuildContext context) => <PopupMenuEntry<_MoreAction>>[
            PopupMenuItem<_MoreAction>(
              value: _MoreAction.selectAll,
              enabled: state.leads.isNotEmpty,
              child: const Text(SavedStrings.selectAll),
            ),
            PopupMenuItem<_MoreAction>(
              value: _MoreAction.exportVisible,
              enabled: state.leads.isNotEmpty,
              child: const Text(SavedStrings.exportVisible),
            ),
            if (state.query.hasExtraFilters)
              const PopupMenuItem<_MoreAction>(
                value: _MoreAction.clearFilters,
                child: Text(SavedStrings.clearFilters),
              ),
          ],
        ),
      ],
    );
  }

  PreferredSizeWidget _searchBar(SavedController controller, AppColors colors) {
    return AppBar(
      automaticallyImplyLeading: false,
      backgroundColor: colors.canvas,
      titleSpacing: AppSpacing.lg,
      title: AppTextField(
        controller: _searchController,
        focusNode: _searchFocus,
        hintText: SavedStrings.searchHint,
        leadingIcon: AppIcons.search,
        autofocus: true,
        semanticLabel: SavedStrings.searchHint,
        trailing: _searchController.text.isEmpty
            ? null
            : AppIconButton(
                icon: AppIcons.close,
                tooltip: SavedStrings.clearSearchTooltip,
                onPressed: () {
                  _searchController.clear();
                  controller.setText('');
                },
              ),
        onChanged: controller.setText,
      ),
      actions: <Widget>[
        AppIconButton(
          icon: AppIcons.close,
          tooltip: SavedStrings.closeSearchTooltip,
          onPressed: () {
            _searchController.clear();
            controller.setSearchMode(false);
          },
        ),
        const SizedBox(width: AppSpacing.sm),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Body
  // ---------------------------------------------------------------------------

  Widget _body(SavedState state, SavedController controller, AppColors colors) {
    if (state.phase == SavedPhase.failed) {
      return _storeFailedState();
    }
    final bool showSelectionBar = state.selectedIds.isNotEmpty;
    return CustomScrollView(
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (_limitNote(state, controller, colors) != null)
                _limitNote(state, controller, colors)!,
              _listsRow(state, controller),
              _statusControl(state, controller),
              _toolbar(state, controller, colors),
            ],
          ),
        ),
        if (state.phase == SavedPhase.loading)
          SliverList.builder(
            itemCount: 4,
            itemBuilder: (BuildContext context, int index) =>
                const _SkeletonCard(),
          )
        else if (state.leads.isEmpty)
          SliverToBoxAdapter(child: _emptyState(state, controller))
        else
          SliverPadding(
            padding: EdgeInsets.only(
              left: AppSpacing.lg,
              right: AppSpacing.lg,
              bottom: showSelectionBar ? 120 : AppSpacing.xxl,
            ),
            sliver: SliverList.separated(
              itemCount: state.leads.length,
              itemBuilder: (BuildContext context, int index) {
                final Lead lead = state.leads[index];
                return Consumer(
                  // One selector per card: selecting a lead rebuilds that card,
                  // not the whole list.
                  builder: (BuildContext context, WidgetRef ref, Widget? _) {
                    final bool isSelected = ref.watch(
                      savedControllerProvider.select(
                        (SavedState s) => s.selectedIds.contains(lead.id),
                      ),
                    );
                    return _card(
                      lead,
                      isSelected,
                      state.density,
                      controller,
                      colors,
                    );
                  },
                );
              },
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: AppSpacing.sm),
            ),
          ),
      ],
    );
  }

  Widget? _limitNote(
    SavedState state,
    SavedController controller,
    AppColors colors,
  ) {
    final int cap =
        ref.watch(featureGateProvider).entitlements.maxSavedLeads ?? 50;
    final String text;
    switch (state.limitState) {
      case SavedLimitState.unlimited:
      case SavedLimitState.ok:
        return null;
      case SavedLimitState.nearLimit:
        if (state.isLimitNoteDismissed) {
          return null;
        }
        text = SavedStrings.nearLimit(state.snapshot.totalSaved, cap);
      case SavedLimitState.atLimit:
        text = SavedStrings.atLimit(cap);
      case SavedLimitState.overLimit:
        text = SavedStrings.overLimit(cap);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: InfoNote(
        text: text,
        // The over-limit explanation is a full sentence: let it wrap fully.
        maxLines: 4,
        isEmphasized: state.limitState != SavedLimitState.nearLimit,
        actionLabel: SavedStrings.buyPro,
        onAction: () => AppNavigator.openPro(
          context,
          reason: LockReason.savedLeadLimitReached,
        ),
        onDismiss: state.limitState == SavedLimitState.nearLimit
            ? controller.dismissLimitNote
            : null,
      ),
    );
  }

  Widget _listsRow(SavedState state, SavedController controller) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: <Widget>[
          AppChip(
            label: SavedStrings.allChip,
            trailingCount: state.snapshot.totalSaved,
            isSelected: state.query.listId == null,
            onTap: () => controller.setList(null),
          ),
          for (final LeadList list in state.lists) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            Semantics(
              customSemanticsActions: <CustomSemanticsAction, VoidCallback>{
                const CustomSemanticsAction(
                  label: SavedStrings.listRename,
                ): () =>
                    _openListMenu(list),
                const CustomSemanticsAction(
                  label: SavedStrings.listDelete,
                ): () =>
                    _openListMenu(list),
              },
              child: GestureDetector(
                onLongPress: () => _openListMenu(list),
                child: AppChip(
                  label: list.name,
                  trailingCount: state.snapshot.countForList(list.id),
                  isSelected: state.query.listId == list.id,
                  onTap: () => controller.setList(list.id),
                ),
              ),
            ),
          ],
          const SizedBox(width: AppSpacing.sm),
          AppChip(
            label: SavedStrings.newList,
            leadingIcon: AppIcons.add,
            tone: AppChipTone.outlined,
            onTap: () => _openNewListSheet(state, controller),
          ),
        ],
      ),
    );
  }

  Widget _statusControl(SavedState state, SavedController controller) {
    final double scale = MediaQuery.textScalerOf(context).scale(1);
    final double width = MediaQuery.sizeOf(context).width;
    final List<(LeadStatus?, String)> options = <(LeadStatus?, String)>[
      (null, SavedStrings.allChip),
      for (final LeadStatus status in LeadStatus.values)
        (status, status.displayName),
    ];

    if (width < 420 || scale > 1.15) {
      // Five labels at the 13 px minimum cannot fit their fifth of the track
      // until 420 dp: the widest ("Contacted") measures 68 px and the segment
      // gives (width - 40) / 5 - 8 px. Every narrower width, and any text scale
      // above 1.15, gets the scrolling pill row instead of clipping.
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: <Widget>[
            for (final (LeadStatus?, String) option in options) ...<Widget>[
              if (option.$1 != null) const SizedBox(width: AppSpacing.sm),
              AppChip(
                label:
                    '${option.$2} ${state.snapshot.countForStatus(option.$1)}',
                isSelected: state.query.status == option.$1,
                onTap: () => controller.setStatus(option.$1),
              ),
            ],
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      child: AppSegmentedControl<LeadStatus?>(
        options: <AppSegmentOption<LeadStatus?>>[
          for (final (LeadStatus?, String) option in options)
            AppSegmentOption<LeadStatus?>(
              value: option.$1,
              label: option.$2,
              count: state.snapshot.countForStatus(option.$1),
            ),
        ],
        selected: state.query.status,
        onChanged: controller.setStatus,
      ),
    );
  }

  Widget _toolbar(
    SavedState state,
    SavedController controller,
    AppColors colors,
  ) {
    final bool allSelected =
        state.leads.isNotEmpty &&
        state.leads.every((Lead lead) => state.selectedIds.contains(lead.id));
    final int extraFilters = state.query.extraFilterCount;
    // Under 360 dp the full label ellipsised to "Sel…"; the short label keeps
    // it readable while the semantics label below stays "Select all".
    final bool useShortSelectAllLabel = MediaQuery.sizeOf(context).width < 360;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Semantics(
              label: SavedStrings.selectAll,
              checked: allSelected,
              child: InkWell(
                onTap: state.leads.isEmpty
                    ? null
                    : () => allSelected
                          ? controller.clearSelection()
                          : controller.selectAllVisible(),
                borderRadius: AppRadius.mdAll,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Row(
                      children: <Widget>[
                        AppCheckbox(
                          value: allSelected,
                          onChanged: state.leads.isEmpty
                              ? null
                              : (bool value) => value
                                    ? controller.selectAllVisible()
                                    : controller.clearSelection(),
                          semanticLabel: SavedStrings.selectAll,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            useShortSelectAllLabel
                                ? SavedStrings.allChip
                                : SavedStrings.selectAll,
                            key: const Key('saved-select-all-label'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelMd.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Flexible(child: _sortButton(state, controller, colors)),
          _FilterButton(
            count: extraFilters,
            onPressed: () => _openFilterSheet(state, controller),
          ),
          AppIconButton(
            icon: AppIcons.listView,
            tooltip: state.density == SavedDensity.comfortable
                ? SavedStrings.densityCompact
                : SavedStrings.densityComfortable,
            onPressed: () => controller.setDensity(
              state.density == SavedDensity.comfortable
                  ? SavedDensity.compact
                  : SavedDensity.comfortable,
            ),
          ),
        ],
      ),
    );
  }

  /// The sort button: icon and current name, or icon only (with the current
  /// sort in its tooltip) when the toolbar cannot fit both labels.
  Widget _sortButton(
    SavedState state,
    SavedController controller,
    AppColors colors,
  ) {
    final bool isCompact =
        MediaQuery.sizeOf(context).width < 380 ||
        MediaQuery.textScalerOf(context).scale(1) > 1.15;
    return PopupMenuButton<SavedSort>(
      tooltip: isCompact
          ? '${SavedStrings.sortTooltip}: ${_sortLabel(state.query.sort)}'
          : SavedStrings.sortTooltip,
      onSelected: controller.setSort,
      itemBuilder: (BuildContext context) => <PopupMenuEntry<SavedSort>>[
        for (final SavedSort sort in SavedSort.values)
          CheckedPopupMenuItem<SavedSort>(
            value: sort,
            checked: state.query.sort == sort,
            child: Text(_sortLabel(sort)),
          ),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48, minWidth: 44),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? AppSpacing.xs : AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(AppIcons.sort, size: 18, color: colors.textPrimary),
              if (!isCompact) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                Flexible(
                  child: Text(
                    _sortLabel(state.query.sort),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.labelMd.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// The store would not open: one calm explanation, two ways out.
  Widget _storeFailedState() {
    return Center(
      child: SingleChildScrollView(
        child: EmptyState(
          icon: AppIcons.warning,
          title: SavedStrings.storeFailedTitle,
          body: SavedStrings.storeFailedBody,
          actionLabel: SavedStrings.tryAgainAction,
          onAction: _retryStore,
          secondaryActionLabel: SavedStrings.resetSavedAction,
          onSecondaryAction: _confirmResetStore,
        ),
      ),
    );
  }

  /// Throws the database handle away and rebuilds the screen.
  void _retryStore() {
    unawaited(SavedDataRepair(ref).retry());
    ref.invalidate(savedControllerProvider);
  }

  Future<void> _confirmResetStore() async {
    final Object? answer = await showAppDialog(
      context,
      title: SavedStrings.resetSavedTitle,
      body: SavedStrings.resetSavedBody,
      actions: const <AppDialogAction>[
        AppDialogAction(label: CommonStrings.cancel),
        AppDialogAction(
          label: SavedStrings.resetSavedAction,
          style: AppDialogActionStyle.primary,
          value: true,
        ),
      ],
    );
    if (answer != true || !mounted) {
      return;
    }
    await SavedDataRepair(ref).reset();
    if (!mounted) {
      return;
    }
    ref.invalidate(savedControllerProvider);
  }

  Widget _emptyState(SavedState state, SavedController controller) {
    if (state.snapshot.totalSaved == 0) {
      return EmptyState(
        icon: AppIcons.savedOutline,
        title: SavedStrings.emptyTitle,
        body: SavedStrings.emptyBody,
        actionLabel: SavedStrings.emptyAction,
        onAction: () => AppNavigator.goToTab(context, AppRoutes.search),
      );
    }
    if (state.query.listId != null && !state.query.hasExtraFilters) {
      return EmptyState(
        icon: AppIcons.addToList,
        title: SavedStrings.listEmptyTitle,
        body: SavedStrings.listEmptyBody,
        actionLabel: SavedStrings.allChip,
        onAction: () => controller.setList(null),
      );
    }
    return EmptyState(
      icon: AppIcons.searchOff,
      title: SavedStrings.noResultsTitle,
      body: SavedStrings.noResultsBody,
      actionLabel: SavedStrings.clearFilters,
      onAction: controller.clearFilters,
    );
  }

  // ---------------------------------------------------------------------------
  // Card
  // ---------------------------------------------------------------------------

  Widget _card(
    Lead lead,
    bool isSelected,
    SavedDensity density,
    SavedController controller,
    AppColors colors,
  ) {
    final Widget status = StatusPill(label: lead.status.displayName);
    final DateTime? reminder = lead.reminderAt;
    final String? followUp = reminder == null
        ? null
        : MaterialLocalizations.of(context).formatMediumDate(reminder);
    final String? savedLabel = lead.savedAt == null
        ? null
        : '${SavedStrings.savedAtPrefix} ${relativeTime(lead.savedAt!)}';

    return LeadCard(
      key: ValueKey<String>(lead.id),
      lead: lead,
      isSelected: isSelected,
      showCheckbox: true,
      onCheckbox: (bool _) => controller.toggleSelect(lead.id),
      onTap: () => AppNavigator.goToLead(context, lead.id),
      onLongPress: () => controller.toggleSelect(lead.id),
      variant: density == SavedDensity.compact
          ? LeadCardVariant.compact
          : LeadCardVariant.saved,
      trailing: status,
      savedLabel: savedLabel,
      followUpLabel: followUp,
      isOverdue: reminder != null && reminder.isBefore(DateTime.now()),
      notePreview: lead.note,
      actions: density == SavedDensity.compact
          ? const <LeadCardAction>[]
          : <LeadCardAction>[
              LeadCardAction(
                icon: AppIcons.phone,
                label: ResultsStrings.callTooltip,
                onPressed: ContactRules.canCall(lead)
                    ? () => controller.call(lead.id)
                    : null,
              ),
              LeadCardAction(
                icon: AppIcons.whatsapp,
                label: ResultsStrings.whatsAppTooltip,
                onPressed: ContactRules.canWhatsApp(lead)
                    ? () => controller.whatsApp(lead.id)
                    : null,
              ),
              LeadCardAction(
                icon: AppIcons.email,
                label: ResultsStrings.emailTooltip,
                onPressed: ContactRules.canEmail(lead)
                    ? () => controller.email(lead.id)
                    : null,
              ),
            ],
    );
  }

  // ---------------------------------------------------------------------------
  // Sheets and menus
  // ---------------------------------------------------------------------------

  Future<void> _openListMenu(LeadList list) async {
    final _ListMenuAction? action = await showModalBottomSheet<_ListMenuAction>(
      context: context,
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(AppIcons.add),
              title: const Text(SavedStrings.listRename),
              onTap: () => Navigator.of(context).pop(_ListMenuAction.rename),
            ),
            ListTile(
              leading: const Icon(AppIcons.delete),
              title: const Text(SavedStrings.listDelete),
              onTap: () => Navigator.of(context).pop(_ListMenuAction.delete),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) {
      return;
    }
    switch (action) {
      case _ListMenuAction.rename:
        await _openRenameSheet(list);
      case _ListMenuAction.delete:
        _controller.requestDeleteList(list.id);
    }
  }

  Future<void> _openNewListSheet(
    SavedState state,
    SavedController controller,
  ) async {
    if (!ref.read(featureGateProvider).canCreateList(state.lists.length)) {
      await AppNavigator.openPro(context, reason: LockReason.listLimitReached);
      return;
    }
    await _openNameSheet(
      controller: controller,
      title: SavedStrings.newListTitle,
    );
  }

  Future<void> _openRenameSheet(LeadList list) async {
    final SavedController controller = _controller;
    await _openNameSheet(
      controller: controller,
      title: SavedStrings.renameListTitle,
      initialName: list.name,
      onSave: (String name) => controller.renameList(list.id, name),
    );
  }

  Future<void> _openNameSheet({
    required SavedController controller,
    required String title,
    String initialName = '',
    Future<bool> Function(String name)? onSave,
  }) async {
    final List<String> existing = ref
        .read(savedControllerProvider)
        .lists
        .map((LeadList list) => list.name)
        .toList();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => _NameSheet(
        title: title,
        initialName: initialName,
        existing: existing,
        submitLabel: onSave == null
            ? SavedStrings.createListAction
            : SavedStrings.saveAction,
        onSubmit: onSave ?? controller.createList,
      ),
    );
  }

  Future<void> _openAddToListSheet(
    SavedState state,
    SavedController controller,
  ) async {
    final Set<String> selected = state.selectedIds;
    if (selected.isEmpty) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      // The sheet lists every list plus "New list", which can be taller than the
      // sheet's maximum height on a small screen: scroll instead of overflowing.
      builder: (BuildContext sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  SavedStrings.addToListTitle,
                  style: AppTypography.titleSm.copyWith(
                    color: AppColors.of(sheetContext).textPrimary,
                  ),
                ),
              ),
              if (state.query.listId != null)
                ListTile(
                  leading: const Icon(AppIcons.close),
                  title: const Text(SavedStrings.removeFromListAction),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(controller.removeSelectedFromList());
                  },
                ),
              for (final LeadList list in state.lists)
                ListTile(
                  leading: const Icon(AppIcons.addToList),
                  title: Text(list.name),
                  subtitle: Text('${state.snapshot.countForList(list.id)}'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    unawaited(controller.addSelectedToList(list.id));
                  },
                ),
              ListTile(
                leading: const Icon(AppIcons.add),
                title: const Text(SavedStrings.newList),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  unawaited(_openNewListSheet(state, controller));
                },
              ),
              if (state.lists.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.lg),
                  child: Text(SavedStrings.addToListEmpty),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openTagSheet(
    SavedState state,
    SavedController controller,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) => _TagSheet(
        suggestions: state.allTags,
        onAdd: (String tag) => unawaited(controller.addTagToSelected(tag)),
        onRemove: (String tag) =>
            unawaited(controller.removeTagFromSelected(tag)),
      ),
    );
  }

  Future<void> _openFilterSheet(
    SavedState state,
    SavedController controller,
  ) async {
    final Set<String> tags = Set<String>.of(state.query.tags);
    FollowUpFilter followUp = state.query.followUp;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: AppSpacing.lg,
            right: AppSpacing.lg,
            top: AppSpacing.lg,
            bottom:
                MediaQuery.viewInsetsOf(sheetContext).bottom + AppSpacing.lg,
          ),
          child: StatefulBuilder(
            builder:
                (
                  BuildContext context,
                  void Function(void Function()) setSheetState,
                ) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        SavedStrings.filterTitle,
                        style: AppTypography.titleSm.copyWith(
                          color: AppColors.of(context).textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        SavedStrings.filterTags,
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      if (state.allTags.isEmpty)
                        const Text(SavedStrings.filterTagsEmpty)
                      else
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            for (final String tag in state.allTags)
                              AppChip(
                                label: tag,
                                size: AppChipSize.compact,
                                isSelected: tags.contains(tag),
                                showCheckWhenSelected: true,
                                onTap: () => setSheetState(() {
                                  if (!tags.remove(tag)) {
                                    tags.add(tag);
                                  }
                                }),
                              ),
                          ],
                        ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        SavedStrings.filterFollowUp,
                        style: AppTypography.labelMd.copyWith(
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      AppSegmentedControl<FollowUpFilter>(
                        options: const <AppSegmentOption<FollowUpFilter>>[
                          AppSegmentOption<FollowUpFilter>(
                            value: FollowUpFilter.any,
                            label: SavedStrings.followUpAny,
                          ),
                          AppSegmentOption<FollowUpFilter>(
                            value: FollowUpFilter.hasFollowUp,
                            label: SavedStrings.followUpHas,
                          ),
                          AppSegmentOption<FollowUpFilter>(
                            value: FollowUpFilter.overdue,
                            label: SavedStrings.followUpOverdue,
                          ),
                        ],
                        selected: followUp,
                        onChanged: (FollowUpFilter value) =>
                            setSheetState(() => followUp = value),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: AppButton(
                              label: SavedStrings.resetAction,
                              variant: AppButtonVariant.ghost,
                              onPressed: () {
                                Navigator.of(sheetContext).pop();
                                controller.setTags(const <String>{});
                                controller.setFollowUp(FollowUpFilter.any);
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: AppButton(
                              label: SavedStrings.applyAction,
                              onPressed: () {
                                Navigator.of(sheetContext).pop();
                                controller.setTags(tags);
                                controller.setFollowUp(followUp);
                              },
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
          ),
        );
      },
    );
  }

  String _sortLabel(SavedSort sort) => switch (sort) {
    SavedSort.recentlySaved => SavedStrings.sortRecentlySaved,
    SavedSort.nameAZ => SavedStrings.sortName,
    SavedSort.followUpSoonest => SavedStrings.sortFollowUp,
    SavedSort.status => SavedStrings.sortStatus,
    SavedSort.ratingHigh => SavedStrings.sortRating,
  };
}

/// Filter icon with an active-filter count badge.
class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        AppIconButton(
          icon: AppIcons.filters,
          tooltip: SavedStrings.filterTooltip,
          onPressed: onPressed,
        ),
        if (count > 0)
          Positioned(
            right: 0,
            top: 0,
            child: ExcludeSemantics(
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  '$count',
                  style: AppTypography.labelSm.copyWith(
                    color: colors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A static skeleton card that pulses unless animations are off.
class _SkeletonCard extends StatefulWidget {
  const _SkeletonCard();

  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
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
      height: 96,
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        0,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: AppRadius.lgAll,
        border: Border.all(color: colors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: AppRadius.mdAll,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Container(height: 12, width: 160, color: colors.border),
                  const SizedBox(height: AppSpacing.sm),
                  Container(height: 10, width: 100, color: colors.border),
                ],
              ),
            ),
          ],
        ),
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

enum _MoreAction { selectAll, exportVisible, clearFilters }

enum _ListMenuAction { rename, delete }

/// The create/rename list sheet. Owns its text controller so the field is never
/// used after disposal while the sheet animates closed.
class _NameSheet extends StatefulWidget {
  const _NameSheet({
    required this.title,
    required this.initialName,
    required this.existing,
    required this.submitLabel,
    required this.onSubmit,
  });

  final String title;
  final String initialName;
  final List<String> existing;
  final String submitLabel;
  final Future<bool> Function(String name) onSubmit;

  @override
  State<_NameSheet> createState() => _NameSheetState();
}

class _NameSheetState extends State<_NameSheet> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initialName,
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final String name = ListRules.normalize(_text.text);
    if (name.isEmpty) {
      return;
    }
    Navigator.of(context).pop();
    unawaited(widget.onSubmit(name));
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final String value = _text.text;
    final ListNameError? error = ListRules.validate(
      value,
      existing: widget.existing
          .where((String name) => name != widget.initialName)
          .toList(),
    );
    final bool canSave = error == null && value.trim().isNotEmpty;

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            widget.title,
            style: AppTypography.titleSm.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            controller: _text,
            autofocus: true,
            hintText: SavedStrings.newListHint,
            semanticLabel: widget.title,
            onChanged: (String _) => setState(() {}),
            onSubmitted: (String _) {
              if (canSave) {
                _submit();
              }
            },
          ),
          if (value.trim().isNotEmpty && error != null) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              _nameErrorText(error),
              style: AppTypography.bodySm.copyWith(color: colors.textMuted),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          AppButton(
            label: widget.submitLabel,
            onPressed: canSave ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// The bulk tag sheet: Add or Remove, free text, and suggestions from every tag
/// already in the store.
class _TagSheet extends StatefulWidget {
  const _TagSheet({
    required this.suggestions,
    required this.onAdd,
    required this.onRemove,
  });

  final List<String> suggestions;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  State<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends State<_TagSheet> {
  final TextEditingController _text = TextEditingController();
  bool _isAdding = true;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _apply(String tag) {
    final String value = CrmRules.normalizeTag(tag);
    if (value.isEmpty) {
      return;
    }
    Navigator.of(context).pop();
    if (_isAdding) {
      widget.onAdd(value);
    } else {
      widget.onRemove(value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppColors colors = AppColors.of(context);
    final String value = CrmRules.normalizeTag(_text.text);

    // The keyboard inset stays outside the scroll view, so a short viewport or a
    // long suggestion list scrolls instead of overflowing the sheet.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              SavedStrings.tagSheetTitle,
              style: AppTypography.titleSm.copyWith(color: colors.textPrimary),
            ),
            const SizedBox(height: AppSpacing.md),
            AppSegmentedControl<bool>(
              options: const <AppSegmentOption<bool>>[
                AppSegmentOption<bool>(
                  value: true,
                  label: SavedStrings.tagModeAdd,
                ),
                AppSegmentOption<bool>(
                  value: false,
                  label: SavedStrings.tagModeRemove,
                ),
              ],
              selected: _isAdding,
              onChanged: (bool value) => setState(() => _isAdding = value),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              controller: _text,
              hintText: SavedStrings.tagHint,
              onChanged: (String _) => setState(() {}),
              onSubmitted: _apply,
            ),
            if (widget.suggestions.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                SavedStrings.tagSuggestions,
                style: AppTypography.labelMd.copyWith(
                  color: colors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: <Widget>[
                  for (final String tag in widget.suggestions)
                    AppChip(
                      label: tag,
                      size: AppChipSize.compact,
                      onTap: () => _apply(tag),
                    ),
                ],
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: SavedStrings.applyAction,
              onPressed: value.isEmpty ? null : () => _apply(value),
            ),
          ],
        ),
      ),
    );
  }
}

String _nameErrorText(ListNameError error) => switch (error) {
  ListNameError.empty => SavedStrings.listNameEmpty,
  ListNameError.tooLong => SavedStrings.listNameTooLong,
  ListNameError.invalidCharacters => SavedStrings.listNameInvalid,
  ListNameError.duplicate => SavedStrings.listNameDuplicate,
};
