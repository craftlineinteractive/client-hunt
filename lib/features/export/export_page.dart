import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/app_icons.dart';
import '../../core/constants/app_strings.dart';
import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/ads/ad_policy.dart';
import '../../domain/export/export_file_name.dart';
import '../../domain/models/models.dart';
import '../../shared/widgets/shared.dart';
import 'export_controller.dart';
import 'export_state.dart';

/// The Export screen, pushed from Results, Saved or Settings.
///
/// It reads ids from its [ExportArgs], resolves them, and configures one file:
/// scope, format, columns, name, cleanup. Every number it shows — scope counts,
/// Quick copy counts, the summary and the estimate — comes from the same
/// `ExportPlan` the service receives, so the screen can never promise a different
/// file from the one written.
class ExportPage extends ConsumerStatefulWidget {
  const ExportPage({this.args, super.key});

  /// The route's typed extra, or null when the route was restored without one.
  final ExportArgs? args;

  /// The fallback args for a restored route: an empty pool, which shows the empty
  /// state instead of failing.
  static const ExportArgs emptyArgs = ExportArgs(
    title: 'leads',
    leadIds: <String>[],
  );

  /// Reads the route extra.
  static ExportArgs argsFrom(Object? extra) =>
      extra is ExportArgs ? extra : emptyArgs;

  @override
  ConsumerState<ExportPage> createState() => _ExportPageState();
}

class _ExportPageState extends ConsumerState<ExportPage> {
  late final ExportArgs _args;
  late final TextEditingController _fileNameController;
  StreamSubscription<ExportUiEvent>? _events;

  @override
  void initState() {
    super.initState();
    _args = widget.args ?? ExportPage.emptyArgs;
    final ExportState state = ref.read(exportControllerProvider(_args));
    _fileNameController = TextEditingController(text: state.fileName);
    _events = ref
        .read(exportControllerProvider(_args).notifier)
        .events
        .listen(_handleEvent);
  }

  @override
  void dispose() {
    _events?.cancel();
    _fileNameController.dispose();
    super.dispose();
  }

  ExportController get _controller =>
      ref.read(exportControllerProvider(_args).notifier);

  Future<void> _handleEvent(ExportUiEvent event) async {
    if (!mounted) {
      return;
    }
    switch (event) {
      case ExportMessage(:final String text):
        _showMessage(text);
      case ExportOpenPro(:final reason):
        await AppNavigator.openPro(context, reason: reason);
      case ExportSucceeded(:final result):
        _showMessage(
          ExportStrings.exportedToast(result.leadCount, result.fileName),
          action: SnackBarAction(
            label: ExportStrings.shareAction,
            onPressed: _controller.share,
          ),
        );
      case ExportFailed():
        _showMessage(
          ExportStrings.exportFailedBody,
          action: SnackBarAction(
            label: CommonStrings.retry,
            onPressed: _controller.export,
          ),
        );
      case ExportCopied(:final String text):
        await Clipboard.setData(ClipboardData(text: text));
        if (mounted) {
          _showMessage(ExportStrings.copiedToast);
        }
    }
  }

