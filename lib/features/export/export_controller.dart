import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/app_strings.dart';
import '../../domain/entitlements/entitlements.dart';
import '../../domain/entitlements/feature_gate.dart';
import '../../domain/export/export_file_name.dart';
import '../../domain/export/export_plan.dart';
import '../../domain/export/export_planner.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/contact_launcher.dart';
import '../../domain/repositories/export_service.dart';
import '../../domain/repositories/share_service.dart';
import 'export_preferences.dart';
import 'export_state.dart';
import 'lead_resolver.dart';

/// One-shot things the Export screen must do but the controller must not.
sealed class ExportUiEvent {
  const ExportUiEvent();
}

/// Show a snackbar with [text].
final class ExportMessage extends ExportUiEvent {
  const ExportMessage(this.text);

  final String text;
}

/// Open the paywall with [reason], leaving the selection untouched.
final class ExportOpenPro extends ExportUiEvent {
  const ExportOpenPro(this.reason);

  final LockReason reason;
}

/// The file was written; the page shows the success snackbar.
final class ExportSucceeded extends ExportUiEvent {
  const ExportSucceeded(this.result);

  final ExportResult result;
}

/// The file could not be written; the page offers Retry.
final class ExportFailed extends ExportUiEvent {
  const ExportFailed(this.error);

  final ExportException error;
}

/// Which Quick copy list was built.
enum ExportCopyKind { emails, phones }

/// The page should put [text] on the clipboard and confirm it.
final class ExportCopied extends ExportUiEvent {
  const ExportCopied({
    required this.kind,
    required this.text,
    required this.count,
  });

  final ExportCopyKind kind;
  final String text;
  final int count;
}

/// Drives one Export route.
///
/// Auto-disposed and scoped to its [ExportArgs]. It never touches a context, the
/// clipboard or the navigator: it emits events and the page performs them. The
/// plan is rebuilt only when a planning input changes, so typing a file name does
/// not re-walk a thousand leads.
class ExportController extends Notifier<ExportState> {
  ExportController(this.args);

  /// The route's typed extra.
  final ExportArgs args;

  final StreamController<ExportUiEvent> _events =
      StreamController<ExportUiEvent>.broadcast();

  bool _disposed = false;

  /// One-shot events; the page subscribes in `initState`.
  Stream<ExportUiEvent> get events => _events.stream;

  @override
  ExportState build() {
    ref.onDispose(() {
      _disposed = true;
      _events.close();
    });

    final ExportPreferences preferences = ref.read(exportPreferencesProvider);
    final FeatureGate gate = ref.read(featureGateProvider);
    final String fileName = ExportFileName.suggestion(
      args.title,
      ref.read(exportClockProvider)(),
    );

    ExportState initial = ExportState(
      args: args,
      gate: gate,
      scope: args.defaultScope,
      format: preferences.format,
      columns: _sanitizeColumns(preferences.columns, gate),
      fileName: fileName,
      fileNameError: ExportFileName.validate(fileName),
      removeDuplicates: preferences.removeDuplicates,
      skipNoContact: preferences.skipNoContact,
      headerRow: preferences.headerRow,
      plan: ExportPlan.empty(),
      isResolving: true,
    );
    initial = _withPlan(initial);
    unawaited(_loadLeads());

    // A plan change must not throw the screen's edits away; the gate and the
    // columns update live instead.
    ref.listen<AsyncValue<Entitlements>>(entitlementsProvider, (
      AsyncValue<Entitlements>? previous,
      AsyncValue<Entitlements> next,
    ) {
      final Entitlements? entitlements = next.value;
      if (entitlements == null) {
        return;
      }
      final FeatureGate updated = FeatureGate(entitlements);
      final Set<ExportColumn> columns = _sanitizeColumns(
        state.columns,
        updated,
      );
      state = _withPlan(state.copyWith(gate: updated, columns: columns));
      _savePreferences();
    });

    return initial;
  }

  // ---------------------------------------------------------------------------
  // Loading
  // ---------------------------------------------------------------------------

