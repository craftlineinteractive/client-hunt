import 'package:drift/drift.dart' show Value;

import '../../domain/export/lead_signature.dart';
import '../../domain/models/models.dart';
import '../../domain/saved/saved_query_engine.dart';
import 'app_database.dart';

/// Builds the SQL columns that must agree with the pure engine.
///
/// The text haystack is assembled **in exactly the order and with exactly the
/// separators** `SavedQueryEngine.matchesText` uses, then folded with the same
/// `foldText`, so `search_text LIKE '%query%'` matches what the engine matches.
/// `search_digits` is the digits-only form of the same string, so a phone query
/// ("+91 79 4002 1188", "7940021188", "4002") finds the same lead in SQL.
abstract final class LeadSearchText {
  const LeadSearchText._();

  /// The folded haystack for [lead].
  static String of(Lead lead) {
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
        ..write(SavedQueryEngine.websiteDomain(website));
    }
    buffer
      ..write(' ')
      ..write(lead.phones.map((PhoneContact phone) => phone.value).join(' '));
    return SavedQueryEngine.foldText(buffer.toString());
  }

  /// Only the digits of [of].
  static String digitsOf(Lead lead) => SavedQueryEngine.digitsOnly(of(lead));

  /// The folded name, used for name sorting and tag keys.
  static String foldedName(Lead lead) => SavedQueryEngine.foldText(lead.name);

  /// The `skipSaved` fingerprint.
  static String signatureOf(Lead lead) => LeadSignature.of(lead);
}

/// Converts between the domain [Lead] and the database rows.
abstract final class LeadMapper {
  const LeadMapper._();

  /// The scalar columns of [lead] for `leads`.
  static LeadsCompanion toCompanion(Lead lead, {DateTime? savedAt}) {
    return LeadsCompanion(
      id: Value<String>(lead.id),
      name: Value<String>(lead.name),
      category: Value<String>(lead.category),
      address: Value<String>(lead.address),
      area: Value<String>(lead.area),
      city: Value<String>(lead.city),
      state: Value<String>(lead.state),
      country: Value<String>(lead.country),
      latitude: Value<double?>(lead.latitude),
      longitude: Value<double?>(lead.longitude),
      website: Value<String?>(lead.website),
      rating: Value<double?>(lead.rating),
      reviewCount: Value<int?>(lead.reviewCount),
      isOpenNow: Value<bool?>(lead.isOpenNow),
      openingHours: Value<String?>(lead.openingHours),
      confidenceScore: Value<int>(lead.confidenceScore),
      discoveredAt: Value<int>(lead.discoveredAt.millisecondsSinceEpoch),
      isSaved: const Value<bool>(true),
      savedAt: Value<int?>(savedAt?.millisecondsSinceEpoch),
      status: Value<int>(lead.status.index),
      note: Value<String>(lead.note),
      reminderAt: Value<int?>(lead.reminderAt?.millisecondsSinceEpoch),
      signature: Value<String>(LeadSearchText.signatureOf(lead)),
      searchText: Value<String>(LeadSearchText.of(lead)),
      searchDigits: Value<String>(LeadSearchText.digitsOf(lead)),
      nameFold: Value<String>(LeadSearchText.foldedName(lead)),
    );
  }

