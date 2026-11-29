import 'package:clienthunt/domain/saved/saved.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ListRules.validate', () {
    test(
      'accepts a trimmed name of letters, numbers and the allowed marks',
      () {
        expect(ListRules.validate('Hot leads'), isNull);
        expect(ListRules.validate('  Hot   leads  '), isNull);
        expect(ListRules.validate('Cafes & bars - Ahmedabad_1.0'), isNull);
        expect(ListRules.validate('A'), isNull);
        expect(ListRules.normalize('  Hot   leads '), 'Hot leads');
      },
    );

    test('rejects an empty or whitespace-only name', () {
      expect(ListRules.validate(''), ListNameError.empty);
      expect(ListRules.validate('   '), ListNameError.empty);
    });

    test('rejects a name longer than 30 characters after trimming', () {
      expect(ListRules.validate('a' * 30), isNull);
      expect(ListRules.validate('a' * 31), ListNameError.tooLong);
      expect(ListRules.validate('  ${'a' * 31}  '), ListNameError.tooLong);
    });

    test('rejects punctuation outside the allowed set', () {
      for (final String bad in <String>[
        'Hot leads!',
        'Dentists/Clinics',
        'A,B',
        'Cafes?',
        'Emoji 🦷',
      ]) {
        expect(
          ListRules.validate(bad),
          ListNameError.invalidCharacters,
          reason: bad,
        );
      }
    });

    test('rejects a duplicate, case- and whitespace-insensitively', () {
      const List<String> existing = <String>['Hot leads', 'Follow up'];
      expect(
        ListRules.validate('hot leads', existing: existing),
        ListNameError.duplicate,
      );
      expect(
        ListRules.validate('  HOT   LEADS ', existing: existing),
        ListNameError.duplicate,
      );
      expect(ListRules.validate('Hot lead', existing: existing), isNull);
      // Renaming a list to its own name is a duplicate of itself: callers pass
      // every *other* list name.
      expect(
        ListRules.validate('Dentists', existing: <String>['Hot leads']),
        isNull,
      );
    });

    test('empty is reported before too long and duplicate', () {
      expect(
        ListRules.validate('', existing: <String>['']),
        ListNameError.empty,
      );
    });

    test('isValid is the boolean form', () {
      expect(ListRules.isValid('Hot leads'), isTrue);
      expect(ListRules.isValid('Hot leads!'), isFalse);
    });
  });
}