  Future<void> _loadLeads() async {
    final List<Lead> resolved = await ref
        .read(leadResolverProvider)
        .resolve(args.leadIds);
    if (_disposed) {
      return;
    }
    state = _withPlan(state.copyWith(leads: resolved, isResolving: false));
  }

  /// Rebuilds the plan from the current state.
  ExportState _withPlan(ExportState current) {
    final ExportPlan plan = ExportPlanner.plan(
      pool: current.leads,
      selectedIds: current.args.selectedIds,
      options: current.options,
    );
    return current.copyWith(plan: plan);
  }

  // ---------------------------------------------------------------------------
  // Scope, format, columns
  // ---------------------------------------------------------------------------

  /// Chooses a scope. \"Selected only\" with nothing selected changes nothing.
  void setScope(ExportScope scope) {
    if (scope == ExportScope.selectedOnly && state.selectedCount == 0) {
      _emit(const ExportMessage(ExportStrings.selectedOnlyDisabled));
      return;
    }
    if (scope == state.scope) {
      return;
    }
    state = _withPlan(state.copyWith(scope: scope));
  }

  /// Chooses a format. The columns keep their selection, so switching to VCF and
  /// back restores the user's chips.
  void setFormat(ExportFormat format) {
    if (format == state.format) {
      return;
    }
    if (!state.gate.canExport(format)) {
      _emit(const ExportMessage(ExportStrings.formatUnavailable));
      return;
    }
    state = _withPlan(state.copyWith(format: format));
    _savePreferences();
  }

  /// Flips one column chip.
  ///
  /// Social links is Pro-only on Free: its chip opens the paywall and the
  /// selection never changes. The last remaining column cannot be removed.
  void toggleColumn(ExportColumn column) {
    if (column == ExportColumn.socialLinks &&
        !state.gate.canViewSocialProfiles) {
      final LockReason? reason = state.gate.reasonForSocialProfiles;
      if (reason != null) {
        _emit(ExportOpenPro(reason));
      }
      return;
    }
    final Set<ExportColumn> next = <ExportColumn>{...state.columns};
    if (next.contains(column)) {
      if (next.length == 1) {
        _emit(const ExportMessage(ExportStrings.lastColumnRequired));
        return;
      }
      next.remove(column);
    } else {
      next.add(column);
    }
    state = _withPlan(state.copyWith(columns: next));
    _savePreferences();
  }

  /// Selects every column this plan allows.
  void selectAllColumns() {
    final Set<ExportColumn> next = <ExportColumn>{
      for (final ExportColumn column in ExportColumn.values)
        if (column != ExportColumn.socialLinks ||
            state.gate.canViewSocialProfiles)
          column,
    };
    state = _withPlan(state.copyWith(columns: next));
    _savePreferences();
  }

  // ---------------------------------------------------------------------------
  // File name and cleanup
  // ---------------------------------------------------------------------------

  /// Stores a typed file name, stripping the current extension first.
  ///
  /// The name may stay invalid: the error is shown under the field and Export is
  /// disabled until it is fixed.
  void setFileName(String raw) {
    final String stripped = ExportFileName.stripExtension(raw, state.format);
    final ExportFileNameError? error = ExportFileName.validate(stripped);
    state = error == null
        ? state.copyWith(fileName: stripped, clearFileNameError: true)
        : state.copyWith(fileName: stripped, fileNameError: error);
  }

  /// Flips \"Remove duplicates\".
  void toggleRemoveDuplicates() {
    state = _withPlan(
      state.copyWith(removeDuplicates: !state.removeDuplicates),
    );
    _savePreferences();
  }

  /// Flips \"Skip leads without contact info\".
  void toggleSkipNoContact() {
    state = _withPlan(state.copyWith(skipNoContact: !state.skipNoContact));
    _savePreferences();
  }

  /// Flips \"Add header row\"; CSV and Excel only.
  void toggleHeaderRow() {
    if (!state.format.supportsHeaderRow) {
      return;
    }
    state = _withPlan(state.copyWith(headerRow: !state.headerRow));
    _savePreferences();
  }

  // ---------------------------------------------------------------------------
  // Export, share, copy
  // ---------------------------------------------------------------------------

  /// Writes the file and reports success or failure.
  Future<void> export() => _runExport(share: false);