  void _showMessage(String text, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), action: action));
  }

  /// Leaves the screen. Only a visit with a successful export may run the exit
  /// interstitial, and the coordinator decides whether it actually shows.
  void _requestClose() {
    final bool shouldShowAd = _controller.leave();
    Navigator.of(context).pop();
    if (shouldShowAd) {
      unawaited(
        ref
            .read(adCoordinatorProvider)
            .maybeShowInterstitial(AdTrigger.exportFinished),
      );
    }
  }

  void _onFileNameChanged(String raw) {
    _controller.setFileName(raw);
    final String normalized = ref
        .read(exportControllerProvider(_args))
        .fileName;
    if (normalized != raw && _fileNameController.text != normalized) {
      _fileNameController.value = TextEditingValue(
        text: normalized,
        selection: TextSelection.collapsed(offset: normalized.length),
      );
    }
  }

  String? _fileNameErrorText(ExportFileNameError? error) => switch (error) {
    null => null,
    ExportFileNameError.empty => ExportStrings.fileNameEmpty,
    ExportFileNameError.tooLong => ExportStrings.fileNameTooLong,
    ExportFileNameError.invalidCharacters => ExportStrings.fileNameInvalid,
    ExportFileNameError.edgeDotOrSpace => ExportStrings.fileNameEdge,
    ExportFileNameError.reservedName => ExportStrings.fileNameReserved,
  };

  String _sizeLabel(int bytes) {
    if (bytes < 1024) {
      return ExportStrings.sizeUnder1Kb;
    }
    final int kb = (bytes / 1024).round();
    if (kb < 1024) {
      return ExportStrings.aboutSize(ExportStrings.sizeKb(kb));
    }
    final double mb = bytes / (1024 * 1024);
    return ExportStrings.aboutSize(ExportStrings.sizeMb(mb.toStringAsFixed(1)));
  }

  @override
  Widget build(BuildContext context) {
    final ExportState state = ref.watch(exportControllerProvider(_args));
    final AppColors colors = AppColors.of(context);

    final Widget body;
    if (state.isResolving && state.leads.isEmpty) {
      body = Center(
        child: Semantics(
          label: ExportStrings.progress,
          child: const CircularProgressIndicator(),
        ),
      );
    } else if (!state.hasLeads) {
      body = Center(
        child: EmptyState(
          icon: AppIcons.download,
          title: ExportStrings.emptyTitle,
          body: ExportStrings.emptyBody,
          actionLabel: ExportStrings.emptyAction,
          onAction: () => Navigator.of(context).maybePop(),
        ),
      );
    } else {
      body = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.xxl,
          ),
          children: <Widget>[
            _scopeCard(state),
            const SizedBox(height: AppSpacing.md),
            _formatCard(state),
            const SizedBox(height: AppSpacing.md),
            _columnsCard(state),
            const SizedBox(height: AppSpacing.md),
            _fileNameCard(state),
            const SizedBox(height: AppSpacing.md),
            _cleanupCard(state),
            const SizedBox(height: AppSpacing.md),
            _quickCopyCard(state),
            const SizedBox(height: AppSpacing.md),
            InfoNote(
              text: ExportStrings.summary(
                leads: state.plan.leadCount,
                columns: state.format.isContacts
                    ? null
                    : state.plan.columnCount,
                format: state.format.displayName,
                size: _sizeLabel(state.plan.estimatedBytes),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            ),
            const SizedBox(height: AppSpacing.xs),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
              child: Text(
                ExportStrings.legal,
                style: AppTypography.bodySm.copyWith(color: colors.textMuted),
              ),
            ),
          ],
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop) {
          _requestClose();
        }
      },
      child: Scaffold(
        backgroundColor: colors.canvas,
        appBar: AppTopBar.pushed(
          title: ExportStrings.title,
          subtitle: _args.leadIds.isEmpty
              ? null
              : ExportStrings.poolLine(_args.title, _args.leadIds.length),
          leadingIcon: AppIcons.close,
          onLeading: _requestClose,
        ),
        body: body,
        bottomNavigationBar: state.hasLeads
            ? BottomActionBar(
                primaryLabel: ExportStrings.exportLabel(
                  state.format.displayName,
                ),
                primaryIcon: AppIcons.download,
                onPrimary: state.canExport ? _controller.export : null,
                isPrimaryLoading: state.isExporting,
                secondaryIcon: AppIcons.share,
                secondaryTooltip: ExportStrings.shareTooltip,
                onSecondary: state.canExport ? _controller.share : null,
              )
            : null,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Cards
  // ---------------------------------------------------------------------------

  Widget _scopeCard(ExportState state) {
    return _card(
      title: ExportStrings.whatToExport,
      children: <Widget>[
        for (final ExportScope scope in ExportScope.values) ...<Widget>[
          if (scope != ExportScope.values.first)
            const SizedBox(height: AppSpacing.sm),
          RadioTile(
            title: scope.displayName,
            isSelected: state.scope == scope,
            trailingCount: state.countFor(scope),
            isEnabled:
                scope != ExportScope.selectedOnly || state.selectedCount > 0,
            onTap: () => _controller.setScope(scope),
          ),
        ],
      ],
    );
  }

  Widget _formatCard(ExportState state) {
    return _card(
      title: ExportStrings.format,
      children: <Widget>[
        LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            const double gap = AppSpacing.sm;
            final double tileWidth = (constraints.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: <Widget>[
                for (final ExportFormat format in ExportFormat.values)
                  SizedBox(
                    width: tileWidth,
                    child: SelectableTile(
                      title: format.displayName,
                      subtitle: format.fileExtension,
                      icon: _formatIcon(format),
                      isSelected: state.format == format,
                      onTap: () => _controller.setFormat(format),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _columnsCard(ExportState state) {
    final bool isVcf = state.format.isContacts;
    return _card(
      title: ExportStrings.columns,
      trailing: TextButton(
        onPressed: _controller.selectAllColumns,
        child: Text(
          ExportStrings.selectAll,
          style: AppTypography.labelMd.copyWith(
            color: AppColors.of(context).textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      children: <Widget>[
        if (isVcf) ...<Widget>[
          const InfoNote(
            text: ExportStrings.contactsInfo,
            padding: EdgeInsets.zero,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Wrap(
          spacing: AppSpacing.sm,
          children: <Widget>[
            for (final ExportColumn column in ExportColumn.values)
              AppChip(
                label: column.displayName,
                isSelected: state.columns.contains(column),
                isLocked:
                    column == ExportColumn.socialLinks &&
                    !state.gate.canViewSocialProfiles,
                showCheckWhenSelected: true,
                onTap: () => _controller.toggleColumn(column),
              ),
          ],
        ),
      ],
    );
  }

  Widget _fileNameCard(ExportState state) {
    final AppColors colors = AppColors.of(context);
    final String? error = _fileNameErrorText(state.fileNameError);
    return _card(
      title: ExportStrings.fileName,
      children: <Widget>[
        AppTextField(
          controller: _fileNameController,
          isMono: true,
          hintText: ExportStrings.fileNameHint,
          leadingIcon: AppIcons.file,
          onChanged: _onFileNameChanged,
          trailing: Padding(
            padding: const EdgeInsets.only(right: AppSpacing.md),
            child: Center(
              widthFactor: 1,
              child: Text(
                state.format.fileExtension,
                style: AppTypography.monoSm.copyWith(color: colors.textMuted),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Icon(AppIcons.info, size: 14, color: colors.textMuted),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                error ?? ExportStrings.fileNameHint,
                style: AppTypography.bodySm.copyWith(color: colors.textMuted),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _cleanupCard(ExportState state) {
    final AppColors colors = AppColors.of(context);
    return _card(
      title: ExportStrings.cleanup,
      padded: false,
      children: <Widget>[
        ToggleRow(
          label: ExportStrings.removeDuplicates,
          value: state.removeDuplicates,
          onChanged: (_) => _controller.toggleRemoveDuplicates(),
        ),
        Divider(height: 1, color: colors.divider),
        ToggleRow(
          label: ExportStrings.skipNoContact,
          value: state.skipNoContact,
          onChanged: (_) => _controller.toggleSkipNoContact(),
        ),
        Divider(height: 1, color: colors.divider),
        ToggleRow(
          label: ExportStrings.headerRow,
          subtitle: state.format.supportsHeaderRow
              ? null
              : ExportStrings.headerRowHint,
          value: state.headerRow,
          isEnabled: state.format.supportsHeaderRow,
          onChanged: (_) => _controller.toggleHeaderRow(),
        ),
      ],
    );
  }

  Widget _quickCopyCard(ExportState state) {
    return _card(
      title: ExportStrings.quickCopy,
      children: <Widget>[
        AppButton(
          label: ExportStrings.copyEmailsCount(state.emailCopyCount),
          icon: AppIcons.email,
          variant: AppButtonVariant.secondary,
          onPressed: state.emailCopyCount == 0 ? null : _controller.copyEmails,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: ExportStrings.copyPhonesCount(state.phoneCopyCount),
          icon: AppIcons.phone,
          variant: AppButtonVariant.secondary,
          onPressed: state.phoneCopyCount == 0 ? null : _controller.copyPhones,
        ),
        const SizedBox(height: AppSpacing.sm),
        const InfoNote(
          text: ExportStrings.copyCaption,
          padding: EdgeInsets.zero,
        ),
      ],
    );
  }

  /// A titled card with the mockup's uppercase overline.
  ///
  /// [padded] is false for the cleanup card, whose [ToggleRow]s bring their own
  /// horizontal padding while the card keeps the vertical frame.
  Widget _card({
    required String title,
    required List<Widget> children,
    Widget? trailing,
    bool padded = true,
  }) {
    final AppColors colors = AppColors.of(context);
    return AppCard(
      padding: padded
          ? const EdgeInsets.all(AppSpacing.md + 2)
          : const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: EdgeInsets.fromLTRB(
              padded ? 0 : AppSpacing.md,
              0,
              padded ? 0 : AppSpacing.md,
              0,
            ),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    style: AppTypography.labelSm.copyWith(
                      color: colors.textSecondary,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
          ),
          SizedBox(height: padded ? AppSpacing.sm + 2 : AppSpacing.xs),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: padded ? 0 : AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  static IconData _formatIcon(ExportFormat format) => switch (format) {
    ExportFormat.csv => AppIcons.file,
    ExportFormat.xlsx => AppIcons.table,
    ExportFormat.pdf => AppIcons.pdf,
    ExportFormat.vcf => AppIcons.contactFile,
  };
}
