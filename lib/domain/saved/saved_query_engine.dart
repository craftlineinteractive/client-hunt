import '../models/models.dart';
import 'saved_query.dart';

/// The one place that turns saved leads into a [SavedSnapshot].
///
/// **This file is the specification.** Prompt C's SQLite repository must return
/// exactly what this engine returns for the same rows — the same text matching,
/// the same facet counts, the same order — and its tests should assert against
/// this engine's behaviour. Keeping the rule here, pure and testable, is what
/// stops the Saved screen and the database from growing two different ideas of
/// "matching" or "counted".
///
/// It takes its data as arguments and its clock from the caller: no repository,
/// no `DateTime.now()`, no widgets.
abstract final class SavedQueryEngine {
  const SavedQueryEngine._();

  /// Builds the snapshot for [query] from [allLeads] (saved and unsaved alike —
  /// only saved leads are considered) and [lists].
  ///
  /// [now] makes "overdue" deterministic in tests; the controller passes the
  /// current time on every emission.
  static SavedSnapshot apply(
    Iterable<Lead> allLeads,
    Iterable<LeadList> lists,
    SavedQuery query,
    DateTime now,
  ) {
    final List<Lead> saved = allLeads
        .where((Lead lead) => lead.isSaved)
        .toList();

    final Map<String, int> listCounts = <String, int>{
      for (final LeadList list in lists) list.id: 0,
    };

    // Facet base: everything except the status filter. A lead is counted in a
    // list chip and a status segment from this same set of predicates.
    final List<Lead> facetBase = <Lead>[];
    for (final Lead lead in saved) {
      for (final String listId in lead.listIds) {
        if (listCounts.containsKey(listId)) {
          listCounts[listId] = listCounts[listId]! + 1;
        }
      }
      if (_matchesFilters(lead, query, now)) {
        facetBase.add(lead);
      }
    }

    final Map<LeadStatus, int> statusCounts = <LeadStatus, int>{
      for (final LeadStatus status in LeadStatus.values) status: 0,
    };
    final List<Lead> visible = <Lead>[];
    for (final Lead lead in facetBase) {
      statusCounts[lead.status] = statusCounts[lead.status]! + 1;
      if (query.status == null || lead.status == query.status) {
        visible.add(lead);
      }
    }

    _sort(visible, query.sort);

    return SavedSnapshot(
      leads: List<Lead>.unmodifiable(visible),
      totalSaved: saved.length,
      listCounts: Map<String, int>.unmodifiable(listCounts),
      statusCounts: Map<LeadStatus, int>.unmodifiable(statusCounts),
      matchedCount: visible.length,
    );
  }

  /// True when [lead] passes the list, text, tag and follow-up filters.
  static bool _matchesFilters(Lead lead, SavedQuery query, DateTime now) {
    if (query.listId != null && !lead.listIds.contains(query.listId)) {
      return false;
    }
    if (!matchesText(lead, query.searchText)) {
      return false;
    }
    if (query.tags.isNotEmpty) {
      final Set<String> owned = lead.tags.map(foldText).toSet();
      final bool anyTag = query.tags.any(
        (String tag) => owned.contains(foldText(tag)),
      );
      if (!anyTag) {
        return false;
      }
    }
    switch (query.followUp) {
      case FollowUpFilter.any:
        break;
      case FollowUpFilter.hasFollowUp:
        if (lead.reminderAt == null) {
          return false;
        }
      case FollowUpFilter.overdue:
        final DateTime? when = lead.reminderAt;
        if (when == null || !when.isBefore(now)) {
          return false;
        }
    }
    return true;
  }

