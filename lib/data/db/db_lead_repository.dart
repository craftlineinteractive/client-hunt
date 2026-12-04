import 'package:drift/drift.dart';

import '../../domain/leads/crm_rules.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/lead_repository.dart';
import '../../domain/repositories/repository_exception.dart';
import '../../domain/saved/saved.dart';
import 'app_database.dart';
import 'lead_mapper.dart';

/// The SQLite implementation of [LeadRepository].
///
/// Every rule the Saved screen shows is answered by SQL, not by Dart:
///
/// * filters become `WHERE` clauses with bound parameters;
/// * sorting becomes `ORDER BY`, with the engine's missing-values-last rule
///   expressed as `x IS NULL` first;
/// * text search uses the precomputed `search_text` / `search_digits` columns
///   built by `LeadSearchText`, so `LIKE` matches exactly what
///   `SavedQueryEngine.matchesText` matches.
///
/// `SavedQueryEngine` remains the specification; `test/data/db/parity_test.dart`
/// compares this class against it query by query.
class DbLeadRepository implements LeadRepository {
  DbLeadRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;

  /// The clock "overdue" is measured against. Injectable so tests are stable.
  final DateTime Function() _clock;

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------

  @override
  Stream<SavedSnapshot> watchSaved(SavedQuery query) {
    return _changes(<ResultSetImplementation<dynamic, dynamic>>{
      _db.leads,
      _db.lists,
      _db.listMembers,
      _db.tags,
      _db.contactPoints,
      _db.leadSources,
      _db.socialLinks,
    }).asyncMap<SavedSnapshot>((void _) => _snapshot(query)).distinct();
  }

  /// One consistent read: the visible rows and all four counts.
  Future<SavedSnapshot> _snapshot(SavedQuery query) async {
    final DateTime now = _clock();
    try {
      return await _db.transaction<SavedSnapshot>(() async {
        final _SavedFilter facet = _filter(query, now, includeStatus: false);
        final _SavedFilter visible = _filter(query, now, includeStatus: true);

        final int totalSaved = await _count();
        final List<LeadList> lists = await _listRows();
        final Map<String, int> listCounts = <String, int>{
          for (final LeadList list in lists) list.id: list.count,
        };
        final Map<LeadStatus, int> statusCounts = <LeadStatus, int>{
          for (final LeadStatus status in LeadStatus.values) status: 0,
        };

        final List<QueryRow> groups = await _db
            .customSelect(
              'SELECT leads.status AS status, COUNT(*) AS c '
              'FROM leads WHERE ${facet.sql} GROUP BY leads.status',
              variables: facet.variables,
            )
            .get();
        for (final QueryRow row in groups) {
          statusCounts[LeadStatus.values[row.read<int>('status')]] = row
              .read<int>('c');
        }

        final List<QueryRow> idRows = await _db
            .customSelect(
              'SELECT leads.id AS id FROM leads WHERE ${visible.sql} '
              'ORDER BY ${_orderBy(query.sort)}',
              variables: visible.variables,
            )
            .get();
        final List<String> ids = <String>[
          for (final QueryRow row in idRows) row.read<String>('id'),
        ];
        final List<Lead> leads = await _loadLeads(ids);

        return SavedSnapshot(
          leads: List<Lead>.unmodifiable(leads),
          totalSaved: totalSaved,
          listCounts: Map<String, int>.unmodifiable(listCounts),
          statusCounts: Map<LeadStatus, int>.unmodifiable(statusCounts),
          matchedCount: leads.length,
        );
      });
    } catch (error) {
      throw RepositoryException(RepositoryException.readMessage, cause: error);
    }
  }

  @override
  Future<Lead?> getLead(String id) async {
    try {
      final List<Lead> leads = await _loadLeads(<String>[id]);
      return leads.isEmpty ? null : leads.first;
    } catch (error) {
      throw RepositoryException(RepositoryException.readMessage, cause: error);
    }
  }

