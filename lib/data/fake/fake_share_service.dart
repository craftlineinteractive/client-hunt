import '../../domain/repositories/contact_launcher.dart';
import '../../domain/repositories/share_service.dart';

/// Records what would have been shared instead of opening a share sheet.
///
/// Development and widget tests use this: it proves the screen built the right
/// text or file, and lets a test choose the outcome.
class FakeShareService implements ShareService {
  FakeShareService({
    this.result = ContactLaunchResult.launched,
    this.latency = Duration.zero,
  });

  /// What every share returns.
  final ContactLaunchResult result;

  /// Simulated platform latency.
  final Duration latency;

  final List<String> _shared = <String>[];
  final List<({String path, String mimeType})> _sharedFiles =
      <({String path, String mimeType})>[];

  /// Every shared text, in order.
  List<String> get shared => List<String>.unmodifiable(_shared);

  /// The most recent text, or `null`.
  String? get lastShared => _shared.isEmpty ? null : _shared.last;

  /// Every shared file, in order.
  List<({String path, String mimeType})> get sharedFiles =>
      List<({String path, String mimeType})>.unmodifiable(_sharedFiles);

  /// The most recent file, or `null`.
  ({String path, String mimeType})? get lastSharedFile =>
      _sharedFiles.isEmpty ? null : _sharedFiles.last;

  /// Forgets recorded shares (tests).
  void clear() {
    _shared.clear();
    _sharedFiles.clear();
  }

  @override
  Future<ContactLaunchResult> shareText(String text) async {
    _shared.add(text);
    await _pause();
    return result;
  }

  @override
  Future<ContactLaunchResult> shareFile(
    String filePath,
    String mimeType,
  ) async {
    _sharedFiles.add((path: filePath, mimeType: mimeType));
    await _pause();
    return result;
  }

  Future<void> _pause() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }
}
