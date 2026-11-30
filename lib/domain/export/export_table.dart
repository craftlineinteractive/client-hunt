import 'package:flutter/foundation.dart';

import '../models/model_equality.dart';

/// The rows and header an export writes, independent of the file format.
///
/// Writers (prompt E) turn this into CSV, XLSX, PDF or VCF. Keeping it a plain
/// table means the planning rules — scope, cleanup, columns, escaping — are unit
/// tested without touching a file system.
@immutable
class ExportTable {
  const ExportTable({this.headers = const <String>[], required this.rows});

  /// Header labels, or empty when the format has no header row.
  final List<String> headers;

  /// One row per included lead; every row has the same length.
  final List<List<String>> rows;

  /// True when [headers] will be written.
  bool get hasHeader => headers.isNotEmpty;

  /// Number of columns, from the header or the first row.
  int get columnCount {
    if (headers.isNotEmpty) {
      return headers.length;
    }
    return rows.isEmpty ? 0 : rows.first.length;
  }

  /// Number of data rows.
  int get rowCount => rows.length;

  /// True when there is nothing to write.
  bool get isEmpty => rows.isEmpty;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ExportTable &&
            listsEqual<String>(other.headers, headers) &&
            _rowsEqual(other.rows, rows);
  }

  @override
  int get hashCode => Object.hash(listsHash<String>(headers), _rowsHash(rows));

  static bool _rowsEqual(List<List<String>> a, List<List<String>> b) {
    if (a.length != b.length) {
      return false;
    }
    for (int index = 0; index < a.length; index++) {
      if (!listsEqual<String>(a[index], b[index])) {
        return false;
      }
    }
    return true;
  }

  static int _rowsHash(List<List<String>> rows) =>
      Object.hashAll(rows.map(listsHash<String>));

  @override
  String toString() => 'ExportTable($rowCount rows, $columnCount columns)';
}
