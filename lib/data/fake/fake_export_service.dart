import 'dart:async';

import '../../domain/export/contact_lists.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/export_service.dart';

/// Pretends to write an export file and to copy contact lists.
///
/// Nothing touches the filesystem or the clipboard: the returned path is a
/// placeholder under `/fake/exports/`, and the byte size is estimated from the
/// lead count and selected columns. Setting [failure] makes the export throw, so
/// the gallery and widget tests can exercise the retry path. Prompt E replaces
/// this with real writers and the share sheet.
class FakeExportService implements ExportService {
  const FakeExportService({
    this.latency = const Duration(milliseconds: 150),
    this.failure,
  });

  /// Simulated work latency.
  final Duration latency;

  /// When set, every export fails with this kind.
  final ExportFailureKind? failure;

  @override
  Future<ExportResult> export(List<Lead> leads, ExportOptions options) async {
    await _pause();
    final ExportFailureKind? failure = this.failure;
    if (failure != null) {
      throw ExportException(failure);
    }
    const int bytesPerLead = 180;
    final int perLead = bytesPerLead * (2 + options.columns.length) ~/ 7;
    return ExportResult(
      filePath: '/fake/exports/${options.fullFileName}',
      fileName: options.fullFileName,
      byteSize: (leads.length * perLead).clamp(0, 1 << 31),
      format: options.format,
      leadCount: leads.length,
    );
  }

  @override
  Future<int> copyEmails(List<Lead> leads) async {
    await _pause();
    return ContactLists.uniqueEmails(leads).length;
  }

  @override
  Future<int> copyPhones(List<Lead> leads) async {
    await _pause();
    return ContactLists.uniquePhones(leads).length;
  }

  Future<void> _pause() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }
}