  /// The domain lead from a row plus its child rows.
  static Lead toLead({
    required LeadRow row,
    required List<ContactRow> contacts,
    required List<LeadSourceRow> sources,
    required List<SocialLinkRow> socialLinks,
    required List<TagRow> tags,
    required List<String> listIds,
  }) {
    final List<PhoneContact> phones = <PhoneContact>[];
    final List<EmailContact> emails = <EmailContact>[];
    for (final ContactRow contact in contacts) {
      final ValidationStatus status = ValidationStatus.values[contact.status];
      if (contact.kind == 'phone') {
        phones.add(
          PhoneContact(
            value: contact.value,
            kind: PhoneKind.values[contact.phoneKind ?? 3],
            typeLabel: contact.typeLabel,
            status: status,
            confidence: contact.confidence,
            foundOnUrl: contact.foundOnUrl,
            foundAt: _date(contact.foundAt),
            isPrimary: contact.isPrimary,
          ),
        );
      } else {
        emails.add(
          EmailContact(
            value: contact.value,
            isRoleBased: contact.emailRoleBased,
            isDisposable: contact.emailDisposable,
            domainHasMx: contact.emailDomainHasMx,
            matchesWebsiteDomain: contact.emailMatchesWebsiteDomain,
            typeLabel: contact.typeLabel,
            status: status,
            confidence: contact.confidence,
            foundOnUrl: contact.foundOnUrl,
            foundAt: _date(contact.foundAt),
            isPrimary: contact.isPrimary,
          ),
        );
      }
    }

    return Lead(
      id: row.id,
      name: row.name,
      category: row.category,
      address: row.address,
      area: row.area,
      city: row.city,
      state: row.state,
      country: row.country,
      latitude: row.latitude,
      longitude: row.longitude,
      phones: phones,
      emails: emails,
      website: row.website,
      socialLinks: <LeadSource, String>{
        for (final SocialLinkRow link in socialLinks)
          LeadSource.values[link.source]: link.url,
      },
      rating: row.rating,
      reviewCount: row.reviewCount,
      isOpenNow: row.isOpenNow,
      openingHours: row.openingHours,
      sources: <LeadSource>{
        for (final LeadSourceRow source in sources)
          LeadSource.values[source.source],
      },
      confidenceScore: row.confidenceScore,
      discoveredAt: DateTime.fromMillisecondsSinceEpoch(row.discoveredAt),
      isSaved: row.isSaved,
      savedAt: _date(row.savedAt),
      status: LeadStatus.values[row.status],
      tags: <String>[for (final TagRow tag in tags) tag.tag],
      note: row.note,
      reminderAt: _date(row.reminderAt),
      listIds: listIds,
    );
  }

  /// Companions for a lead's child rows.
  static List<ContactPointsCompanion> contactCompanions(Lead lead) {
    final List<ContactPointsCompanion> rows = <ContactPointsCompanion>[];
    int position = 0;
    for (final PhoneContact phone in lead.phones) {
      rows.add(
        ContactPointsCompanion.insert(
          leadId: lead.id,
          kind: 'phone',
          value: phone.value,
          typeLabel: Value<String>(phone.typeLabel),
          phoneKind: Value<int?>(phone.kind.index),
          status: Value<int>(phone.status.index),
          confidence: Value<double>(phone.confidence),
          foundOnUrl: Value<String?>(phone.foundOnUrl),
          foundAt: Value<int?>(phone.foundAt?.millisecondsSinceEpoch),
          isPrimary: Value<bool>(phone.isPrimary),
          position: Value<int>(position++),
        ),
      );
    }
    for (final EmailContact email in lead.emails) {
      rows.add(
        ContactPointsCompanion.insert(
          leadId: lead.id,
          kind: 'email',
          value: email.value,
          typeLabel: Value<String>(email.typeLabel),
          emailRoleBased: Value<bool>(email.isRoleBased),
          emailDisposable: Value<bool>(email.isDisposable),
          emailDomainHasMx: Value<bool>(email.domainHasMx),
          emailMatchesWebsiteDomain: Value<bool>(email.matchesWebsiteDomain),
          status: Value<int>(email.status.index),
          confidence: Value<double>(email.confidence),
          foundOnUrl: Value<String?>(email.foundOnUrl),
          foundAt: Value<int?>(email.foundAt?.millisecondsSinceEpoch),
          isPrimary: Value<bool>(email.isPrimary),
          position: Value<int>(position++),
        ),
      );
    }
    return rows;
  }

  static List<TagsCompanion> tagCompanions(Lead lead) {
    return <TagsCompanion>[
      for (int i = 0; i < lead.tags.length; i++)
        TagsCompanion.insert(
          leadId: lead.id,
          tag: lead.tags[i],
          tagKey: SavedQueryEngine.foldText(lead.tags[i]),
          position: Value<int>(i),
        ),
    ];
  }

  static List<LeadSourcesCompanion> sourceCompanions(Lead lead) {
    return <LeadSourcesCompanion>[
      for (final LeadSource source in lead.sources)
        LeadSourcesCompanion.insert(
          leadId: lead.id,
          source: source.index,
        ),
    ];
  }

  static List<SocialLinksCompanion> socialCompanions(Lead lead) {
    return <SocialLinksCompanion>[
      for (final MapEntry<LeadSource, String> entry
          in lead.socialLinks.entries)
        SocialLinksCompanion.insert(
          leadId: lead.id,
          source: entry.key.index,
          url: entry.value,
        ),
    ];
  }

  static DateTime? _date(int? millis) =>
      millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
}