  /// Writes the file and opens the share sheet immediately.
  Future<void> share() => _runExport(share: true);

  Future<void> _runExport({required bool share}) async {
    if (!state.canExport) {
      return;
    }
    final ExportOptions options = state.options;
    final List<Lead> leads = state.plan.leads;
    state = state.copyWith(isExporting: true);

    try {
      final ExportResult result = await ref
          .read(exportServiceProvider)
          .export(leads, options);
      if (_disposed) {
        return;
      }
      state = state.copyWith(exportCount: state.exportCount + 1);
      ref.read(adPolicyProvider).recordUserAction();

      if (share) {
        final ShareService service = ref.read(shareServiceProvider);
        final ContactLaunchResult outcome = await service.shareFile(
          result.filePath,
          mimeTypeFor(result.format),
        );
        if (_disposed) {
          return;
        }
        switch (outcome) {
          case ContactLaunchResult.launched:
            break;
          case ContactLaunchResult.unavailable:
            _emit(const ExportMessage(ExportStrings.shareUnavailable));
          case ContactLaunchResult.failed:
            _emit(const ExportMessage(ExportStrings.shareFailed));
        }
      } else {
        _emit(ExportSucceeded(result));
      }
      state = state.copyWith(isExporting: false);
    } on ExportException catch (error) {
      if (_disposed) {
        return;
      }
      state = state.copyWith(isExporting: false);
      _emit(ExportFailed(error));
    } catch (error) {
      if (_disposed) {
        return;
      }
      state = state.copyWith(isExporting: false);
      _emit(
        ExportFailed(ExportException(ExportFailureKind.unknown, cause: error)),
      );
    }
  }

  /// Builds the unique email list for Quick copy.
  void copyEmails() {
    if (state.isExporting) {
      return;
    }
    final List<String> values = state.plan.uniqueEmails;
    if (values.isEmpty) {
      _emit(const ExportMessage(ExportStrings.nothingToCopy));
      return;
    }
    _emit(
      ExportCopied(
        kind: ExportCopyKind.emails,
        text: values.join('\n'),
        count: values.length,
      ),
    );
  }

  /// Builds the unique phone list for Quick copy.
  void copyPhones() {
    if (state.isExporting) {
      return;
    }
    final List<String> values = state.plan.uniquePhones;
    if (values.isEmpty) {
      _emit(const ExportMessage(ExportStrings.nothingToCopy));
      return;
    }
    _emit(
      ExportCopied(
        kind: ExportCopyKind.phones,
        text: values.join('\n'),
        count: values.length,
      ),
    );
  }

  /// Whether leaving may run an interstitial.
  ///
  /// True only after at least one successful export in this visit, so arriving
  /// and leaving without exporting never shows one.
  bool leave() => state.hasExported;

  /// The MIME type the share sheet needs for [format].
  static String mimeTypeFor(ExportFormat format) => switch (format) {
    ExportFormat.csv => 'text/csv',
    ExportFormat.xlsx =>
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    ExportFormat.pdf => 'application/pdf',
    ExportFormat.vcf => 'text/vcard',
  };

  Set<ExportColumn> _sanitizeColumns(
    Set<ExportColumn> columns,
    FeatureGate gate,
  ) {
    final Set<ExportColumn> next = <ExportColumn>{
      for (final ExportColumn column in columns)
        if (column != ExportColumn.socialLinks || gate.canViewSocialProfiles)
          column,
    };
    if (next.isEmpty) {
      next.add(ExportColumn.name);
    }
    return next;
  }

  void _savePreferences() {
    ref
        .read(exportPreferencesProvider.notifier)
        .save(
          format: state.format,
          columns: state.columns,
          removeDuplicates: state.removeDuplicates,
          skipNoContact: state.skipNoContact,
          headerRow: state.headerRow,
        );
  }

  void _emit(ExportUiEvent event) {
    if (!_events.isClosed) {
      _events.add(event);
    }
  }
}

/// One controller per Export route, alive only while the screen watches it.
final exportControllerProvider = NotifierProvider.autoDispose
    .family<ExportController, ExportState, ExportArgs>(ExportController.new);
