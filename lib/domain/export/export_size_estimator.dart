import 'dart:convert';

import '../models/export_options.dart';
import 'export_table.dart';

/// Estimates how large a file will be, for the "about 12 KB" summary.
///
/// It is an estimate, never a promise: the real writers in prompt E add their own
/// encoding, metadata and compression. The model is deliberately simple and
/// deterministic so a test can pin it:
///
/// * **CSV** — UTF-8 bytes of every cell, one comma between cells, `\r\n` per row;
/// * **Excel** — the same text compressed into the workbook, plus the ZIP
///   container and workbook metadata;
/// * **PDF** — a fixed document overhead plus a per-row and per-cell cost;
/// * **VCF** — the contact fields per card plus the vCard property names.
abstract final class ExportSizeEstimator {
  /// The number of bytes [table] will probably take as [format].
  static int estimate(ExportTable table, ExportFormat format) {
    final int textBytes = _textBytes(table);
    return switch (format) {
      ExportFormat.csv => textBytes,
      // A workbook is a ZIP of XML; the shared strings compress well, but the
      // container and workbook parts add a fixed cost.
      ExportFormat.xlsx => (textBytes * 0.35).round() + 2200,
      ExportFormat.pdf => 1800 + table.rowCount * 40 + table.columnCount * 6,
      ExportFormat.vcf => 1600 + table.rowCount * 145 + textBytes ~/ 4,
    };
  }

  static int _textBytes(ExportTable table) {
    int total = 0;
    for (final String header in table.headers) {
      total += utf8.encode(header).length + 1;
    }
    for (final List<String> row in table.rows) {
      for (final String cell in row) {
        total += utf8.encode(cell).length + 1;
      }
      total += 2; // CRLF
    }
    return total;
  }
}
