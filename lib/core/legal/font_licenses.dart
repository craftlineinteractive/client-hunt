import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Registers the bundled font licenses with Flutter's license registry.
///
/// The fonts ship inside the app, so their OFL texts must appear on the
/// "Open source licenses" page alongside Flutter's own packages. Registering at
/// start means the page built by `showLicensePage` lists all three families.
///
/// Assets are declared in `pubspec.yaml`; each family's license is
/// `assets/fonts/<family>/OFL.txt`.
void registerBundledFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield* _fontLicense(
      'Plus Jakarta Sans',
      'assets/fonts/plus_jakarta_sans/OFL.txt',
    );
    yield* _fontLicense('Inter', 'assets/fonts/inter/OFL.txt');
    yield* _fontLicense(
      'JetBrains Mono',
      'assets/fonts/jetbrains_mono/OFL.txt',
    );
  });
}

/// The license entries for one bundled family.
///
/// A missing asset yields nothing rather than breaking the license page: a
/// packaging mistake must not make the page throw.
Stream<LicenseEntry> _fontLicense(String family, String asset) async* {
  try {
    final String text = await rootBundle.loadString(asset);
    yield LicenseEntryWithLineBreaks(<String>[family], text);
  } catch (error) {
    debugPrint('Font license asset missing: $asset ($error)');
  }
}
