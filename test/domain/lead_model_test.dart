import 'package:clienthunt/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// Model-level rules the screens depend on. `Lead.asUnsaved` is what Lead Detail
/// shows after an unsave, so it must clear exactly the private fields and keep
/// everything the business is.
void main() {
  final DateTime now = DateTime(2026, 11, 28, 10);

  Lead saved() => Lead(
    id: 'lead-1',
    name: 'Meridian Physiotherapy Studio',
    category: 'Physiotherapy clinic',
    address: '204 Meridian Arcade, C G Road',
    area: 'C G Road',
    city: 'Ahmedabad',
    state: 'Gujarat',
    latitude: 23.02,
    longitude: 72.56,
    phones: const <PhoneContact>[
      PhoneContact(value: '+91 79 4002 1188', kind: PhoneKind.landline),
    ],
    emails: const <EmailContact>[
      EmailContact(value: 'hello@meridianphysio.example'),
    ],
    website: 'meridianphysio.example',
    socialLinks: const <LeadSource, String>{
      LeadSource.instagram: 'https://instagram.com/meridianphysio',
    },
    rating: 4.6,
    reviewCount: 92,
    isOpenNow: true,
    openingHours: 'Mon-Sat, 8AM-9PM',
    sources: const <LeadSource>{LeadSource.maps},
    confidenceScore: 91,
    discoveredAt: now,
    isSaved: true,
    savedAt: now,
    status: LeadStatus.contacted,
    tags: const <String>['Warm lead'],
    note: 'Asked for a proposal',
    reminderAt: now.add(const Duration(days: 2)),
    listIds: const <String>['list-hot'],
  );

  test('asUnsaved clears saved state and every CRM field', () {
    final Lead unsaved = saved().asUnsaved();

    expect(unsaved.isSaved, isFalse);
    expect(unsaved.savedAt, isNull);
    expect(unsaved.status, LeadStatus.newLead);
    expect(unsaved.tags, isEmpty);
    expect(unsaved.note, isEmpty);
    expect(unsaved.reminderAt, isNull);
    expect(unsaved.listIds, isEmpty);
  });

  test('asUnsaved keeps everything discovered about the business', () {
    final Lead original = saved();
    final Lead unsaved = original.asUnsaved();

    expect(unsaved.id, original.id);
    expect(unsaved.name, original.name);
    expect(unsaved.category, original.category);
    expect(unsaved.address, original.address);
    expect(unsaved.area, original.area);
    expect(unsaved.city, original.city);
    expect(unsaved.state, original.state);
    expect(unsaved.country, 'India');
    expect(unsaved.latitude, original.latitude);
    expect(unsaved.longitude, original.longitude);
    expect(unsaved.phones, original.phones);
    expect(unsaved.emails, original.emails);
    expect(unsaved.website, original.website);
    expect(unsaved.socialLinks, original.socialLinks);
    expect(unsaved.rating, original.rating);
    expect(unsaved.reviewCount, original.reviewCount);
    expect(unsaved.isOpenNow, original.isOpenNow);
    expect(unsaved.openingHours, original.openingHours);
    expect(unsaved.sources, original.sources);
    expect(unsaved.confidenceScore, original.confidenceScore);
    expect(unsaved.discoveredAt, original.discoveredAt);
  });

  test('asUnsaved on an unsaved lead is a no-op for the CRM fields', () {
    final Lead bare = saved().asUnsaved();
    final Lead twice = bare.asUnsaved();

    expect(twice, bare);
  });
}
