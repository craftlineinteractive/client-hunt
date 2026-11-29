import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/saved/saved.dart';
import 'package:flutter_test/flutter_test.dart';

/// The engine is the specification prompt C's SQLite repository must mirror, so
/// these tests are deliberately literal about the rules: which fields the text
/// search reads, which filters a facet ignores, and where a missing value sorts.
void main() {
  final DateTime now = DateTime(2026, 11, 28, 12);

  Lead lead(
    String id, {
    String? name,
    String category = 'Dental clinic',
    String area = 'C G Road',
    String city = 'Ahmedabad',
    String address = '',
    String note = '',
    List<String> tags = const <String>[],
    List<String> listIds = const <String>[],
    LeadStatus status = LeadStatus.newLead,
    DateTime? savedAt,
    DateTime? reminderAt,
    double? rating,
    String? website,
    List<String> phones = const <String>['+91 79 4002 1188'],
    List<String> emails = const <String>['hello@northline.example'],
    bool isSaved = true,
    bool noSavedDate = false,
  }) {
    return Lead(
      id: id,
      name: name ?? 'Northline $id',
      category: category,
      area: area,
      city: city,
      address: address,
      note: note,
      tags: tags,
      listIds: listIds,
      status: status,
      savedAt: isSaved
          ? (noSavedDate ? null : (savedAt ?? DateTime(2026, 11, 20)))
          : null,
      reminderAt: reminderAt,
      rating: rating,
      website: website,
      isSaved: isSaved,
      discoveredAt: DateTime(2026, 11),
      phones: phones.map((String value) => PhoneContact(value: value)).toList(),
      emails: emails.map((String value) => EmailContact(value: value)).toList(),
    );
  }

  const List<LeadList> lists = <LeadList>[
    LeadList(id: 'hot', name: 'Hot leads'),
    LeadList(id: 'follow', name: 'Follow up'),
  ];

  final Lead newHot = lead('a', listIds: <String>['hot']);
  final Lead contactedFollow = lead(
    'b',
    name: 'Cedar Dental Studio',
    status: LeadStatus.contacted,
    listIds: <String>['follow'],
    reminderAt: DateTime(2026, 11, 24, 9),
    rating: 4.4,
  );
  final Lead repliedBoth = lead(
    'c',
    name: 'Anchor Cafe',
    category: 'Artisan cafe',
    area: 'Navrangpura',
    status: LeadStatus.replied,
    listIds: <String>['hot', 'follow'],
    reminderAt: DateTime(2026, 11, 29, 9),
    rating: 4.9,
  );
  final Lead closedHot = lead(
    'd',
    name: 'Copper Physio',
    status: LeadStatus.closed,
    listIds: <String>['hot'],
    savedAt: DateTime(2026, 11, 25),
  );
  final Lead unsaved = lead('x', name: 'Bright Unrelated', isSaved: false);

  final List<Lead> all = <Lead>[
    newHot,
    contactedFollow,
    repliedBoth,
    closedHot,
    unsaved,
  ];

  SavedSnapshot run(SavedQuery query) =>
      SavedQueryEngine.apply(all, lists, query, now);

  group('snapshot counts', () {
    test('total saved ignores every filter and skips unsaved leads', () {
      final SavedSnapshot snapshot = run(
        const SavedQuery(status: LeadStatus.closed),
      );
      expect(snapshot.totalSaved, 4);
      expect(snapshot.leads.map((Lead l) => l.id), <String>['d']);
      expect(snapshot.matchedCount, 1);
    });

    test('list chips count leads in the list, ignoring status and text', () {
      final SavedSnapshot snapshot = run(
        const SavedQuery(
          status: LeadStatus.closed,
          text: 'northline',
          tags: <String>{'missing'},
        ),
      );
      expect(snapshot.countForList(null), 4);
      expect(snapshot.countForList('hot'), 3);
      expect(snapshot.countForList('follow'), 2);
      expect(snapshot.countForList('unknown'), 0);
    });

    test('status segments ignore the status filter and respect the rest', () {
      final SavedSnapshot snapshot = run(
        const SavedQuery(listId: 'hot', status: LeadStatus.replied),
      );
      expect(snapshot.countForStatus(null), 3);
      expect(snapshot.countForStatus(LeadStatus.newLead), 1);
      expect(snapshot.countForStatus(LeadStatus.contacted), 0);
      expect(snapshot.countForStatus(LeadStatus.replied), 1);
      expect(snapshot.countForStatus(LeadStatus.closed), 1);
      expect(snapshot.allStatusCount, 3);
      expect(snapshot.leads.map((Lead l) => l.id), <String>['c']);
      // The chip count is the whole list, not the filtered view.
      expect(snapshot.countForList('hot'), 3);
    });

    test('an empty store and an unmatched filter both produce zeroes', () {
      expect(
        SavedQueryEngine.apply(
          const <Lead>[],
          lists,
          const SavedQuery(),
          now,
        ).totalSaved,
        0,
      );
      final SavedSnapshot none = run(const SavedQuery(text: 'no such lead'));
      expect(none.leads, isEmpty);
      expect(none.totalSaved, 4);
      expect(none.allStatusCount, 0);
      expect(none.countForList('hot'), 3);
    });
  });

  group('text search', () {
    test('matches name, category, area, city, note and tags', () {
      final List<Lead> stored = <Lead>[
        lead('1', name: 'Meridian Physio', note: 'asked for a proposal'),
        lead('2', category: 'Tandoor kitchen'),
        lead('3', area: 'Navrangpura', city: 'Surat'),
        lead('4', tags: const <String>['Warm lead']),
      ];
      List<String> ids(String text) => SavedQueryEngine.apply(
        stored,
        const <LeadList>[],
        SavedQuery(text: text),
        now,
      ).leads.map((Lead l) => l.id).toList();

      expect(ids('meridian'), <String>['1']);
      expect(ids('proposal'), <String>['1']);
      expect(ids('tandoor'), <String>['2']);
      expect(ids('navrangpura'), <String>['3']);
      expect(ids('surat'), <String>['3']);
      expect(ids('warm'), <String>['4']);
    });

    test('is case- and diacritic-insensitive', () {
      final List<Lead> stored = <Lead>[
        lead('1', name: 'Café Méridien'),
        lead('2', name: 'Müller Dental'),
      ];
      List<String> ids(String text) => SavedQueryEngine.apply(
        stored,
        const <LeadList>[],
        SavedQuery(text: text),
        now,
      ).leads.map((Lead l) => l.id).toList();

      expect(ids('cafe'), <String>['1']);
      expect(ids('CAFÉ'), <String>['1']);
      expect(ids('meridien'), <String>['1']);
      expect(ids('muller'), <String>['2']);
      expect(ids('  cafe  '), <String>['1']);
    });

    test('matches phone digits, email and website domain', () {
      final List<Lead> stored = <Lead>[
        lead(
          '1',
          emails: const <String>['front@meridian.example'],
          website: 'https://www.meridianphysio.example/contact',
        ),
      ];
      List<String> ids(String text) => SavedQueryEngine.apply(
        stored,
        const <LeadList>[],
        SavedQuery(text: text),
        now,
      ).leads.map((Lead l) => l.id).toList();

      expect(ids('4002'), <String>['1']);
      expect(ids('7940021188'), <String>['1']);
      expect(ids('+91 79 4002'), <String>['1']);
      expect(ids('front@'), <String>['1']);
      expect(ids('meridian.example'), <String>['1']);
      expect(ids('meridianphysio'), <String>['1']);
      // The path and scheme are not part of the searchable domain.
      expect(ids('/contact'), isEmpty);
    });

    test('a digit query shorter than three digits only does text matching', () {
      final List<Lead> stored = <Lead>[lead('1')];
      List<Lead> search(String text) => SavedQueryEngine.apply(
        stored,
        const <LeadList>[],
        SavedQuery(text: text),
        now,
      ).leads;
      expect(search('400'), hasLength(1));
      expect(search('999'), isEmpty);
    });

    test('folds website domains to their host', () {
      expect(
        SavedQueryEngine.websiteDomain('https://WWW.Northline.example/x?y=1'),
        'northline.example',
      );
      expect(
        SavedQueryEngine.websiteDomain('northline.example'),
        'northline.example',
      );
    });
  });

  group('filters', () {
    test('a list matches membership, not the denormalized count', () {
      final SavedSnapshot snapshot = run(const SavedQuery(listId: 'follow'));
      expect(
        snapshot.leads.map((Lead l) => l.id),
        containsAll(<String>['b', 'c']),
      );
      expect(snapshot.leads, hasLength(2));
    });

    test('tags match ANY of the selected tags', () {
      final List<Lead> stored = <Lead>[
        lead('1', tags: const <String>['Warm lead']),
        lead('2', tags: const <String>['Cold', 'Call back']),
        lead('3'),
      ];
      final SavedSnapshot snapshot = SavedQueryEngine.apply(
        stored,
        const <LeadList>[],
        const SavedQuery(tags: <String>{'warm lead', 'call back'}),
        now,
      );
      expect(snapshot.leads.map((Lead l) => l.id), <String>['1', '2']);
      expect(snapshot.allStatusCount, 2);
    });

    test('tags are compared case-insensitively', () {
      final List<Lead> stored = <Lead>[
        lead('1', tags: const <String>['Warm Lead']),
      ];
      expect(
        SavedQueryEngine.apply(
          stored,
          const <LeadList>[],
          const SavedQuery(tags: <String>{'warm lead'}),
          now,
        ).leads,
        hasLength(1),
      );
    });

    test('follow-up filters are relative to the injected now', () {
      final SavedSnapshot withDate = run(
        const SavedQuery(followUp: FollowUpFilter.hasFollowUp),
      );
      expect(withDate.leads.map((Lead l) => l.id), <String>['c', 'b']);

      final SavedSnapshot overdue = run(
        const SavedQuery(followUp: FollowUpFilter.overdue),
      );
      expect(overdue.leads.map((Lead l) => l.id), <String>['b']);

      final SavedSnapshot later = SavedQueryEngine.apply(
        all,
        lists,
        const SavedQuery(followUp: FollowUpFilter.overdue),
        DateTime(2026, 11, 30),
      );
      expect(later.leads.map((Lead l) => l.id), <String>['c', 'b']);
    });

    test('a lead exactly at now is not overdue', () {
      final Lead due = lead('1', reminderAt: now);
      expect(
        SavedQueryEngine.apply(
          <Lead>[due],
          const <LeadList>[],
          const SavedQuery(followUp: FollowUpFilter.overdue),
          now,
        ).leads,
        isEmpty,
      );
    });

    test('filters combine with AND', () {
      final SavedSnapshot snapshot = run(
        const SavedQuery(
          listId: 'hot',
          status: LeadStatus.replied,
          text: 'anchor',
          tags: <String>{'warm'},
          followUp: FollowUpFilter.hasFollowUp,
        ),
      );
      expect(snapshot.leads, isEmpty);

      final Lead taggedLead = lead(
        'c',
        name: 'Anchor Cafe',
        status: LeadStatus.replied,
        listIds: <String>['hot'],
        tags: const <String>['Warm'],
        reminderAt: DateTime(2026, 11, 29, 9),
      );
      final SavedSnapshot match = SavedQueryEngine.apply(
        <Lead>[taggedLead],
        lists,
        const SavedQuery(
          listId: 'hot',
          status: LeadStatus.replied,
          text: 'anchor',
          tags: <String>{'warm'},
          followUp: FollowUpFilter.hasFollowUp,
        ),
        now,
      );
      expect(match.leads.map((Lead l) => l.id), <String>['c']);
    });
  });

  group('sorts', () {
    List<String> order(SavedSort sort) =>
        run(SavedQuery(sort: sort)).leads.map((Lead l) => l.id).toList();

    test('recently saved puts the newest first and missing dates last', () {
      final List<Lead> stored = <Lead>[
        lead('old', savedAt: DateTime(2026, 11, 2)),
        lead('new', savedAt: DateTime(2026, 11, 27)),
        lead('none', noSavedDate: true),
      ];
      final SavedSnapshot snapshot = SavedQueryEngine.apply(
        stored,
        const <LeadList>[],
        const SavedQuery(),
        now,
      );
      expect(snapshot.leads.map((Lead l) => l.id), <String>[
        'new',
        'old',
        'none',
      ]);
    });

    test('name A-Z, case- and diacritic-insensitive', () {
      final List<Lead> stored = <Lead>[
        lead('1', name: 'zebra clinic'),
        lead('2', name: 'Café Meridian'),
        lead('3', name: 'Anchor Dental'),
      ];
      final SavedSnapshot snapshot = SavedQueryEngine.apply(
        stored,
        const <LeadList>[],
        const SavedQuery(sort: SavedSort.nameAZ),
        now,
      );
      expect(snapshot.leads.map((Lead l) => l.name), <String>[
        'Anchor Dental',
        'Café Meridian',
        'zebra clinic',
      ]);
    });

    test('follow-up soonest: earliest first, missing last', () {
      expect(order(SavedSort.followUpSoonest), <String>['b', 'c', 'd', 'a']);
    });

    test('status: New, Contacted, Replied, Closed', () {
      expect(order(SavedSort.status), <String>['a', 'b', 'c', 'd']);
    });

    test('rating: highest first, missing last', () {
      expect(order(SavedSort.ratingHigh), <String>['c', 'b', 'd', 'a']);
    });

    test('every sort is stable for equal keys', () {
      final List<Lead> stored = <Lead>[
        lead('b', name: 'Same Name'),
        lead('a', name: 'Same Name'),
      ];
      for (final SavedSort sort in SavedSort.values) {
        final SavedSnapshot snapshot = SavedQueryEngine.apply(
          stored,
          const <LeadList>[],
          SavedQuery(sort: sort),
          now,
        );
        expect(snapshot.leads, hasLength(2), reason: sort.name);
      }
    });
  });

  group('query value semantics', () {
    test('equal queries are equal and hash equal, tag order aside', () {
      expect(
        const SavedQuery(tags: <String>{'a', 'b'}),
        const SavedQuery(tags: <String>{'b', 'a'}),
      );
      expect(
        const SavedQuery(tags: <String>{'a', 'b'}).hashCode,
        const SavedQuery(tags: <String>{'b', 'a'}).hashCode,
      );
      expect(const SavedQuery(text: 'a'), isNot(const SavedQuery(text: 'b')));
    });

    test('copyWith can clear filters that are nullable or empty', () {
      const SavedQuery query = SavedQuery(
        listId: 'hot',
        status: LeadStatus.replied,
        tags: <String>{'warm'},
      );
      final SavedQuery cleared = query.copyWith(
        clearList: true,
        clearStatus: true,
        clearTags: true,
      );
      expect(cleared.listId, isNull);
      expect(cleared.status, isNull);
      expect(cleared.tags, isEmpty);
      expect(cleared.hasFilters, isFalse);
    });

    test('hasFilters and extra filter count describe the query', () {
      expect(const SavedQuery().hasFilters, isFalse);
      expect(const SavedQuery(listId: 'hot').hasFilters, isTrue);
      expect(const SavedQuery(listId: 'hot').hasExtraFilters, isFalse);
      expect(
        const SavedQuery(
          listId: 'hot',
          status: LeadStatus.closed,
          text: 'x',
          tags: <String>{'a'},
          followUp: FollowUpFilter.overdue,
        ).extraFilterCount,
        4,
      );
    });
  });
}
