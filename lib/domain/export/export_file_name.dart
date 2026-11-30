import '../models/export_options.dart';

/// Why a file name cannot be used.
///
/// The screen maps each value to copy in `ExportStrings`; the domain never holds
/// user-facing text.
enum ExportFileNameError {
  /// Nothing left after trimming.
  empty,

  /// Longer than [ExportFileName.maxLength].
  tooLong,

  /// A character Windows and Android both reject.
  invalidCharacters,

  /// Starts or ends with a dot or a space.
  edgeDotOrSpace,

  /// A reserved Windows device name (`CON`, `LPT1`, …).
  reservedName,
}

/// The suggested name and the rules a typed one must follow.
///
/// A name is stored without its extension: the screen shows the extension as a
/// fixed, muted suffix and strips it when the user types it, so switching format
/// can never produce `leads.csv.csv`.
abstract final class ExportFileName {
  /// Longest accepted name, in characters, after trimming.
  static const int maxLength = 60;

  static const Set<String> _stopWords = <String>{
    'a',
    'an',
    'and',
    'at',
    'for',
    'in',
    'near',
    'of',
    'the',
    'to',
  };

  static const Set<String> _reservedNames = <String>{
    'CON',
    'PRN',
    'AUX',
    'NUL',
    'COM1',
    'COM2',
    'COM3',
    'COM4',
    'COM5',
    'COM6',
    'COM7',
    'COM8',
    'COM9',
    'LPT1',
    'LPT2',
    'LPT3',
    'LPT4',
    'LPT5',
    'LPT6',
    'LPT7',
    'LPT8',
    'LPT9',
  };

  static final RegExp _invalid = RegExp(r'[/\\:*?"<>|]');
  static final RegExp _control = RegExp(r'[\x00-\x1F\x7F]');

  /// A slug for [title] plus today's date, e.g.
  /// `dentists-ahmedabad-leads-2026-11-29`.
  ///
  /// The date comes from [now] so tests can pin it. The slug is shortened when
  /// needed so the whole name stays within [maxLength].
  static String suggestion(String title, DateTime now) {
    final String date =
        '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
    final String slug = slugify(title);
    final bool alreadyLeads = slug.endsWith('-leads') || slug == 'leads';
    final String suffix = alreadyLeads ? '-$date' : '-leads-$date';
    final int budget = maxLength - suffix.length;
    String base = slug;
    if (base.length > budget) {
      base = base.substring(0, budget);
      base = base.replaceFirst(RegExp(r'-+$'), '');
    }
    return '$base$suffix';
  }

  /// [title] as lower-case hyphen-separated words, without filler words.
  static String slugify(String title) {
    final List<String> words = title
        .toLowerCase()
        .replaceAll('&', ' and ')
        .split(RegExp(r'[^a-z0-9]+'))
        .where((String word) => word.isNotEmpty)
        .toList();
    final List<String> kept = words
        .where((String word) => !_stopWords.contains(word))
        .toList();
    final List<String> use = kept.isEmpty ? words : kept;
    if (use.isEmpty) {
      return 'leads';
    }
    return use.join('-');
  }

  /// Removes an extension matching [format] from the end of [value].
  ///
  /// Called on every keystroke, so typing `.c`, `.cs` and `.csv` only strips the
  /// complete extension. Matching is case-insensitive.
  static String stripExtension(String value, ExportFormat format) {
    final String extension = format.fileExtension;
    if (value.length >= extension.length &&
        value.toLowerCase().endsWith(extension)) {
      return value.substring(0, value.length - extension.length);
    }
    return value;
  }

  /// The first rule [value] breaks, or `null` when it is usable.
  static ExportFileNameError? validate(String value) {
    final String trimmed = value.trim();
    if (trimmed.isEmpty) {
      return ExportFileNameError.empty;
    }
    if (value != trimmed || trimmed.startsWith('.') || trimmed.endsWith('.')) {
      return ExportFileNameError.edgeDotOrSpace;
    }
    if (trimmed.length > maxLength) {
      return ExportFileNameError.tooLong;
    }
    if (_invalid.hasMatch(trimmed) || _control.hasMatch(trimmed)) {
      return ExportFileNameError.invalidCharacters;
    }
    final String firstSegment = trimmed.split('.').first.toUpperCase();
    if (_reservedNames.contains(firstSegment)) {
      return ExportFileNameError.reservedName;
    }
    return null;
  }

  /// True when [value] can be exported.
  static bool isValid(String value) => validate(value) == null;
}
