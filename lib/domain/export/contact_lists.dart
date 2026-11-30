import '../models/contact_point.dart';
import '../models/lead.dart';

/// Unique contact values from a set of leads, for Quick copy.
///
/// "Unique" means case-insensitive for emails and digit-based for phones, so the
/// same address or number found on several leads is copied once. The first
/// spelling encountered wins, which keeps the output readable.
abstract final class ContactLists {
  /// Every distinct email, one per line when joined.
  static List<String> uniqueEmails(Iterable<Lead> leads) {
    final Set<String> seen = <String>{};
    final List<String> values = <String>[];
    for (final Lead lead in leads) {
      for (final EmailContact email in lead.emails) {
        final String value = email.value.trim();
        if (value.isEmpty) {
          continue;
        }
        if (seen.add(value.toLowerCase())) {
          values.add(value);
        }
      }
    }
    return List<String>.unmodifiable(values);
  }

  /// Every distinct phone number, one per line when joined.
  ///
  /// Numbers are compared by their last ten digits, matching [LeadSignature],
  /// so `+91 79 4000 1234` and `07940001234` count once. A phone with no digits
  /// at all is skipped.
  static List<String> uniquePhones(Iterable<Lead> leads) {
    final Set<String> seen = <String>{};
    final List<String> values = <String>[];
    for (final Lead lead in leads) {
      for (final PhoneContact phone in lead.phones) {
        final String value = phone.value.trim();
        final String digits = value.replaceAll(RegExp(r'\D'), '');
        if (value.isEmpty || digits.isEmpty) {
          continue;
        }
        final String key = digits.length > 10
            ? digits.substring(digits.length - 10)
            : digits;
        if (seen.add(key)) {
          values.add(value);
        }
      }
    }
    return List<String>.unmodifiable(values);
  }
}
