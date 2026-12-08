import 'dart:convert';
import 'dart:io';

import 'package:clienthunt/domain/saved/saved_query_engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guards the app's folding rule against silent drift.
///
/// `tools/pack_builder/testdata/fold_cases.json` is generated **from**
/// `SavedQueryEngine.foldText` by
/// `flutter test tools/pack_builder/gen_fold_cases_test.dart`. The pack builder
/// folds with its own Python implementation and is tested against the same file,
/// so this test failing means either the app's rule changed (regenerate the JSON
/// deliberately) or the file was edited by hand.
void main() {
  test('foldText matches the committed cross-language contract', () {
    final File file = File('tools/pack_builder/testdata/fold_cases.json');
    expect(
      file.existsSync(),
      isTrue,
      reason: 'the fold contract file must be committed',
    );

    final List<dynamic> raw =
        jsonDecode(file.readAsStringSync()) as List<dynamic>;
    expect(raw.length, greaterThanOrEqualTo(200));

    final List<String> mismatches = <String>[];
    for (final dynamic entry in raw) {
      final Map<String, dynamic> pair = entry as Map<String, dynamic>;
      final String input = pair['input'] as String;
      final String expected = pair['expected'] as String;
      final String actual = SavedQueryEngine.foldText(input);
      if (actual != expected) {
        mismatches.add(
          '${jsonEncode(input)}: expected '
          '${jsonEncode(expected)}, got ${jsonEncode(actual)}',
        );
      }
    }

    expect(
      mismatches,
      isEmpty,
      reason:
          'foldText drifted from the committed contract:\n'
          '${mismatches.take(10).join('\n')}',
    );
  });

  test('the contract pins whitespace, diacritics and non-Latin scripts', () {
    // Spot-checks so a wholesale regeneration cannot quietly lose coverage.
    expect(SavedQueryEngine.foldText('Café'), 'cafe');
    expect(SavedQueryEngine.foldText('MÜLLER'), 'muller');
    expect(SavedQueryEngine.foldText('  Cafe  '), '  cafe  ');
    expect(SavedQueryEngine.foldText("O'Neil's"), "o'neil's");
    // The rule does not transliterate; it must leave these untouched.
    expect(SavedQueryEngine.foldText('અમદાવાદ'), 'અમદાવાદ');
    expect(SavedQueryEngine.foldText('சென்னை'), 'சென்னை');
  });
}
