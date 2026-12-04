import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/database_seeder.dart';
import 'package:clienthunt/data/db/db_lead_repository.dart';
import 'package:clienthunt/data/fake/dummy_data.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/saved/saved.dart';
import 'package:flutter_test/flutter_test.dart';

/// Differential test: the same rows and the same query, answered once by
/// `SavedQueryEngine` (the specification) and once by SQL. Every visible id, in
/// order, and every count must match.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);

  late _Dataset dataset;
  late AppDatabase db;
  late DbLeadRepository repository;

  setUpAll(() async {
    dataset = _edgeDataset(now);
    db = AppDatabase.memory();
    await DatabaseSeeder(
      db,
      clock: () => now,
    ).replaceAll(leads: dataset.leads, lists: dataset.lists);
    repository = DbLeadRepository(db, clock: () => now);
  });

  tearDownAll(() async {
    await db.close();
  });

  test('every filter, sort and count matches the engine', () async {
    final List<SavedQuery> queries = _queries();
    expect(queries.length, greaterThanOrEqualTo(150));

    int differences = 0;
    final StringBuffer report = StringBuffer();
    for (final SavedQuery query in queries) {
      final SavedSnapshot expected = SavedQueryEngine.apply(
        dataset.leads,
        dataset.lists,
        query,
        now,
      );
      final SavedSnapshot actual = await repository.watchSaved(query).first;
      final String? difference = _compare(expected, actual);
      if (difference != null) {
        differences++;
        report.writeln('$query\n  $difference');
      }
    }
    expect(differences, 0, reason: report.toString());
  });

  test('the 128-lead store matches the engine', () async {
    final DummyDataSet store = DummyData.build(now: now);
    await _parity(
      leads: store.savedLeads,
      lists: store.lists,
      clock: now,
      name: '128',
    );
  });

  test('the 1000-lead store matches the engine', () async {
    await _parity(
      leads: DummyData.largeSaved(now: now),
      lists: DummyData.largeSavedLists(),
      clock: now,
      name: '1000',
    );
  });
}

/// Compares one query on a freshly seeded in-memory database.
Future<void> _parity({
  required List<Lead> leads,
  required List<LeadList> lists,
  required DateTime clock,
  required String name,
}) async {
  final AppDatabase db = AppDatabase.memory();
  await DatabaseSeeder(
    db,
    clock: () => clock,
  ).replaceAll(leads: leads, lists: lists);
  final DbLeadRepository repository = DbLeadRepository(db, clock: () => clock);

  final List<SavedQuery> queries = _queries();
  final StringBuffer report = StringBuffer();
  int differences = 0;
  for (final SavedQuery query in queries) {
    final SavedSnapshot expected = SavedQueryEngine.apply(
      leads,
      lists,
      query,
      clock,
    );
    final SavedSnapshot actual = await repository.watchSaved(query).first;
    final String? difference = _compare(expected, actual);
    if (difference != null) {
      differences++;
      report.writeln('$query\n  $difference');
    }
  }
  await db.close();
  expect(differences, 0, reason: '$name store\n$report');
}

String? _compare(SavedSnapshot expected, SavedSnapshot actual) {
  final List<String> expectedIds = <String>[
    for (final Lead lead in expected.leads) lead.id,
  ];
  final List<String> actualIds = <String>[
    for (final Lead lead in actual.leads) lead.id,
  ];
  if (expectedIds.join(',') != actualIds.join(',')) {
    return 'order: expected ${expectedIds.length} '
        '[$expectedIds] got ${actualIds.length} [$actualIds]';
  }
  if (expected.totalSaved != actual.totalSaved) {
    return 'totalSaved: ${expected.totalSaved} != ${actual.totalSaved}';
  }
  if (expected.matchedCount != actual.matchedCount) {
    return 'matchedCount: ${expected.matchedCount} != ${actual.matchedCount}';
  }
  if (!_sameCounts(expected.listCounts, actual.listCounts)) {
    return 'listCounts: ${expected.listCounts} != ${actual.listCounts}';
  }
  if (!_sameStatusCounts(expected.statusCounts, actual.statusCounts)) {
    return 'statusCounts: ${expected.statusCounts} != ${actual.statusCounts}';
  }
  return null;
}

