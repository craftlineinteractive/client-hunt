import 'package:flutter/foundation.dart';

import '../models/export_options.dart';
import '../models/lead.dart';
import 'export_table.dart';

/// Everything a writer needs for one export.
///
/// Produced only by `ExportPlanner`, so the scope, cleanup, column and escaping
/// rules are applied once and the screen can show the same numbers the file will
/// contain: [leadCount], [columnCount] and [estimatedBytes].
@immutable
class ExportPlan {
  const ExportPlan({
    required this.table,
    required this.format,
    required this.columns,
    required this.leads,
    required this.estimatedBytes,
    this.skippedDuplicates = 0,
    this.droppedNoContact = 0,
    this.uniqueEmails = const <String>[],
    this.uniquePhones = const <String>[],
  });

  /// The rows and header to write.
  final ExportTable table;

  /// The chosen format.
  final ExportFormat format;

  /// Columns written, in display order. VCF always uses its contact columns.
  final Set<ExportColumn> columns;

  /// Leads included after scope and cleanup, in display order.
  final List<Lead> leads;

  /// Estimated file size in bytes.
  final int estimatedBytes;

  /// Leads dropped because an earlier lead had the same signature.
  final int skippedDuplicates;

  /// Leads dropped because they have neither an email nor a phone.
  final int droppedNoContact;

  /// Distinct emails across [leads], for Quick copy.
  final List<String> uniqueEmails;

  /// Distinct phone numbers across [leads], for Quick copy.
  final List<String> uniquePhones;

  /// Number of leads written.
  int get leadCount => leads.length;

  /// Number of columns written.
  int get columnCount => columns.length;

  /// True when the export has nothing to write.
  bool get isEmpty => leads.isEmpty;

  /// A plan with no leads, used before the pool resolves.
  static ExportPlan empty({
    ExportFormat format = ExportFormat.csv,
    Set<ExportColumn> columns = kDefaultExportColumns,
  }) {
    return ExportPlan(
      table: const ExportTable(rows: <List<String>>[]),
      format: format,
      columns: columns,
      leads: const <Lead>[],
      estimatedBytes: 0,
    );
  }

  @override
  String toString() =>
      'ExportPlan($leadCount leads, $columnCount columns, $format)';
}
