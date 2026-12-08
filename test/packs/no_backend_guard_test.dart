import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Static guards for the no-backend rules recorded in the mockups README §18.
///
/// These are **not** proof that the app never touches the network — only a
/// running app can prove that. They are a tripwire: the moment someone adds an
/// HTTP client, an analytics SDK or a pack download, a test fails and the change
/// has to be argued for rather than merged quietly.
///
/// The rules being guarded:
///
/// 1. No server, API, accounts, sync, remote config, analytics, crash reporting
///    or telemetry.
/// 2. The only network the app may ever do is the ads SDK, Play Billing, D4's
///    crawl of a business's own website, and system intents. None of those may
///    appear as a general-purpose HTTP client.
/// 3. Packs are bundled; nothing is downloaded, and there is no static hosting
///    or Play Asset Delivery.
/// 4. The subscription is read on-device through the Play client library; there
///    is no server receipt validation.
void main() {
  final Directory lib = Directory('lib');

  List<File> dartFiles() => lib
      .listSync(recursive: true)
      .whereType<File>()
      .where((File f) => f.path.endsWith('.dart'))
      .toList();

  String read(File file) => file.readAsStringSync();

  test('no HTTP client or socket is used anywhere in the app', () {
    final RegExp forbidden = RegExp(
      r'\bHttpClient\s*\(|\bSocket\.connect\s*\(|\bWebSocket\.connect\s*\('
      r'|\bHttpServer\.bind\s*\(',
    );
    final List<String> offenders = <String>[];
    for (final File file in dartFiles()) {
      if (forbidden.hasMatch(read(file))) {
        offenders.add(file.path);
      }
    }
    expect(offenders, isEmpty, reason: 'network access found in: $offenders');
  });

  test('no third-party networking, analytics or crash SDK is imported', () {
    final RegExp reporting = RegExp(
      r"import\s+'package:(http|dio|firebase_[a-z_]+|sentry_flutter|"
      r"posthog_flutter|amplitude_flutter|mixpanel_flutter|"
      r"google_fonts|connectivity_plus)/",
    );
    final List<String> offenders = <String>[];
    for (final File file in dartFiles()) {
      if (reporting.hasMatch(read(file))) {
        offenders.add(file.path);
      }
    }
    expect(offenders, isEmpty, reason: 'forbidden SDK imported in: $offenders');
  });

  test('pubspec declares no networking, analytics or crash dependency', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    const List<String> forbidden = <String>[
      'http:',
      'dio:',
      'sentry_flutter',
      'firebase_core',
      'firebase_analytics',
      'firebase_crashlytics',
      'posthog_flutter',
      'amplitude_flutter',
      'mixpanel_flutter',
      'google_fonts',
      'connectivity_plus',
    ];
    for (final String dependency in forbidden) {
      expect(
        pubspec.contains('\n  $dependency'),
        isFalse,
        reason: 'pubspec must not depend on $dependency',
      );
    }
  });

  test('the pack layer cannot download a pack', () {
    final Directory packs = Directory('lib/data/packs');
    expect(packs.existsSync(), isTrue);

    final RegExp network = RegExp(
      r'https?://|HttpClient|Socket\.|WebSocket|\.get\s*\(\s*Uri|rootBundle'
      r'|loadString|loadBuffer',
    );
    for (final File file in packs
        .listSync()
        .whereType<File>()
        .where((File f) => f.path.endsWith('.dart'))) {
      expect(
        network.hasMatch(read(file)),
        isFalse,
        reason: '${file.path} looks like it fetches something at runtime',
      );
    }
  });

  test('no DNS-over-HTTPS or MX lookup survives in the tree', () {
    // The DoH MX check was cancelled; no code may reintroduce it.
    // Only resolver endpoints are guarded. `contact_point.dart` legitimately
    // documents an MX *flag* on an email, which is not a lookup.
    final RegExp doh = RegExp(
      r'dns\.google|cloudflare-dns|application/dns-json|\.dns\.\w+/resolve',
      caseSensitive: false,
    );
    final List<File> searchable = <File>[
      ...dartFiles(),
      ...Directory('tools')
          .listSync(recursive: true)
          .whereType<File>()
          .where((File f) => f.path.endsWith('.py')),
    ];
    final List<String> offenders = <String>[];
    for (final File file in searchable) {
      if (doh.hasMatch(read(file))) {
        offenders.add(file.path);
      }
    }
    expect(offenders, isEmpty, reason: 'DoH/MX lookup found in: $offenders');
  });

  test('no server-side receipt validation endpoint exists', () {
    final RegExp receipts = RegExp(
      r'receipt[_-]?validat|/verify[_-]?purchase|purchases/products/.*/tokens',
      caseSensitive: false,
    );
    final List<String> offenders = <String>[];
    for (final File file in dartFiles()) {
      if (receipts.hasMatch(read(file))) {
        offenders.add(file.path);
      }
    }
    expect(offenders, isEmpty, reason: 'receipt validation found in: $offenders');
  });

  test('packs are declared as assets and only the manifest is committed', () {
    final String pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/packs/'));

    expect(
      File('assets/packs/manifest.json').existsSync(),
      isTrue,
      reason: 'the manifest is committed',
    );

    // The fictional fixture is the only pack in the repository.
    final List<String> trackedPacks = <String>[
      for (final File f in Directory('test/fixtures/packs')
          .listSync()
          .whereType<File>())
        f.path,
    ];
    expect(trackedPacks, isNotEmpty);
    for (final String path in trackedPacks) {
      expect(path, endsWith('.db.gz'));
    }

    // A local build does put real packs in assets/packs, so absence is not the
    // invariant. The invariant is that git ignores them.
    final String ignores = File('.gitignore').readAsStringSync();
    expect(ignores, contains('/assets/packs/*.db'));
    expect(ignores, contains('/assets/packs/*.db.gz'));
  });
}