  @override
  Stream<List<LeadList>> watchLists() {
    return _changes(<ResultSetImplementation<dynamic, dynamic>>{
      _db.lists,
      _db.listMembers,
    }).asyncMap<List<LeadList>>((void _) => _listRows());
  }

  @override
  Stream<List<String>> watchAllTags() {
    return _changes(<ResultSetImplementation<dynamic, dynamic>>{
      _db.tags,
    }).asyncMap<List<String>>((void _) => _tagRows());
  }

  @override
  Future<int> savedCount() =>
      _guarded<int>(_count, RepositoryException.readMessage);

  @override
  Future<bool> existsBySignature(Lead lead) async {
    final String signature = LeadSearchText.signatureOf(lead);
    final QueryRow row = await _guarded<QueryRow>(
      () => _db
          .customSelect(
            'SELECT COUNT(*) AS c FROM leads WHERE signature = ?',
            variables: <Variable<Object>>[Variable<String>(signature)],
          )
          .getSingle(),
      RepositoryException.readMessage,
    );
    return row.read<int>('c') > 0;
  }

  // ---------------------------------------------------------------------------
  // Writes
  // ---------------------------------------------------------------------------

  /// Unconditional save. Internal to the data layer, the debug seeder and
  /// tests: screens go through `LeadSaveController`, which calls
  /// [saveIfBelowLimit] and so can never exceed the plan's cap.
  @override
  Future<Lead> saveLead(Lead lead) async {
    return _guarded<Lead>(() async {
      return _db.transaction<Lead>(() async {
        final Lead stored = _stored(lead);
        await _write(stored);
        return stored;
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<LeadSaveResult> saveIfBelowLimit(Lead lead, int? maxSaved) async {
    return _guarded<LeadSaveResult>(() async {
      // Drift serialises transactions on the one connection, so the count and
      // the insert are one step: a second save waiting behind this one sees the
      // new count and is refused instead of overfilling the store.
      return _db.transaction<LeadSaveResult>(() async {
        final Lead stored = _stored(lead);
        if (await _leadExists(lead.id)) {
          await _write(stored);
          return LeadSaveResult.alreadySaved;
        }
        if (maxSaved != null && await _count() >= maxSaved) {
          return LeadSaveResult.limitReached;
        }
        await _write(stored);
        return LeadSaveResult.saved;
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<List<Lead>> saveMany(Iterable<Lead> leads) async {
    return _guarded<List<Lead>>(() async {
      return _db.transaction<List<Lead>>(() => writeWithinTransaction(leads));
    }, RepositoryException.writeMessage);
  }

  /// Writes [leads] in the caller's transaction.
  ///
  /// For the debug seeder, which owns the transaction so the wipe and the refill
  /// are atomic. Screens never call it.
  Future<List<Lead>> writeWithinTransaction(Iterable<Lead> leads) async {
    final List<Lead> stored = <Lead>[];
    for (final Lead lead in leads) {
      final Lead copy = _stored(lead);
      await _write(copy);
      stored.add(copy);
    }
    return stored;
  }

  @override
  Future<Lead?> updateLead(String id, LeadUpdate update) async {
    return _guarded<Lead?>(() async {
      return _db.transaction<Lead?>(() async {
        final List<Lead> existing = await _loadLeads(<String>[id]);
        if (existing.isEmpty) {
          return null;
        }
        Lead next = existing.first.copyWith(
          status: update.status,
          tags: update.tags,
          note: update.note,
          reminderAt: update.reminderAt,
        );
        if (update.clearReminder) {
          next = next.withoutReminder();
        }
        await _write(next);
        return next;
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<void> deleteLeads(Iterable<String> ids) async {
    final List<String> unique = ids.toSet().toList();
    if (unique.isEmpty) {
      return;
    }
    await _guarded<void>(() async {
      await _db.transaction<void>(() async {
        await (_db.delete(
          _db.leads,
        )..where((Leads t) => t.id.isIn(unique))).go();
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<int> deleteAllSaved() async {
    return _guarded<int>(() async {
      return _db.transaction<int>(() async {
        final int count = await _count();
        await _db.delete(_db.leads).go();
        return count;
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<LeadList> createList(String name) async {
    return _guarded<LeadList>(() async {
      final String trimmed = name.trim();
      final String key = SavedQueryEngine.foldText(trimmed);
      final LeadList? existing = await _listByKey(key);
      if (existing != null) {
        return existing;
      }
      final String id =
          'list-${trimmed.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}';
      final ListRow row = ListRow(
        id: id,
        name: trimmed,
        nameKey: key,
        createdAt: _clock().millisecondsSinceEpoch,
      );
      await _db.transaction<void>(() async {
        await _db.into(_db.lists).insertOnConflictUpdate(row);
      });
      return LeadList(id: id, name: trimmed);
    }, RepositoryException.writeMessage);
  }

  @override
  Future<LeadList?> renameList(String id, String name) async {
    return _guarded<LeadList?>(() async {
      final String trimmed = name.trim();
      return _db.transaction<LeadList?>(() async {
        final ListRow? existing = await _listById(id);
        if (existing == null) {
          return null;
        }
        await (_db.update(
          _db.lists,
        )..where((Lists t) => t.id.equals(id))).write(
          ListsCompanion(
            name: Value<String>(trimmed),
            nameKey: Value<String>(SavedQueryEngine.foldText(trimmed)),
          ),
        );
        return LeadList(id: id, name: trimmed, count: await _listCount(id));
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<void> deleteList(String id) async {
    await _guarded<void>(() async {
      await _db.transaction<void>(() async {
        // Membership cascades; the leads themselves stay saved.
        await (_db.delete(_db.lists)..where((Lists t) => t.id.equals(id))).go();
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<BulkResult> addToList(Iterable<String> leadIds, String listId) async {
    return _guarded<BulkResult>(() async {
      return _db.transaction<BulkResult>(() async {
        if (await _listById(listId) == null) {
          return BulkResult(changed: 0, skipped: leadIds.toSet().length);
        }
        int changed = 0;
        int skipped = 0;
        for (final String id in leadIds.toSet()) {
          if (!await _leadExists(id)) {
            skipped++;
            continue;
          }
          final ListMemberRow row = ListMemberRow(listId: listId, leadId: id);
          final int before = await _listCount(listId);
          await _db
              .into(_db.listMembers)
              .insert(row, mode: InsertMode.insertOrIgnore);
          final int after = await _listCount(listId);
          if (after > before) {
            changed++;
          } else {
            skipped++;
          }
        }
        return BulkResult(changed: changed, skipped: skipped);
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<BulkResult> removeFromList(
    String listId,
    Iterable<String> leadIds,
  ) async {
    return _guarded<BulkResult>(() async {
      return _db.transaction<BulkResult>(() async {
        int changed = 0;
        int skipped = 0;
        for (final String id in leadIds.toSet()) {
          final int removed =
              await (_db.delete(_db.listMembers)..where(
                    (ListMembers t) =>
                        t.listId.equals(listId) & t.leadId.equals(id),
                  ))
                  .go();
          if (removed > 0) {
            changed++;
          } else {
            skipped++;
          }
        }
        return BulkResult(changed: changed, skipped: skipped);
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<BulkResult> addTags(
    Iterable<String> leadIds,
    Iterable<String> tags,
  ) async {
    return _guarded<BulkResult>(() async {
      final List<String> wanted = tags
          .map(CrmRules.normalizeTag)
          .where((String tag) => tag.isNotEmpty)
          .toList();
      return _db.transaction<BulkResult>(() async {
        int changed = 0;
        int skipped = 0;
        for (final String id in leadIds.toSet()) {
          final List<Lead> existing = await _loadLeads(<String>[id]);
          if (existing.isEmpty) {
            skipped++;
            continue;
          }
          final Lead lead = existing.first;
          if (lead.tags.length >= CrmRules.maxTags) {
            skipped++;
            continue;
          }
          final List<String> next = List<String>.of(lead.tags);
          bool touched = false;
          for (final String tag in wanted) {
            if (next.length >= CrmRules.maxTags) {
              break;
            }
            if (CrmRules.validateTag(tag, existing: next) != null) {
              continue;
            }
            next.add(tag);
            touched = true;
          }
          if (!touched) {
            skipped++;
            continue;
          }
          await _write(lead.copyWith(tags: next));
          changed++;
        }
        return BulkResult(changed: changed, skipped: skipped);
      });
    }, RepositoryException.writeMessage);
  }

  @override
  Future<BulkResult> removeTags(
    Iterable<String> leadIds,
    Iterable<String> tags,
  ) async {
    return _guarded<BulkResult>(() async {
      final Set<String> unwanted = tags
          .map((String tag) => CrmRules.normalizeTag(tag).toLowerCase())
          .toSet();
      return _db.transaction<BulkResult>(() async {
        int changed = 0;
        int skipped = 0;
        for (final String id in leadIds.toSet()) {
          final List<Lead> existing = await _loadLeads(<String>[id]);
          if (existing.isEmpty) {
            skipped++;
            continue;
          }
          final Lead lead = existing.first;
          final List<String> next = lead.tags
              .where((String tag) => !unwanted.contains(tag.toLowerCase()))
              .toList();
          if (next.length == lead.tags.length) {
            skipped++;
            continue;
          }
          await _write(lead.copyWith(tags: next));
          changed++;
        }
        return BulkResult(changed: changed, skipped: skipped);
      });
    }, RepositoryException.writeMessage);
  }

  // ---------------------------------------------------------------------------
  // SQL building
  // ---------------------------------------------------------------------------

  /// The filter clauses of [query]. The status filter is last, so a caller that
  /// omits it gets the facet base the engine counts statuses from.
  _SavedFilter _filter(
    SavedQuery query,
    DateTime now, {
    required bool includeStatus,
  }) {
    final _SavedFilter filter = _SavedFilter();
    final String? listId = query.listId;
    if (listId != null) {
      filter.clauses.add(
        'EXISTS (SELECT 1 FROM list_members m WHERE m.lead_id = leads.id '
        'AND m.list_id = ?)',
      );
      filter.variables.add(Variable<String>(listId));
    }

    final String text = SavedQueryEngine.foldText(query.searchText);
    if (text.isNotEmpty) {
      final String pattern = '%${_escapeLike(text)}%';
      final String digits = SavedQueryEngine.digitsOnly(text);
      if (digits.length >= 3) {
        filter.clauses.add(
          "(leads.search_text LIKE ? ESCAPE '\\' "
          "OR leads.search_digits LIKE ? ESCAPE '\\')",
        );
        filter.variables
          ..add(Variable<String>(pattern))
          ..add(Variable<String>('%${_escapeLike(digits)}%'));
      } else {
        filter.clauses.add("leads.search_text LIKE ? ESCAPE '\\'");
        filter.variables.add(Variable<String>(pattern));
      }
    }

    if (query.tags.isNotEmpty) {
      final List<String> keys = <String>[
        for (final String tag in query.tags) SavedQueryEngine.foldText(tag),
      ];
      final String placeholders = List<String>.filled(
        keys.length,
        '?',
      ).join(', ');
      filter.clauses.add(
        'EXISTS (SELECT 1 FROM tags g WHERE g.lead_id = leads.id '
        'AND g.tag_key IN ($placeholders))',
      );
      for (final String key in keys) {
        filter.variables.add(Variable<String>(key));
      }
    }

    switch (query.followUp) {
      case FollowUpFilter.any:
        break;
      case FollowUpFilter.hasFollowUp:
        filter.clauses.add('leads.reminder_at IS NOT NULL');
      case FollowUpFilter.overdue:
        filter.clauses.add('leads.reminder_at IS NOT NULL');
        filter.clauses.add('leads.reminder_at < ?');
        filter.variables.add(Variable<int>(now.millisecondsSinceEpoch));
    }

    if (includeStatus && query.status != null) {
      filter.clauses.add('leads.status = ?');
      filter.variables.add(Variable<int>(query.status!.index));
    }
    return filter;
  }

  /// Matches `SavedQueryEngine._sort`, including its name tie-break.
  String _orderBy(SavedSort sort) {
    switch (sort) {
      case SavedSort.recentlySaved:
        return 'leads.saved_at IS NULL, leads.saved_at DESC, '
            'leads.name_fold ASC, leads.id ASC';
      case SavedSort.nameAZ:
        return 'leads.name_fold ASC, leads.id ASC';
      case SavedSort.followUpSoonest:
        return 'leads.reminder_at IS NULL, leads.reminder_at ASC, '
            'leads.name_fold ASC, leads.id ASC';
      case SavedSort.status:
        return 'leads.status ASC, leads.saved_at IS NULL, '
            'leads.saved_at DESC, leads.name_fold ASC, leads.id ASC';
      case SavedSort.ratingHigh:
        return 'leads.rating IS NULL, leads.rating DESC, '
            'leads.name_fold ASC, leads.id ASC';
    }
  }

  /// Escapes the three characters SQLite's `LIKE` treats specially.
  static String _escapeLike(String value) => value
      .replaceAll('\\', '\\\\')
      .replaceAll('%', '\\%')
      .replaceAll('_', '\\_');

  // ---------------------------------------------------------------------------
  // Row access
  // ---------------------------------------------------------------------------

  Future<int> _count() async {
    final QueryRow row = await _db
        .customSelect('SELECT COUNT(*) AS c FROM leads')
        .getSingle();
    return row.read<int>('c');
  }

  Future<bool> _leadExists(String id) async {
    final QueryRow row = await _db
        .customSelect(
          'SELECT COUNT(*) AS c FROM leads WHERE id = ?',
          variables: <Variable<Object>>[Variable<String>(id)],
        )
        .getSingle();
    return row.read<int>('c') > 0;
  }

  Future<ListRow?> _listById(String id) async {
    final List<ListRow> rows = await (_db.select(
      _db.lists,
    )..where((Lists t) => t.id.equals(id))).get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<LeadList?> _listByKey(String key) async {
    final List<ListRow> rows = await (_db.select(
      _db.lists,
    )..where((Lists t) => t.nameKey.equals(key))).get();
    if (rows.isEmpty) {
      return null;
    }
    final ListRow row = rows.first;
    return LeadList(
      id: row.id,
      name: row.name,
      count: await _listCount(row.id),
    );
  }

  Future<int> _listCount(String id) async {
    final QueryRow row = await _db
        .customSelect(
          'SELECT COUNT(*) AS c FROM list_members WHERE list_id = ?',
          variables: <Variable<Object>>[Variable<String>(id)],
        )
        .getSingle();
    return row.read<int>('c');
  }

  Future<List<LeadList>> _listRows() async {
    final List<QueryRow> rows = await _db
        .customSelect(
          'SELECT l.id AS id, l.name AS name, COUNT(m.lead_id) AS c '
          'FROM lists l LEFT JOIN list_members m ON m.list_id = l.id '
          'GROUP BY l.id, l.name ORDER BY l.created_at ASC, l.id ASC',
        )
        .get();
    return <LeadList>[
      for (final QueryRow row in rows)
        LeadList(
          id: row.read<String>('id'),
          name: row.read<String>('name'),
          count: row.read<int>('c'),
        ),
    ];
  }

  /// Distinct tags, first spelling wins, sorted case-insensitively — the fake's
  /// order, so both implementations agree.
  Future<List<String>> _tagRows() async {
    final List<TagRow> rows = await _db.select(_db.tags).get();
    final Map<String, String> byLower = <String, String>{};
    for (final TagRow row in rows) {
      final String tag = row.tag.trim();
      if (tag.isNotEmpty) {
        byLower.putIfAbsent(tag.toLowerCase(), () => tag);
      }
    }
    final List<String> tags = byLower.values.toList()
      ..sort(
        (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
      );
    return List<String>.unmodifiable(tags);
  }

  /// Loads the leads for [ids] with their children, preserving [ids] order.
  Future<List<Lead>> _loadLeads(List<String> ids) async {
    if (ids.isEmpty) {
      return const <Lead>[];
    }
    final List<LeadRow> rows = await (_db.select(
      _db.leads,
    )..where((Leads t) => t.id.isIn(ids))).get();
    final List<ContactRow> contacts = await (_db.select(
      _db.contactPoints,
    )..where((ContactPoints t) => t.leadId.isIn(ids))).get();
    final List<TagRow> tags = await (_db.select(
      _db.tags,
    )..where((Tags t) => t.leadId.isIn(ids))).get();
    final List<ListMemberRow> members = await (_db.select(
      _db.listMembers,
    )..where((ListMembers t) => t.leadId.isIn(ids))).get();
    final List<LeadSourceRow> sources = await (_db.select(
      _db.leadSources,
    )..where((LeadSources t) => t.leadId.isIn(ids))).get();
    final List<SocialLinkRow> links = await (_db.select(
      _db.socialLinks,
    )..where((SocialLinks t) => t.leadId.isIn(ids))).get();

    final Map<String, List<ContactRow>> contactsByLead =
        <String, List<ContactRow>>{};
    for (final ContactRow row in contacts) {
      (contactsByLead[row.leadId] ??= <ContactRow>[]).add(row);
    }
    final Map<String, List<TagRow>> tagsByLead = <String, List<TagRow>>{};
    for (final TagRow row in tags) {
      (tagsByLead[row.leadId] ??= <TagRow>[]).add(row);
    }
    final Map<String, List<ListMemberRow>> membersByLead =
        <String, List<ListMemberRow>>{};
    for (final ListMemberRow row in members) {
      (membersByLead[row.leadId] ??= <ListMemberRow>[]).add(row);
    }
    final Map<String, List<LeadSourceRow>> sourcesByLead =
        <String, List<LeadSourceRow>>{};
    for (final LeadSourceRow row in sources) {
      (sourcesByLead[row.leadId] ??= <LeadSourceRow>[]).add(row);
    }
    final Map<String, List<SocialLinkRow>> linksByLead =
        <String, List<SocialLinkRow>>{};
    for (final SocialLinkRow row in links) {
      (linksByLead[row.leadId] ??= <SocialLinkRow>[]).add(row);
    }

    final Map<String, LeadRow> byId = <String, LeadRow>{
      for (final LeadRow row in rows) row.id: row,
    };

    final List<Lead> result = <Lead>[];
    for (final String id in ids) {
      final LeadRow? row = byId[id];
      if (row == null) {
        continue;
      }
      final List<ContactRow> leadContacts =
          contactsByLead[id] ?? const <ContactRow>[];
      final List<ContactRow> sortedContacts = List<ContactRow>.of(
        leadContacts,
      )..sort((ContactRow a, ContactRow b) => a.position.compareTo(b.position));
      final List<TagRow> leadTags = tagsByLead[id] ?? const <TagRow>[];
      final List<TagRow> sortedTags = List<TagRow>.of(leadTags)
        ..sort((TagRow a, TagRow b) => a.position.compareTo(b.position));
      final List<String> listIds = <String>[
        for (final ListMemberRow member
            in membersByLead[id] ?? const <ListMemberRow>[])
          member.listId,
      ]..sort();
      result.add(
        LeadMapper.toLead(
          row: row,
          contacts: sortedContacts,
          sources: sourcesByLead[id] ?? const <LeadSourceRow>[],
          socialLinks: linksByLead[id] ?? const <SocialLinkRow>[],
          tags: sortedTags,
          listIds: listIds,
        ),
      );
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // Writes — one function keeps the derived columns in sync
  // ---------------------------------------------------------------------------

  /// The copy that is stored: saved, and dated on the first save.
  Lead _stored(Lead lead) =>
      lead.copyWith(isSaved: true, savedAt: lead.savedAt ?? _clock());

  /// Writes [lead] and replaces all of its child rows in one place, so
  /// `search_text`, `search_digits`, `name_fold` and `signature` are rebuilt by
  /// `LeadMapper` on every path.
  Future<void> _write(Lead lead) async {
    await _db
        .into(_db.leads)
        .insertOnConflictUpdate(
          LeadMapper.toCompanion(lead, savedAt: lead.savedAt),
        );

    await (_db.delete(
      _db.contactPoints,
    )..where((ContactPoints t) => t.leadId.equals(lead.id))).go();
    await (_db.delete(
      _db.tags,
    )..where((Tags t) => t.leadId.equals(lead.id))).go();
    await (_db.delete(
      _db.leadSources,
    )..where((LeadSources t) => t.leadId.equals(lead.id))).go();
    await (_db.delete(
      _db.socialLinks,
    )..where((SocialLinks t) => t.leadId.equals(lead.id))).go();
    await (_db.delete(
      _db.listMembers,
    )..where((ListMembers t) => t.leadId.equals(lead.id))).go();

    final List<ContactPointsCompanion> contacts = LeadMapper.contactCompanions(
      lead,
    );
    if (contacts.isNotEmpty) {
      await _db.batch((Batch batch) {
        batch.insertAll(_db.contactPoints, contacts);
      });
    }
    final List<TagsCompanion> tags = LeadMapper.tagCompanions(lead);
    if (tags.isNotEmpty) {
      await _db.batch((Batch batch) {
        batch.insertAll(_db.tags, tags);
      });
    }
    final List<LeadSourcesCompanion> sources = LeadMapper.sourceCompanions(
      lead,
    );
    if (sources.isNotEmpty) {
      await _db.batch((Batch batch) {
        batch.insertAll(_db.leadSources, sources);
      });
    }
    final List<SocialLinksCompanion> links = LeadMapper.socialCompanions(lead);
    if (links.isNotEmpty) {
      await _db.batch((Batch batch) {
        batch.insertAll(_db.socialLinks, links);
      });
    }

    // Membership only for lists that exist: a stray id must not break a save.
    final List<String> wanted = lead.listIds.toSet().toList();
    if (wanted.isNotEmpty) {
      final List<ListRow> lists = await (_db.select(
        _db.lists,
      )..where((Lists t) => t.id.isIn(wanted))).get();
      if (lists.isNotEmpty) {
        await _db.batch((Batch batch) {
          batch.insertAll(_db.listMembers, <ListMembersCompanion>[
            for (final ListRow list in lists)
              ListMembersCompanion.insert(listId: list.id, leadId: lead.id),
          ]);
        });
      }
    }
  }

  // ---------------------------------------------------------------------------

  /// Re-runs whenever one of [tables] changes.
  Stream<void> _changes(Set<ResultSetImplementation<dynamic, dynamic>> tables) {
    return _db
        .customSelect('SELECT 1 AS one', readsFrom: tables)
        .watch()
        .map<void>((List<QueryRow> _) {});
  }

  /// Runs [action] and turns any storage error into a [RepositoryException]
  /// with the user-safe [message].
  Future<T> _guarded<T>(Future<T> Function() action, String message) async {
    try {
      return await action();
    } on RepositoryException {
      rethrow;
    } catch (error) {
      throw RepositoryException(message, cause: error);
    }
  }
}

/// A `WHERE` body under construction: clauses joined with `AND`, and the bound
/// values in the same order as their `?`.
class _SavedFilter {
  final List<String> clauses = <String>[];
  final List<Variable<Object>> variables = <Variable<Object>>[];

  String get sql => clauses.isEmpty ? '1 = 1' : clauses.join(' AND ');
}