  /// Case- and diacritic-insensitive free text match.
  ///
  /// Searches the name, category, area, city, address, phone numbers, emails,
  /// website domain, note and tags. A query made only of digits (or digits and
  /// punctuation) is compared against the digits of every phone number, so
  /// "+91 79 4002 1188", "7940021188" and "4002" all find the same lead.
  static bool matchesText(Lead lead, String rawQuery) {
    final String query = foldText(rawQuery.trim());
    if (query.isEmpty) {
      return true;
    }

    final StringBuffer buffer = StringBuffer()
      ..write(lead.name)
      ..write(' ')
      ..write(lead.category)
      ..write(' ')
      ..write(lead.area)
      ..write(' ')
      ..write(lead.city)
      ..write(' ')
      ..write(lead.address)
      ..write(' ')
      ..write(lead.note)
      ..write(' ')
      ..write(lead.tags.join(' '))
      ..write(' ')
      ..write(lead.emails.map((EmailContact e) => e.value).join(' '));
    final String? website = lead.website;
    if (website != null) {
      buffer
        ..write(' ')
        ..write(websiteDomain(website));
    }
    final String phones = lead.phones
        .map((PhoneContact phone) => phone.value)
        .join(' ');
    buffer
      ..write(' ')
      ..write(phones);

    final String haystack = foldText(buffer.toString());
    if (haystack.contains(query)) {
      return true;
    }

    final String queryDigits = digitsOnly(query);
    if (queryDigits.length >= 3 && queryDigits.length != query.length) {
      return digitsOnly(haystack).contains(queryDigits);
    }
    // A query of digits only, e.g. "7940" typed without spaces.
    if (queryDigits.length >= 3 && queryDigits == query) {
      return digitsOnly(haystack).contains(queryDigits);
    }
    return false;
  }

  /// The host of a website, without scheme, `www.` or path. Empty when the value
  /// has no host.
  static String websiteDomain(String website) {
    String value = website.trim().toLowerCase();
    final int scheme = value.indexOf('://');
    if (scheme >= 0) {
      value = value.substring(scheme + 3);
    }
    final int slash = value.indexOf('/');
    if (slash >= 0) {
      value = value.substring(0, slash);
    }
    if (value.startsWith('www.')) {
      value = value.substring(4);
    }
    return value;
  }

  /// Only the digits of [value].
  static String digitsOnly(String value) =>
      value.replaceAll(RegExp(r'[^0-9]'), '');

  /// Lower-cases and folds the Latin diacritics the catalog uses (Ahmedabad,
  /// Café, Müller) to their unaccented letters, so "cafe" finds "Café".
  static String foldText(String value) {
    final String lower = value.toLowerCase();
    final StringBuffer out = StringBuffer();
    for (final int rune in lower.runes) {
      out.write(_diacritics[rune] ?? String.fromCharCode(rune));
    }
    return out.toString();
  }

  static void _sort(List<Lead> leads, SavedSort sort) {
    // The name tie-break falls back to the id, so every sort is a total order:
    // two leads with the same name (or the same rating, date or status) always
    // come out in the same sequence. The SQL repository orders by `name_fold`
    // then `id` for the same reason, which is what makes the parity test able to
    // compare ids position by position.
    int byName(Lead a, Lead b) {
      final int byFoldedName = foldText(a.name).compareTo(foldText(b.name));
      return byFoldedName != 0 ? byFoldedName : a.id.compareTo(b.id);
    }

    int savedAtDesc(Lead a, Lead b) {
      final DateTime? aAt = a.savedAt;
      final DateTime? bAt = b.savedAt;
      if (aAt == null && bAt == null) {
        return byName(a, b);
      }
      if (aAt == null) {
        return 1;
      }
      if (bAt == null) {
        return -1;
      }
      final int byDate = bAt.compareTo(aAt);
      return byDate != 0 ? byDate : byName(a, b);
    }

    switch (sort) {
      case SavedSort.recentlySaved:
        leads.sort(savedAtDesc);
      case SavedSort.nameAZ:
        leads.sort(byName);
      case SavedSort.followUpSoonest:
        leads.sort((Lead a, Lead b) {
          final DateTime? aAt = a.reminderAt;
          final DateTime? bAt = b.reminderAt;
          if (aAt == null && bAt == null) {
            return byName(a, b);
          }
          if (aAt == null) {
            return 1;
          }
          if (bAt == null) {
            return -1;
          }
          final int byDate = aAt.compareTo(bAt);
          return byDate != 0 ? byDate : byName(a, b);
        });
      case SavedSort.status:
        leads.sort((Lead a, Lead b) {
          final int byStatus = a.status.index.compareTo(b.status.index);
          return byStatus != 0 ? byStatus : savedAtDesc(a, b);
        });
      case SavedSort.ratingHigh:
        leads.sort((Lead a, Lead b) {
          final double? aRating = a.rating;
          final double? bRating = b.rating;
          if (aRating == null && bRating == null) {
            return byName(a, b);
          }
          if (aRating == null) {
            return 1;
          }
          if (bRating == null) {
            return -1;
          }
          final int byRating = bRating.compareTo(aRating);
          return byRating != 0 ? byRating : byName(a, b);
        });
    }
  }