bool _sameCounts(Map<String, int> a, Map<String, int> b) {
  if (a.length != b.length) {
    return false;
  }
  for (final MapEntry<String, int> entry in a.entries) {
    if (b[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

bool _sameStatusCounts(Map<LeadStatus, int> a, Map<LeadStatus, int> b) {
  for (final LeadStatus status in LeadStatus.values) {
    if ((a[status] ?? 0) != (b[status] ?? 0)) {
      return false;
    }
  }
  return true;
}

/// Every filter alone and combined, every sort, and text that includes the
/// characters `LIKE` treats specially.
List<SavedQuery> _queries() {
  const List<String> texts = <String>[
    '',
    'dental',
    'cafe',
    'ahmedabad',
    '7940',
    '+91 79 4002 1188',
    'caf\u00e9',
    'muller',
    'example',
    'hot lead',
    '%',
    '_',
    '\\',
    "'",
    '"',
  ];
  const List<String?> lists = <String?>[
    null,
    'list-hot',
    'list-follow-up',
    'list-dentists',
    'list-cafes',
    'missing',
  ];
  const List<Set<String>> tagSets = <Set<String>>[
    <String>{},
    <String>{'Hot lead'},
    <String>{'Dentists', 'Cafes'},
    <String>{'hot LEAD'},
  ];

  final List<SavedQuery> queries = <SavedQuery>[];

  for (final String text in texts) {
    for (final SavedSort sort in SavedSort.values) {
      queries.add(SavedQuery(text: text, sort: sort));
    }
  }
  for (final String? listId in lists) {
    for (final SavedSort sort in SavedSort.values) {
      queries.add(SavedQuery(listId: listId, sort: sort));
    }
  }
  for (final LeadStatus? status in <LeadStatus?>[null, ...LeadStatus.values]) {
    for (final String? listId in lists) {
      queries.add(SavedQuery(status: status, listId: listId));
    }
  }
  for (final FollowUpFilter followUp in FollowUpFilter.values) {
    for (final SavedSort sort in SavedSort.values) {
      for (final String text in <String>['', 'dental']) {
        queries.add(SavedQuery(followUp: followUp, sort: sort, text: text));
      }
    }
  }
  for (final Set<String> tags in tagSets) {
    for (final SavedSort sort in SavedSort.values) {
      queries.add(SavedQuery(tags: tags, sort: sort));
    }
  }
  for (final LeadStatus status in LeadStatus.values) {
    for (final FollowUpFilter followUp in FollowUpFilter.values) {
      for (final String text in <String>['a', 'cafe']) {
        queries.add(
          SavedQuery(
            status: status,
            followUp: followUp,
            text: text,
            tags: const <String>{'Hot lead'},
            sort: SavedSort.nameAZ,
          ),
        );
      }
    }
  }
  for (final LeadStatus status in LeadStatus.values) {
    for (final String? listId in lists) {
      queries.add(
        SavedQuery(
          status: status,
          listId: listId,
          text: 'a',
          sort: SavedSort.status,
        ),
      );
    }
  }
  return queries;
}

/// A deliberately awkward store: diacritics, `LIKE` metacharacters, quotes,
/// backslashes, missing ratings and follow-ups, ten tags, many lists and names
/// that differ only by case or spacing.
_Dataset _edgeDataset(DateTime now) {
  final List<LeadList> lists = <LeadList>[
    const LeadList(id: 'list-edge-list-1', name: 'Edge list 1'),
    const LeadList(id: 'list-edge-list-2', name: 'Edge list 2'),
    const LeadList(id: 'list-hot', name: 'Hot leads'),
  ];

  Lead lead({
    required String id,
    required String name,
    String category = 'Cafe',
    String note = '',
    List<String> tags = const <String>[],
    List<String> listIds = const <String>[],
    double? rating,
    DateTime? reminderAt,
    LeadStatus status = LeadStatus.newLead,
    String? website,
    String phone = '+91 00000 10001',
    String? email,
    int dayOffset = 0,
  }) {
    return Lead(
      id: id,
      name: name,
      category: category,
      address: '12 Meridian Road',
      area: 'Navrangpura',
      city: 'Ahmedabad',
      state: 'Gujarat',
      phones: <PhoneContact>[
        PhoneContact(
          value: phone,
          kind: PhoneKind.mobile,
          status: ValidationStatus.likelyValid,
          confidence: 0.8,
          isPrimary: true,
        ),
      ],
      emails: <EmailContact>[
        if (email != null)
          EmailContact(
            value: email,
            status: ValidationStatus.likelyValid,
            confidence: 0.7,
            isPrimary: true,
          ),
      ],
      website: website,
      rating: rating,
      reviewCount: rating == null ? null : 42,
      sources: const <LeadSource>{LeadSource.maps},
      confidenceScore: 70,
      discoveredAt: now.subtract(const Duration(days: 3)),
      isSaved: true,
      savedAt: now.subtract(Duration(days: dayOffset, hours: dayOffset % 5)),
      status: status,
      tags: tags,
      note: note,
      reminderAt: reminderAt,
      listIds: listIds,
    );
  }

  return _Dataset(
    leads: <Lead>[
      lead(
        id: 'edge-01',
        name: 'Caf\u00e9 M\u00fcller 100%',
        note: 'Quote "50% off" \\ done',
        tags: const <String>['Hot lead', 'Cafes'],
        listIds: const <String>['list-edge-list-1'],
        rating: 4.6,
        reminderAt: now.subtract(const Duration(days: 2)),
        status: LeadStatus.contacted,
        website: 'https://www.cafe-muller.example/menu',
        phone: '+91 00000 79400',
        email: 'hello@cafe-muller.example',
      ),
      lead(
        id: 'edge-02',
        name: 'Cedar_Dental',
        category: 'Dental clinic',
        note: 'underscore_test and 50%_off',
        tags: const <String>['Dentists'],
        listIds: const <String>['list-edge-list-2', 'list-hot'],
        reminderAt: now.add(const Duration(days: 2)),
        status: LeadStatus.replied,
        phone: '+91 00000 79401',
        website: 'cedar-dental.example',
        dayOffset: 1,
      ),
      lead(
        id: 'edge-03',
        name: 'Cedar Dental',
        category: 'Dental clinic',
        listIds: const <String>['list-hot'],
        rating: 4.9,
        phone: '+91 00000 79402',
        dayOffset: 2,
      ),
      lead(
        id: 'edge-04',
        name: 'cedar dental ',
        category: 'Dental clinic',
        status: LeadStatus.closed,
        phone: '+91 00000 79403',
        dayOffset: 3,
      ),
      lead(
        id: 'edge-05',
        name: 'O\'Neill & Sons',
        note: "apostrophe ' and backslash \\ and tab\t",
        tags: const <String>[
          'T1',
          'T2',
          'T3',
          'T4',
          'T5',
          'T6',
          'T7',
          'T8',
          'T9',
          'T10',
        ],
        listIds: const <String>['list-edge-list-1', 'list-edge-list-2'],
        rating: 3.2,
        status: LeadStatus.contacted,
        phone: '+91 00000 79404',
        dayOffset: 4,
      ),
      lead(
        id: 'edge-06',
        name: 'Very Long Note Cafe',
        note: 'A' * 1500,
        status: LeadStatus.replied,
        phone: '+91 00000 79405',
        dayOffset: 5,
      ),
      lead(
        id: 'edge-07',
        name: 'No Rating No Followup',
        phone: '+91 00000 79406',
        dayOffset: 6,
      ),
      lead(
        id: 'edge-08',
        name: 'Umlaut \u00dcber Cafe',
        listIds: const <String>['list-hot'],
        rating: 2.5,
        reminderAt: now.subtract(const Duration(hours: 6)),
        status: LeadStatus.closed,
        phone: '+91 00000 79407',
        dayOffset: 7,
      ),
    ],
    lists: lists,
  );
}

class _Dataset {
  const _Dataset({required this.leads, required this.lists});

  final List<Lead> leads;
  final List<LeadList> lists;
}
