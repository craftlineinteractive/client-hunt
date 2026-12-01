import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The paywall route takes a typed `LockReason`, never a string.
///
/// This scans the production source, because a new screen could otherwise
/// reintroduce `reason.name` without any test noticing — the compiler happily
/// accepts it at a dynamic boundary.
void main() {
  test('no caller passes a reason name into the pro route', () {
    final List<File> sources = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((File file) => file.path.endsWith('.dart'))
        .toList();
    expect(sources, isNotEmpty);

    final RegExp openProCall = RegExp(
      r'openPro\s*\([^;]{0,300}?reason\s*:\s*[^,;)]*\.name',
      dotAll: true,
    );
    final RegExp argsCall = RegExp(
      r'ProArgs\s*\([^)]*reason\s*:\s*[^,;)]*\.name',
      dotAll: true,
    );

    final List<String> offenders = <String>[];
    for (final File file in sources) {
      final String source = file.readAsStringSync();
      if (openProCall.hasMatch(source) || argsCall.hasMatch(source)) {
        offenders.add(file.path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'Use AppNavigator.openPro(context, reason: LockReason.x) — the route '
          'extra is typed. Offenders: ${offenders.join(', ')}',
    );
  });
}
