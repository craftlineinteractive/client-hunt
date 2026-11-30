/// Keeps spreadsheet formulas out of exported CSV and Excel files.
///
/// A cell whose text begins with `=`, `+`, `-`, `@`, a tab or a carriage return is
/// treated as a formula by Excel, Sheets and other tools. Contact data comes from
/// public pages, so a business could publish a name like `=HYPERLINK(...)` and
/// have it run on the user's machine. The defence is the conventional one:
/// prefix a single quote, which every spreadsheet reads as "this is text".
///
/// Two kinds of cell are exempt because the prefix would damage the data:
///
/// * a **Phone** cell that is entirely a phone number (`+91 79 4000 1234`), which
///   legitimately starts with `+`;
/// * **Rating** and **Reviews** cells, which are numbers and may legitimately
///   start with `-`.
abstract final class CellSafety {
  /// A whole cell that is only a phone number: optional `+`, digits, spaces,
  /// hyphens and parentheses.
  static final RegExp _phonePattern = RegExp(r'^\+?[0-9()\s\-]{3,}$');

  static const List<String> _dangerousFirstCharacters = <String>[
    '=',
    '+',
    '-',
    '@',
    '\t',
    '\r',
  ];

  /// True when [value] is entirely a phone number.
  static bool looksLikePhone(String value) =>
      _phonePattern.hasMatch(value.trim());

  /// [value] made safe for a spreadsheet cell.
  ///
  /// [isPhoneColumn] exempts a whole-cell phone number, and [isNumeric] exempts
  /// rating and review numbers. Everything else beginning with a formula
  /// character gets one leading apostrophe.
  static String escape(
    String value, {
    bool isPhoneColumn = false,
    bool isNumeric = false,
  }) {
    if (value.isEmpty || isNumeric) {
      return value;
    }
    if (isPhoneColumn && looksLikePhone(value)) {
      return value;
    }
    if (_dangerousFirstCharacters.contains(value[0])) {
      return "'$value";
    }
    return value;
  }
}
