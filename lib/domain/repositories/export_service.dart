import 'package:flutter/foundation.dart';

import '../models/models.dart';

/// What an export produced.
@immutable
class ExportResult {
  const ExportResult({
    required this.filePath,
    required this.fileName,
    required this.byteSize,
    required this.format,
    required this.leadCount,
  });

  /// Location of the written file, handed to the share sheet.
  final String filePath;

  /// The file's own name, extension included, for the success message.
  final String fileName;

  /// File size in bytes.
  final int byteSize;

  /// Format that was written.
  final ExportFormat format;

  /// Leads included in the file.
  final int leadCount;

  @override
  String toString() =>
      'ExportResult($fileName: $byteSize bytes, $leadCount leads)';
}

/// Why an export could not be written.
///
/// Prompt E maps the real exception to one of these; the screen shows the same
/// short failure copy with a Retry action for all of them.
enum ExportFailureKind {
  /// The device is out of space.
  diskFull,

  /// The app may not write to the chosen location.
  permissionDenied,

  /// Anything the writer did not classify.
  unknown,
}

/// An export that failed for a known reason.
class ExportException implements Exception {
  const ExportException(this.kind, {this.cause});

  /// The classified reason.
  final ExportFailureKind kind;

  /// The underlying error, for logs only.
  final Object? cause;

  @override
  String toString() => 'ExportException(${kind.name})';
}

/// Writing files and copying contact lists to the clipboard.
///
/// Implemented by a fake now (writes nothing, reports a plausible size) and by
/// prompt E with real CSV/XLSX/PDF/VCF writers plus the share sheet. The interface
/// returns a path so the UI can hand it to the share sheet without knowing the
/// format internals.
abstract interface class ExportService {
  /// Writes [leads] using [options] and returns the file details.
  ///
  /// Throws [ExportException] when the file cannot be written. Any other error is
  /// treated as [ExportFailureKind.unknown] by the caller.
  Future<ExportResult> export(List<Lead> leads, ExportOptions options);

  /// Copies every distinct email, one per line, and returns how many.
  Future<int> copyEmails(List<Lead> leads);

  /// Copies every distinct phone, one per line, and returns how many.
  Future<int> copyPhones(List<Lead> leads);
}
