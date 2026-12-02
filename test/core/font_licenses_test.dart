import 'package:clienthunt/core/legal/font_licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('bundled font licenses are registered with their families', (
    WidgetTester tester,
  ) async {
    registerBundledFontLicenses();

    final List<LicenseEntry> entries = await LicenseRegistry.licenses.toList();
    final Set<String> packages = <String>{
      for (final LicenseEntry entry in entries) ...entry.packages,
    };

    expect(packages, contains('Plus Jakarta Sans'));
    expect(packages, contains('Inter'));
    expect(packages, contains('JetBrains Mono'));

    for (final LicenseEntry entry in entries) {
      if (entry.packages.any(
        (String name) =>
            name == 'Plus Jakarta Sans' ||
            name == 'Inter' ||
            name == 'JetBrains Mono',
      )) {
        expect(entry.paragraphs, isNotEmpty);
      }
    }
  });
}
