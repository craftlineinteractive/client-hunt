/// Failures a pack can produce, as types rather than strings.
///
/// The UI chooses copy from the type: a missing pack is "this city isn't on the
/// device yet", a corrupt one is "couldn't open this city's data", an
/// unsupported version is "update the app". Nothing here ever surfaces a path or
/// a stack trace to the user.
sealed class PackException implements Exception {
  const PackException(this.message);

  /// Developer-facing detail. Never shown to the user directly.
  final String message;

  @override
  String toString() => '$runtimeType($message)';
}

/// The pack file is absent, or its manifest entry is.
final class PackMissing extends PackException {
  const PackMissing(super.message);
}

/// The file is present but unusable: bad hash, truncated gzip, missing table,
/// or a database that is not a pack at all.
final class PackCorrupt extends PackException {
  const PackCorrupt(super.message);
}

/// The pack is valid but this build cannot read its format version.
///
/// Because packs are bundled with the app, a mismatch almost always means a
/// hand-swapped or restored file rather than a normal upgrade. Either way the
/// reader refuses rather than guessing at the schema.
final class PackUnsupportedVersion extends PackException {
  const PackUnsupportedVersion(super.message, {required this.found});

  /// The version the file declares.
  final int found;
}
