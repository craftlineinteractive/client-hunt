import '../models/lead.dart';

/// The identity used to spot the same business twice in one export.
///
/// The order is deliberate, strongest evidence first:
///
/// 1. the **last ten digits of the primary phone** — the same number written
///    with different spacing, brackets or a country code still matches;
/// 2. otherwise the **lowercased primary email**;
/// 3. otherwise the **website domain plus the lowercased name** — two businesses
///    sharing a name but not a domain are kept apart.
///
/// It is a pure value: the planner keeps the first lead of each signature and
/// drops later ones, so display order decides which copy survives.
abstract final class LeadSignature {
  /// The signature of [lead], never empty.
  static String of(Lead lead) {
    final String? phone = lastTenDigits(lead.primaryPhone?.value);
    if (phone != null) {
      return 'phone:$phone';
    }

    final String email = lead.primaryEmail?.value.toLowerCase().trim() ?? '';
    if (email.isNotEmpty) {
      return 'email:$email';
    }

    return 'name:${domainOf(lead.website)}|${lead.name.toLowerCase().trim()}';
  }

  /// The last ten digits of [raw], or `null` when it has none.
  ///
  /// Numbers shorter than ten digits keep all their digits: trimming to ten
  /// would leave nothing, and a partial number is still better evidence than the
  /// name fallback.
  static String? lastTenDigits(String? raw) {
    if (raw == null) {
      return null;
    }
    final String digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return null;
    }
    return digits.length <= 10 ? digits : digits.substring(digits.length - 10);
  }

  /// The host of [website], lowercased and without `www.`, or an empty string.
  ///
  /// [Lead.website] is stored as extracted text, so it may be a full URL, a bare
  /// domain or a path; the signature only needs the host.
  static String domainOf(String? website) {
    if (website == null) {
      return '';
    }
    String value = website.toLowerCase().trim();
    if (value.isEmpty) {
      return '';
    }
    value = value.replaceFirst(RegExp(r'^[a-z]+://'), '');
    value = value.replaceFirst(RegExp(r'^www\.'), '');
    final int slash = value.indexOf('/');
    if (slash >= 0) {
      value = value.substring(0, slash);
    }
    final int colon = value.indexOf(':');
    if (colon >= 0) {
      value = value.substring(0, colon);
    }
    return value;
  }
}
