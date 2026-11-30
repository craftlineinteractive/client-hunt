import '../models/contact_point.dart';
import '../models/export_options.dart';
import '../models/lead.dart';
import '../models/lead_source.dart';
import 'cell_safety.dart';
import 'contact_lists.dart';
import 'export_plan.dart';
import 'export_size_estimator.dart';
import 'export_table.dart';
import 'lead_signature.dart';

/// Turns a pool of leads and the screen's options into a ready-to-write plan.
///
/// The order of operations is part of the contract:
///
/// 1. **Scope** — all, selected, only-with-email or only-with-phone, always in
///    the caller's display order.
/// 2. **Remove duplicates** — first lead wins per [LeadSignature].
/// 3. **Skip leads without contact info** — after de-duplication, so the count
///    the user sees is the number actually dropped.
/// 4. **Columns** — VCF ignores them and writes the five contact fields; every
///    other format writes only the selected columns, in enum order.
/// 5. **Cells and safety** — multi-value cells are joined with `; `, sources with
///    `, `, and text cells are escaped for spreadsheets only.
abstract final class ExportPlanner {
  /// The contact fields a VCF always carries.
  static const Set<ExportColumn> contactColumns = <ExportColumn>{
    ExportColumn.name,
    ExportColumn.phone,
    ExportColumn.email,
    ExportColumn.website,
    ExportColumn.address,
  };

  /// Plans [pool] with [selectedIds] and [options].
  static ExportPlan plan({
    required List<Lead> pool,
    required List<String> selectedIds,
    required ExportOptions options,
  }) {
    final Set<String> selected = selectedIds.toSet();
    Iterable<Lead> leads = switch (options.scope) {
      ExportScope.allLeads => pool,
      ExportScope.selectedOnly => pool.where(
        (Lead lead) => selected.contains(lead.id),
      ),
      ExportScope.onlyWithEmail => pool.where((Lead lead) => lead.hasEmail),
      ExportScope.onlyWithPhone => pool.where((Lead lead) => lead.hasPhone),
    };

    int skippedDuplicates = 0;
    if (options.removeDuplicates) {
      final Set<String> seen = <String>{};
      final List<Lead> unique = <Lead>[];
      for (final Lead lead in leads) {
        if (seen.add(LeadSignature.of(lead))) {
          unique.add(lead);
        } else {
          skippedDuplicates++;
        }
      }
      leads = unique;
    }

    int droppedNoContact = 0;
    if (options.skipNoContact) {
      final List<Lead> withContact = <Lead>[];
      for (final Lead lead in leads) {
        if (lead.hasContactInfo) {
          withContact.add(lead);
        } else {
          droppedNoContact++;
        }
      }
      leads = withContact;
    }

    final List<Lead> included = List<Lead>.unmodifiable(leads);
    final Set<ExportColumn> columns = options.format.isContacts
        ? contactColumns
        : <ExportColumn>{
            for (final ExportColumn column in ExportColumn.values)
              if (options.columns.contains(column)) column,
          };
    final List<ExportColumn> orderedColumns = <ExportColumn>[
      for (final ExportColumn column in ExportColumn.values)
        if (columns.contains(column)) column,
    ];
    final bool hasHeader =
        options.format.supportsHeaderRow && options.headerRow;
    final bool isSpreadsheet =
        options.format == ExportFormat.csv ||
        options.format == ExportFormat.xlsx;

    final ExportTable table = ExportTable(
      headers: hasHeader
          ? <String>[
              for (final ExportColumn column in orderedColumns)
                column.displayName,
            ]
          : const <String>[],
      rows: <List<String>>[
        for (final Lead lead in included)
          <String>[
            for (final ExportColumn column in orderedColumns)
              if (isSpreadsheet)
                _spreadsheetValue(lead, column)
              else
                _value(lead, column),
          ],
      ],
    );

    return ExportPlan(
      table: table,
      format: options.format,
      columns: columns,
      leads: included,
      estimatedBytes: ExportSizeEstimator.estimate(table, options.format),
      skippedDuplicates: skippedDuplicates,
      droppedNoContact: droppedNoContact,
      uniqueEmails: ContactLists.uniqueEmails(included),
      uniquePhones: ContactLists.uniquePhones(included),
    );
  }

  /// A cell safe for a spreadsheet.
  ///
  /// A Phone column escapes each number on its own, so a list that begins with
  /// `+91` keeps its numbers while a value that really looks like a formula is
  /// still prefixed. Rating and Reviews are numbers and are left alone.
  static String _spreadsheetValue(Lead lead, ExportColumn column) {
    if (column == ExportColumn.phone) {
      return _join(
        lead.phones.map(
          (PhoneContact phone) =>
              CellSafety.escape(phone.value, isPhoneColumn: true),
        ),
      );
    }
    return CellSafety.escape(
      _value(lead, column),
      isNumeric:
          column == ExportColumn.rating || column == ExportColumn.reviews,
    );
  }

  static String _value(Lead lead, ExportColumn column) {
    return switch (column) {
      ExportColumn.name => lead.name,
      ExportColumn.phone => _join(lead.phones.map((PhoneContact p) => p.value)),
      ExportColumn.email => _join(lead.emails.map((EmailContact e) => e.value)),
      ExportColumn.website => lead.website ?? '',
      ExportColumn.address => _address(lead),
      ExportColumn.category => lead.category,
      ExportColumn.rating => lead.rating?.toString() ?? '',
      ExportColumn.reviews => lead.reviewCount?.toString() ?? '',
      ExportColumn.source => _sources(lead),
      ExportColumn.socialLinks => _socialLinks(lead),
      ExportColumn.notes => lead.note,
      ExportColumn.tags => _join(lead.tags),
      ExportColumn.status => lead.status.displayName,
    };
  }

  /// Street address, area, city and state, without repeating an identical part.
  static String _address(Lead lead) {
    final List<String> parts = <String>[];
    for (final String raw in <String>[
      lead.address,
      lead.area,
      lead.city,
      lead.state,
    ]) {
      final String part = raw.trim();
      if (part.isNotEmpty && !parts.contains(part)) {
        parts.add(part);
      }
    }
    return parts.join(', ');
  }

  /// Source names in enum order, comma-separated.
  static String _sources(Lead lead) {
    return <String>[
      for (final LeadSource source in LeadSource.values)
        if (lead.sources.contains(source)) source.displayName,
    ].join(', ');
  }

  /// Social profile URLs in source order, so the column is deterministic.
  static String _socialLinks(Lead lead) {
    return _join(<String>[
      for (final LeadSource source in LeadSource.values)
        if (lead.socialLinks[source] != null) lead.socialLinks[source]!,
    ]);
  }

  static String _join(Iterable<String> raw) {
    final List<String> values = <String>[
      for (final String value in raw)
        if (value.trim().isNotEmpty) value.trim(),
    ];
    return values.join('; ');
  }
}
