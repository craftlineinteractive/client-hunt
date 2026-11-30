import 'package:flutter/foundation.dart';

import '../../domain/entitlements/feature_gate.dart';
import '../../domain/export/export_file_name.dart';
import '../../domain/export/export_plan.dart';
import '../../domain/models/models.dart';

/// Everything the Export screen holds.
///
/// [leads] is the resolved pool, in display order; [plan] is the same list after
/// scope and cleanup with the cells already built. The screen shows the plan's
/// numbers, so the summary can never disagree with the file.
@immutable
class ExportState {
  const ExportState({
    required this.args,
    required this.gate,
    required this.scope,
    required this.format,
    required this.columns,
    required this.fileName,
    required this.removeDuplicates,
    required this.skipNoContact,
    required this.headerRow,
    required this.plan,
    this.leads = const <Lead>[],
    this.isResolving = false,
    this.isExporting = false,
    this.exportCount = 0,
    this.fileNameError,
  });

  /// The route's typed extra.
  final ExportArgs args;

  /// The live plan, read from the entitlements stream.
  final FeatureGate gate;

  /// The resolved pool, in display order.
  final List<Lead> leads;

  /// True while ids are being resolved from the session and saved store.
  final bool isResolving;

  /// Current scope.
  final ExportScope scope;

  /// Current format.
  final ExportFormat format;

  /// Selected columns. VCF ignores this set but keeps it for the next format.
  final Set<ExportColumn> columns;

  /// File name without extension.
  final String fileName;

  /// The first rule [fileName] breaks, or null when it is usable.
  final ExportFileNameError? fileNameError;

  /// Merge duplicate leads before writing.
  final bool removeDuplicates;

  /// Drop leads with neither an email nor a phone.
  final bool skipNoContact;

  /// Write a header row (CSV and Excel only).
  final bool headerRow;

  /// The included leads, their rows and the estimate.
  final ExportPlan plan;

  /// True while an export or share is running.
  final bool isExporting;

  /// Successful exports this visit; decides the exit interstitial.
  final int exportCount;

  /// The screen's options, built from the current state.
  ExportOptions get options => ExportOptions(
    scope: scope,
    format: format,
    columns: columns,
    fileName: fileName.trim(),
    removeDuplicates: removeDuplicates,
    skipNoContact: skipNoContact,
    headerRow: headerRow,
  );

  /// Number of leads in the pool. Before resolution the route's own count is
  /// used, so the scope rows are right on the first frame.
  int get poolCount => isResolving ? args.poolCount : leads.length;

  /// Number of selected leads in the pool.
  int get selectedCount {
    if (isResolving) {
      return args.selectionCount;
    }
    if (args.selectedIds.isEmpty) {
      return 0;
    }
    final Set<String> selected = args.selectedIds.toSet();
    return leads.where((Lead lead) => selected.contains(lead.id)).length;
  }

  /// Number of pool leads with an email.
  int get withEmailCount => isResolving
      ? args.withEmail
      : leads.where((Lead lead) => lead.hasEmail).length;

  /// Number of pool leads with a phone.
  int get withPhoneCount => isResolving
      ? args.withPhone
      : leads.where((Lead lead) => lead.hasPhone).length;

  /// The count shown beside one scope row.
  int countFor(ExportScope scope) => switch (scope) {
    ExportScope.allLeads => poolCount,
    ExportScope.selectedOnly => selectedCount,
    ExportScope.onlyWithEmail => withEmailCount,
    ExportScope.onlyWithPhone => withPhoneCount,
  };

  /// True when there is something to write.
  bool get hasLeads => plan.leadCount > 0;

  /// True when the Export button may run.
  bool get canExport =>
      !isResolving && !isExporting && hasLeads && fileNameError == null;

  /// Distinct emails available to Quick copy.
  int get emailCopyCount => plan.uniqueEmails.length;

  /// Distinct phones available to Quick copy.
  int get phoneCopyCount => plan.uniquePhones.length;

  /// True when at least one export succeeded; the exit interstitial checks it.
  bool get hasExported => exportCount > 0;

  /// A copy with selected fields replaced.
  ///
  /// [fileNameError] is nullable on purpose: pass [clearFileNameError] to clear
  /// it instead of leaving the previous error in place.
  ExportState copyWith({
    ExportArgs? args,
    FeatureGate? gate,
    List<Lead>? leads,
    bool? isResolving,
    ExportScope? scope,
    ExportFormat? format,
    Set<ExportColumn>? columns,
    String? fileName,
    ExportFileNameError? fileNameError,
    bool clearFileNameError = false,
    bool? removeDuplicates,
    bool? skipNoContact,
    bool? headerRow,
    ExportPlan? plan,
    bool? isExporting,
    int? exportCount,
  }) {
    return ExportState(
      args: args ?? this.args,
      gate: gate ?? this.gate,
      leads: leads ?? this.leads,
      isResolving: isResolving ?? this.isResolving,
      scope: scope ?? this.scope,
      format: format ?? this.format,
      columns: columns ?? this.columns,
      fileName: fileName ?? this.fileName,
      fileNameError: clearFileNameError
          ? null
          : (fileNameError ?? this.fileNameError),
      removeDuplicates: removeDuplicates ?? this.removeDuplicates,
      skipNoContact: skipNoContact ?? this.skipNoContact,
      headerRow: headerRow ?? this.headerRow,
      plan: plan ?? this.plan,
      isExporting: isExporting ?? this.isExporting,
      exportCount: exportCount ?? this.exportCount,
    );
  }

  @override
  String toString() =>
      'ExportState(${plan.leadCount} leads, $format, ${columns.length} columns)';
}
