// GENERATOR, not a test in the normal suite: it lives outside `test/` so
// `flutter test` with no arguments never runs it.
//
// It emits the cross-language fold contract from the app's OWN folding rule.
// Expected values come from `SavedQueryEngine.foldText`, never written by hand,
// so the JSON cannot disagree with the app at the moment it is created.
//
// Regenerate after deliberately changing the folding rule:
//   flutter test tools/pack_builder/gen_fold_cases_test.dart
//
// A Dart test in test/packs/fold_contract_test.dart then guards the JSON against
// `foldText` drifting, and a Python test checks the pack builder matches it.

import 'dart:convert';
import 'dart:io';

import 'package:clienthunt/domain/saved/saved_query_engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// Hand-written inputs covering every category the contract must pin.
///
/// `final`, not `const`: the long-string cases use repetition, which is not a
/// constant expression.
final List<String> _curated = <String>[
  // Empty and whitespace.
  '', ' ', '   ', '\t', '\n', '  \t  ',
  // Plain case folding.
  'cafe', 'Cafe', 'CAFE', 'CafE', 'dental clinic', 'DENTAL CLINIC',
  'Dentists', 'DENTISTS', 'a', 'A', 'z', 'Z',
  // Latin diacritics the catalog cares about.
  'Café', 'CAFÉ', 'café', 'Crème', 'crème brûlée', 'Müller', 'MÜLLER',
  'Škoda', 'Žižek', 'Ångström', 'Ærø', 'Œuvre', 'Ñandú', 'São Paulo',
  'Zürich', 'Málaga', 'Reykjavík', 'Łódź', 'Dvořák', 'İstanbul',
  // Punctuation the app keeps.
  'Café & Co.', "O'Neil's", 'Smith-Jones', 'A.B.C.', 'foo_bar', 'foo-bar',
  'foo.bar', 'M&M', 'at&t', 'H&M Store', '(parens)', '[brackets]', '50% off!',
  'why?', 'a/b', r'a\b', 'quote"inside', "apostrophe'inside", '#hash', '@at',
  // Digits and mixed alphanumerics.
  '24x7', '7 Eleven', 'Room 101', 'Street 42', 'A1 Plumbers', '9to5',
  // Whitespace shapes.
  '  Cafe  ', 'Cafe\tBakery', 'Cafe\nBakery', 'Cafe   Bakery', ' Cafe ',
  // Very long strings.
  'Café ' * 60,
  'DentalClinic' * 40,
  // Scripts the folding rule does not transliterate.
  'अहमदाबाद', 'दंत चिकित्सक', 'अहमदाबाद डेंटिस्ट',
  'અમદાવાદ', 'દાંતના ડૉક્ટર',
  'சென்னை', 'பல் மருத்துவர்',
  'বাংলা', 'কলকাতা',
  // Emoji and symbols.
  'Café ☕', '🍕 Pizza', 'Cafe™', 'Cafe®', 'Cafe©', '★ Star', '→ arrow',
  // Currency and separators.
  '₹299', r'$5 Cafe', 'Cafe | Bakery', 'Cafe — Bakery', 'Cafe – Bakery',
];

/// Deterministic expansions so the contract has well over 200 pairs without
/// hand-writing them. Each suffix exercises a different folding hazard.
const List<String> _suffixes = <String>[
  '',
  ' ',
  '  Bakery',
  ' Café',
  ' & Co.',
  ' 24x7',
  ' (Branch 2)',
  ' - Main Road',
  ' 2nd Floor',
  ' CAFÉ',
  ' ☕',
  ' अहमदाबाद',
];

void main() {
  test('generates the fold contract', () {
    final Set<String> inputs = <String>{..._curated};
    for (final String base in _curated) {
      if (base.isEmpty || base.length > 40) {
        continue;
      }
      for (final String suffix in _suffixes) {
        inputs.add('$base$suffix');
      }
    }

    final List<String> ordered = inputs.toList()..sort();
    final List<Map<String, String>> cases = <Map<String, String>>[
      for (final String input in ordered)
        <String, String>{
          'input': input,
          'expected': SavedQueryEngine.foldText(input),
        },
    ];

    expect(cases.length, greaterThanOrEqualTo(200));

    final Directory dir = Directory('tools/pack_builder/testdata');
    if (!dir.existsSync()) {
      dir.createSync(recursive: true);
    }
    File('${dir.path}/fold_cases.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(cases)}\n',
    );
  });
}
