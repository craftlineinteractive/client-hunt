/// Why a list name the user typed cannot be used.
enum ListNameError {
  /// Only whitespace was typed.
  empty,

  /// Longer than [ListRules.maxNameLength] after trimming.
  tooLong,

  /// Contains something other than letters, numbers, spaces, `-`, `_`, `&` or
  /// `.`.
  invalidCharacters,

  /// Another list already uses this name (case-insensitively).
  duplicate,
}

/// The rules for a user list name — Saved's "New list" sheet and Rename.
///
/// A list is a named collection a lead belongs to. It is **not** a tag: tags are
/// per-lead free text limited by `CrmRules`; lists are created here, limited by
/// `Entitlements.maxLists` (Free 3, Pro unlimited) and never lose leads when
/// renamed or deleted.
abstract final class ListRules {
  const ListRules._();

  /// Longest name allowed, after trimming.
  static const int maxNameLength = 30;

  /// Shortest name allowed, after trimming. A single character is fine if it is
  /// a letter or digit — the character rule already rejects punctuation-only
  /// names such as "-".
  static const int minNameLength = 1;

  /// Letters, numbers, spaces, hyphen, underscore, ampersand and full stop.
  static final RegExp allowedCharacters = RegExp(r'^[A-Za-z0-9 _&.-]+$');

  /// Trims and collapses runs of whitespace, without changing case.
  static String normalize(String raw) =>
      raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// The first reason [raw] cannot be used, or null when it can.
  ///
  /// [existing] are the names already in use — every other list for a rename.
  static ListNameError? validate(
    String raw, {
    Iterable<String> existing = const <String>[],
  }) {
    final String name = normalize(raw);
    if (name.isEmpty) {
      return ListNameError.empty;
    }
    if (name.length > maxNameLength) {
      return ListNameError.tooLong;
    }
    if (!allowedCharacters.hasMatch(name)) {
      return ListNameError.invalidCharacters;
    }
    final String folded = name.toLowerCase();
    for (final String other in existing) {
      if (normalize(other).toLowerCase() == folded) {
        return ListNameError.duplicate;
      }
    }
    return null;
  }

  /// True when [raw] may be used.
  static bool isValid(
    String raw, {
    Iterable<String> existing = const <String>[],
  }) => validate(raw, existing: existing) == null;
}
