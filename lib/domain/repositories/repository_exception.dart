/// A storage failure the UI can show without leaking details.
///
/// Every database call throws this instead of a raw `SqliteException` or a
/// drift error, so controllers keep one `on RepositoryException` branch and the
/// snackbar never prints SQL or a file path. [message] is the user-safe
/// sentence; [cause] is kept for the log only.
class RepositoryException implements Exception {
  const RepositoryException(this.message, {this.cause});

  /// A failure while reading saved data.
  static const String readMessage = 'We couldn\u2019t load your saved data.';

  /// A failure while writing saved data.
  static const String writeMessage = 'We couldn\u2019t save that change.';

  /// A failure while opening the database.
  static const String openMessage = 'We couldn\u2019t open your saved data.';

  /// The sentence a snackbar or an empty state may show.
  final String message;

  /// The original error, for diagnostics only.
  final Object? cause;

  @override
  String toString() => 'RepositoryException: $message';
}