  /// Latin-1 letters and a few common marks outside it.
  static const Map<int, String> _diacritics = <int, String>{
    0xC0: 'a',
    0xC1: 'a',
    0xC2: 'a',
    0xC3: 'a',
    0xC4: 'a',
    0xC5: 'a',
    0xC6: 'ae',
    0xC7: 'c',
    0xC8: 'e',
    0xC9: 'e',
    0xCA: 'e',
    0xCB: 'e',
    0xCC: 'i',
    0xCD: 'i',
    0xCE: 'i',
    0xCF: 'i',
    0xD0: 'd',
    0xD1: 'n',
    0xD2: 'o',
    0xD3: 'o',
    0xD4: 'o',
    0xD5: 'o',
    0xD6: 'o',
    0xD8: 'o',
    0xD9: 'u',
    0xDA: 'u',
    0xDB: 'u',
    0xDC: 'u',
    0xDD: 'y',
    0xDE: 'th',
    0xDF: 'ss',
    0xE0: 'a',
    0xE1: 'a',
    0xE2: 'a',
    0xE3: 'a',
    0xE4: 'a',
    0xE5: 'a',
    0xE6: 'ae',
    0xE7: 'c',
    0xE8: 'e',
    0xE9: 'e',
    0xEA: 'e',
    0xEB: 'e',
    0xEC: 'i',
    0xED: 'i',
    0xEE: 'i',
    0xEF: 'i',
    0xF0: 'd',
    0xF1: 'n',
    0xF2: 'o',
    0xF3: 'o',
    0xF4: 'o',
    0xF5: 'o',
    0xF6: 'o',
    0xF8: 'o',
    0xF9: 'u',
    0xFA: 'u',
    0xFB: 'u',
    0xFC: 'u',
    0xFD: 'y',
    0xFE: 'th',
    0xFF: 'y',
    0x100: 'a',
    0x101: 'a',
    0x102: 'a',
    0x103: 'a',
    0x104: 'a',
    0x105: 'a',
    0x106: 'c',
    0x107: 'c',
    0x10C: 'c',
    0x10D: 'c',
    0x10E: 'd',
    0x10F: 'd',
    0x110: 'd',
    0x111: 'd',
    0x112: 'e',
    0x113: 'e',
    0x116: 'e',
    0x117: 'e',
    0x118: 'e',
    0x119: 'e',
    0x11A: 'e',
    0x11B: 'e',
    0x11E: 'g',
    0x11F: 'g',
    0x122: 'g',
    0x123: 'g',
    0x12A: 'i',
    0x12B: 'i',
    0x130: 'i',
    0x131: 'i',
    0x139: 'l',
    0x13A: 'l',
    0x141: 'l',
    0x142: 'l',
    0x143: 'n',
    0x144: 'n',
    0x147: 'n',
    0x148: 'n',
    0x14C: 'o',
    0x14D: 'o',
    0x150: 'o',
    0x151: 'o',
    0x154: 'r',
    0x155: 'r',
    0x158: 'r',
    0x159: 'r',
    0x15A: 's',
    0x15B: 's',
    0x160: 's',
    0x161: 's',
    0x162: 't',
    0x163: 't',
    0x164: 't',
    0x165: 't',
    0x16A: 'u',
    0x16B: 'u',
    0x16E: 'u',
    0x16F: 'u',
    0x170: 'u',
    0x171: 'u',
    0x178: 'y',
    0x179: 'z',
    0x17A: 'z',
    0x17B: 'z',
    0x17C: 'z',
    0x17D: 'z',
    0x17E: 'z',
  };
}
