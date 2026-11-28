import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/entitlements/entitlements.dart';
import 'package:clienthunt/domain/entitlements/feature_gate.dart';
import 'package:clienthunt/domain/leads/crm_rules.dart';
import 'package:clienthunt/domain/leads/lead_save_controller.dart';
import 'package:clienthunt/domain/leads/lead_text_formatter.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

/// The pure Lead Detail rules: the copy/share block, the tag and note limits, and
/// the shared save controller that both Results and Lead Detail use.
void main() {
  final Lead full = Lead(
    id: 'lead-full',
    name: 'Meridian Physiotherapy Studio',
    category: 'Physiotherapy clinic',
    address: '204, Meridian Arcade, C G Road, Ahmedabad, Gujarat 380006',
    area: 'C G Road',
    city: 'Ahmedabad',
    state: 'Gujarat',
    phones: const <PhoneContact>[
      PhoneContact(value: '+91 79 4002 1188', kind: PhoneKind.landline),
      PhoneContact(value: '+91 98250 44112', kind: PhoneKind.mobile),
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
    confidenceScore: 90,
    discoveredAt: _fixed,
  );

  group('LeadTextFormatter', () {
    test('writes name, category/area, contacts, links, then rating', () {
      final List<String> lines = LeadTextFormatter.format(full).split('\n');

      expect(lines, <String>[
        'Meridian Physiotherapy Studio',
        'Physiotherapy clinic · C G Road, Ahmedabad',
        '+91 79 4002 1188 (Landline)',
        '+91 98250 44112 (Mobile)',
        'hello@meridianphysio.example',
        'meridianphysio.example',
        '204, Meridian Arcade, C G Road, Ahmedabad, Gujarat 380006',
        'Instagram: https://instagram.com/meridianphysio',
        'Rating: 4.6 (92 reviews)',
      ]);
    });

    test('skips empty fields instead of leaving blank lines', () {
      final Lead bare = Lead(
        id: 'bare',
        name: 'Studio Pamplemousse',
        category: 'Design studio',
        discoveredAt: _fixed,
      );

      expect(
        LeadTextFormatter.format(bare),
        'Studio Pamplemousse\nDesign studio',
      );
    });

    test('omits social links when the caller is not allowed to see them', () {
      final String text = LeadTextFormatter.format(
        full,
        includeSocialLinks: false,
      );

      expect(text, isNot(contains('Instagram')));
      expect(text, contains('hello@meridianphysio.example'));
    });

    test('rating without reviews still prints', () {
      final Lead rated = Lead(
        id: 'rated',
        name: 'Copper Kettle',
        rating: 4.7,
        discoveredAt: _fixed,
      );

      expect(LeadTextFormatter.format(rated), contains('Rating: 4.7'));
      expect(LeadTextFormatter.format(rated), isNot(contains('reviews')));
    });

    test('keeps long values intact', () {
      final Lead long = Lead(
        id: 'long',
        name: 'Shreeji Multi-Speciality Dental, Orthodontic and Implant Centre',
        address:
            'Shop 4-7, Third Floor, Shreeji Business Hub, Opposite Sardar Patel '
            'Stadium, Near Navrangpura Bus Stand, Navrangpura, Ahmedabad',
        discoveredAt: _fixed,
      );

      final String text = LeadTextFormatter.format(long);
      expect(text, contains('Implant Centre'));
      expect(text, contains('Near Navrangpura Bus Stand'));
    });

    test('never claims a value was checked', () {
      final String text = LeadTextFormatter.format(full).toLowerCase();
      expect(text, isNot(contains('verified')));
      expect(text, isNot(contains('verify')));
    });
  });

  group('CrmRules', () {
    test('normalizes by trimming and collapsing whitespace', () {
      expect(CrmRules.normalizeTag('  Hot   lead '), 'Hot lead');
      expect(CrmRules.normalizeTag('\t'), '');
    });

    test('rejects an empty tag', () {
      expect(
        CrmRules.validateTag('   ', existing: const <String>[]),
        TagError.empty,
      );
    });

    test('rejects a tag over 24 characters', () {
      expect(
        CrmRules.validateTag('a' * 25, existing: const <String>[]),
        TagError.tooLong,
      );
      expect(
        CrmRules.validateTag('a' * 24, existing: const <String>[]),
        isNull,
      );
    });

    test('rejects characters outside letters, numbers, space, - _ and &', () {
      expect(
        CrmRules.validateTag('Hot lead!', existing: const <String>[]),
        TagError.invalidCharacters,
      );
      expect(
        CrmRules.validateTag('B2B & retail-2026_x', existing: const <String>[]),
        isNull,
      );
    });

    test('rejects a duplicate regardless of case and spacing', () {
      expect(
        CrmRules.validateTag('hot  LEAD', existing: const <String>['Hot lead']),
        TagError.duplicate,
      );
    });

    test('rejects an 11th tag', () {
      final List<String> ten = <String>[
        for (int index = 0; index < CrmRules.maxTags; index++) 'tag $index',
      ];

      expect(
        CrmRules.validateTag('eleven', existing: ten),
        TagError.tooManyTags,
      );
    });

    test('hasCrmData covers note, tag, status and follow-up date', () {
      final Lead bare = Lead(id: 'b', name: 'B', discoveredAt: _fixed);
      expect(CrmRules.hasCrmData(bare), isFalse);

      expect(CrmRules.hasCrmData(bare.copyWith(note: 'Called')), isTrue);
      expect(
        CrmRules.hasCrmData(bare.copyWith(tags: const <String>['Hot'])),
        isTrue,
      );
      expect(
        CrmRules.hasCrmData(bare.copyWith(status: LeadStatus.contacted)),
        isTrue,
      );
      expect(
        CrmRules.hasCrmData(
          bare.copyWith(reminderAt: DateTime(2026, 12, 1, 10)),
        ),
        isTrue,
      );
    });

    test('clamps a note to 2000 characters', () {
      expect(CrmRules.clampNote('a' * 2500), hasLength(CrmRules.maxNoteLength));
      expect(CrmRules.clampNote('short'), 'short');
    });
  });

  group('watchAllTags', () {
    test('lists the distinct tags across saved leads, sorted', () async {
      final DummyDataSet data = DummyData.build(now: DateTime(2026, 11, 26));
      final FakeLeadRepository repository = FakeLeadRepository(
        data: data,
        latency: Duration.zero,
      );
      await repository.saveLead(
        data.dentistResults[1].copyWith(
          tags: const <String>['hot lead', 'Cafes'],
        ),
      );

      final List<String> tags = await repository.watchAllTags().first;

      expect(tags, containsAll(<String>['Hot lead', 'Cafes']));
      expect(
        tags.where((String tag) => tag.toLowerCase() == 'hot lead'),
        hasLength(1),
      );
      final List<String> sorted = List<String>.of(tags)
        ..sort(
          (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
        );
      expect(tags, sorted);
    });
  });

  group('LeadSaveController', () {
    late DummyDataSet data;
    late FakeLeadRepository repository;
    late LeadSaveController free;
    late LeadSaveController pro;

    setUp(() {
      data = DummyData.build(now: DateTime(2026, 11, 26));
      repository = FakeLeadRepository(data: data, latency: Duration.zero);
      free = LeadSaveController(
        repository: repository,
        gate: const FeatureGate(freeEntitlements),
      );
      pro = LeadSaveController(
        repository: repository,
        gate: const FeatureGate(proEntitlements),
      );
    });

    test('save, unsave and toggle follow the store', () async {
      // A store with nothing saved, so the Free cap still has room.
      final FakeLeadRepository empty = FakeLeadRepository(
        data: DummyDataSet(
          dentistResults: data.dentistResults,
          savedLeads: const <Lead>[],
          lists: const <LeadList>[],
          recentSearches: data.recentSearches,
          searchesRemainingToday: 3,
          sampleLeads: data.sampleLeads,
        ),
        latency: Duration.zero,
      );
      final LeadSaveController saver = LeadSaveController(
        repository: empty,
        gate: const FeatureGate(freeEntitlements),
      );
      final Lead lead = data.sampleLeads.firstWhere(
        (Lead lead) => lead.id == DummyData.sampleNoEmailLeadId,
      );

      expect(await saver.save(lead), LeadSaveOutcome.saved);
      final Lead stored = (await empty.getLead(lead.id))!;
      expect(stored.isSaved, isTrue);

      expect(await saver.toggle(stored), LeadSaveOutcome.unsaved);
      expect((await empty.getLead(lead.id))?.isSaved ?? false, isFalse);
    });

    test('ensureSaved is a no-op for a saved lead', () async {
      final Lead saved = data.savedLeads.first;

      expect(await free.ensureSaved(saved), LeadSaveOutcome.saved);
      expect(await repository.savedCount(), data.savedLeads.length);
    });

    test('the Free cap refuses the save and writes nothing', () async {
      for (final Lead lead in data.savedLeads) {
        await repository.saveLead(lead);
      }
      final Lead candidate = data.sampleLeads.firstWhere(
        (Lead lead) => lead.id == DummyData.sampleNoEmailLeadId,
      );

      expect(await free.ensureSaved(candidate), LeadSaveOutcome.limitReached);
      expect(
        await repository.savedCount(),
        data.savedLeads.length,
        reason: 'a refused save must not add a lead',
      );
      expect(
        (await repository.getLead(candidate.id))!.isSaved,
        isFalse,
        reason: 'a refused save must not store a partial lead',
      );
    });

    test('Pro has no cap', () async {
      for (final Lead lead in data.savedLeads) {
        await repository.saveLead(lead);
      }
      final Lead candidate = data.sampleLeads.firstWhere(
        (Lead lead) => lead.id == DummyData.sampleNoEmailLeadId,
      );

      expect(await pro.ensureSaved(candidate), LeadSaveOutcome.saved);
    });
  });
}

final DateTime _fixed = DateTime(2026, 11, 26);
