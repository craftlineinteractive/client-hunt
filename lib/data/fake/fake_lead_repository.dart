import 'dart:async';

import '../../domain/export/lead_signature.dart';
import '../../domain/leads/crm_rules.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/lead_repository.dart';
import '../../domain/saved/saved.dart';
import 'dummy_data.dart';

/// In-memory [LeadRepository] seeded with the 128 saved demo leads.
///
/// Everything works: saving, bulk save, partial CRM updates, deletion, list
/// create/rename/delete, membership and bulk tags. Reads go through
/// `SavedQueryEngine`, so filtering, text matching, facet counts and sorting are
/// the same rules prompt C's database must mirror. Screens therefore behave like
/// they will on SQLite — the only difference is that this store forgets
/// everything on restart.
///
/// Mutations take [latency] (150 ms by default) so optimistic UI is exercised;
/// watches emit immediately and again after every write.
class FakeLeadRepository implements LeadRepository {
  FakeLeadRepository({
    DummyDataSet? data,
    this.latency = const Duration(milliseconds: 150),
    DateTime Function()? clock,
  }) : _data = data ?? DummyData.build(),
       _clock = clock ?? DateTime.now {
    for (final Lead lead in _data.savedLeads) {
      _saved[lead.id] = lead;
      _known[lead.id] = lead;
    }
    for (final Lead lead in _data.dentistResults) {
      _known.putIfAbsent(lead.id, () => lead);
    }
    // The Lead Detail samples are reachable by id, saved or not: their card is
    // what the debug shortcuts open.
    for (final Lead lead in _data.sampleLeads) {
      _known.putIfAbsent(lead.id, () => lead);
    }
    for (final LeadList list in _data.lists) {
      _lists[list.id] = list;
    }
  }

  final DummyDataSet _data;

  /// Simulated write latency.
  final Duration latency;

  final DateTime Function() _clock;

  /// Saved leads, in insertion order.
  final Map<String, Lead> _saved = <String, Lead>{};

  /// Every lead the fake can resolve by id: saved first, then search results.
  final Map<String, Lead> _known = <String, Lead>{};

  final Map<String, LeadList> _lists = <String, LeadList>{};

  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<SavedSnapshot> watchSaved(SavedQuery query) async* {
    yield _snapshot(query);
    await for (final Object? _ in _changes.stream) {
      yield _snapshot(query);
    }
  }

  SavedSnapshot _snapshot(SavedQuery query) =>
      SavedQueryEngine.apply(_saved.values, _lists.values, query, _clock());

  /// Replaces the saved store and lists with a debug scenario.
  ///
  /// Dev-only: the design gallery uses it to reach every Free/Pro limit state
  /// without restarting the app. Unsaved search results stay resolvable by id.
  void replaceSaved({
    required Iterable<Lead> leads,
    required Iterable<LeadList> lists,
  }) {
    _saved
      ..clear()
      ..addEntries(
        leads.map((Lead lead) => MapEntry<String, Lead>(lead.id, lead)),
      );
    _known
      ..clear()
      ..addEntries(_saved.entries);
    for (final Lead lead in _data.dentistResults) {
      _known.putIfAbsent(lead.id, () => lead);
    }
    for (final Lead lead in _data.sampleLeads) {
      _known.putIfAbsent(lead.id, () => lead);
    }
    _lists
      ..clear()
      ..addEntries(
        lists.map((LeadList list) => MapEntry<String, LeadList>(list.id, list)),
      );
    _recountLists();
    _notify();
  }

  @override
  Future<Lead?> getLead(String id) async {
    await _pause();
    return _saved[id] ?? _known[id];
  }

  @override
  Future<Lead> saveLead(Lead lead) async {
    await _pause();
    final Lead stored = _store(lead);
    return stored;
  }

  @override
  Future<LeadSaveResult> saveIfBelowLimit(Lead lead, int? maxSaved) async {
    await _pause();
    if (_saved.containsKey(lead.id)) {
      _store(lead);
      return LeadSaveResult.alreadySaved;
    }
    if (maxSaved != null && _saved.length >= maxSaved) {
      return LeadSaveResult.limitReached;
    }
    _store(lead);
    return LeadSaveResult.saved;
  }

  @override
  Future<List<Lead>> saveMany(Iterable<Lead> leads) async {
    await _pause();
    return <Lead>[for (final Lead lead in leads) _store(lead)];
  }

  @override
  Future<Lead?> updateLead(String id, LeadUpdate update) async {
    await _pause();
    final Lead? current = _saved[id];
    if (current == null) {
      return null;
    }
    Lead next = current.copyWith(
      status: update.status,
      tags: update.tags,
      note: update.note,
      reminderAt: update.reminderAt,
    );
    if (update.clearReminder) {
      next = next.withoutReminder();
    }
    _saved[id] = next;
    _known[id] = next;
    _notify();
    return next;
  }

  @override
  Future<void> deleteLeads(Iterable<String> ids) async {
    await _pause();
    for (final String id in ids.toSet()) {
      _saved.remove(id);
      _known.remove(id);
    }
    _recountLists();
    _notify();
  }

  @override
  Future<int> deleteAllSaved() async {
    await _pause();
    final int removed = _saved.length;
    _saved.clear();
    // Lists stay; only their membership goes.
    for (final String id in _lists.keys.toList()) {
      _lists[id] = _lists[id]!.copyWith(count: 0);
    }
    _notify();
    return removed;
  }

  @override
  Stream<List<LeadList>> watchLists() async* {
    yield _listSnapshot();
    await for (final Object? _ in _changes.stream) {
      yield _listSnapshot();
    }
  }

  @override
  Future<LeadList> createList(String name) async {
    await _pause();
    final String trimmed = name.trim();
    for (final LeadList existing in _lists.values) {
      if (existing.name.toLowerCase() == trimmed.toLowerCase()) {
        return existing;
      }
    }
    final String id =
        'list-${trimmed.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '-')}';
    final LeadList list = LeadList(id: id, name: trimmed);
    _lists[id] = list;
    _notify();
    return list;
  }

  @override
  Future<LeadList?> renameList(String id, String name) async {
    await _pause();
    final LeadList? list = _lists[id];
    if (list == null) {
      return null;
    }
    final LeadList renamed = list.copyWith(name: name.trim());
    _lists[id] = renamed;
    _notify();
    return renamed;
  }

  @override
  Future<void> deleteList(String id) async {
    await _pause();
    if (_lists.remove(id) == null) {
      return;
    }
    for (final String leadId in _saved.keys.toList()) {
      final Lead lead = _saved[leadId]!;
      if (!lead.listIds.contains(id)) {
        continue;
      }
      final Lead updated = lead.copyWith(
        listIds: lead.listIds.where((String other) => other != id).toList(),
      );
      _saved[leadId] = updated;
      _known[leadId] = updated;
    }
    _recountLists();
    _notify();
  }

  @override
  Future<BulkResult> addToList(Iterable<String> leadIds, String listId) async {
    await _pause();
    if (!_lists.containsKey(listId)) {
      return BulkResult(changed: 0, skipped: leadIds.toSet().length);
    }
    int changed = 0;
    int skipped = 0;
    for (final String id in leadIds.toSet()) {
      final Lead? lead = _saved[id];
      if (lead == null || lead.listIds.contains(listId)) {
        skipped++;
        continue;
      }
      final Lead updated = lead.copyWith(
        listIds: <String>[...lead.listIds, listId],
      );
      _saved[id] = updated;
      _known[id] = updated;
      changed++;
    }
    _recountLists();
    _notify();
    return BulkResult(changed: changed, skipped: skipped);
  }

  @override
  Future<BulkResult> removeFromList(
    String listId,
    Iterable<String> leadIds,
  ) async {
    await _pause();
    int changed = 0;
    int skipped = 0;
    for (final String id in leadIds.toSet()) {
      final Lead? lead = _saved[id];
      if (lead == null || !lead.listIds.contains(listId)) {
        skipped++;
        continue;
      }
      final Lead updated = lead.copyWith(
        listIds: lead.listIds.where((String other) => other != listId).toList(),
      );
      _saved[id] = updated;
      _known[id] = updated;
      changed++;
    }
    _recountLists();
    _notify();
    return BulkResult(changed: changed, skipped: skipped);
  }

  @override
  Future<BulkResult> addTags(
    Iterable<String> leadIds,
    Iterable<String> tags,
  ) async {
    await _pause();
    final List<String> wanted = tags
        .map(CrmRules.normalizeTag)
        .where((String tag) => tag.isNotEmpty)
        .toList();
    int changed = 0;
    int skipped = 0;
    for (final String id in leadIds.toSet()) {
      final Lead? lead = _saved[id];
      if (lead == null || lead.tags.length >= CrmRules.maxTags) {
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
      final Lead updated = lead.copyWith(tags: next);
      _saved[id] = updated;
      _known[id] = updated;
      changed++;
    }
    _notify();
    return BulkResult(changed: changed, skipped: skipped);
  }

  @override
  Future<BulkResult> removeTags(
    Iterable<String> leadIds,
    Iterable<String> tags,
  ) async {
    await _pause();
    final Set<String> unwanted = tags
        .map((String tag) => CrmRules.normalizeTag(tag).toLowerCase())
        .toSet();
    int changed = 0;
    int skipped = 0;
    for (final String id in leadIds.toSet()) {
      final Lead? lead = _saved[id];
      if (lead == null) {
        skipped++;
        continue;
      }
      final List<String> next = lead.tags
          .where((String tag) => !unwanted.contains(tag.toLowerCase()))
          .toList();
      if (next.length == lead.tags.length) {
        skipped++;
        continue;
      }
      final Lead updated = lead.copyWith(tags: next);
      _saved[id] = updated;
      _known[id] = updated;
      changed++;
    }
    _notify();
    return BulkResult(changed: changed, skipped: skipped);
  }

  @override
  Stream<List<String>> watchAllTags() async* {
    yield _tagSnapshot();
    await for (final Object? _ in _changes.stream) {
      yield _tagSnapshot();
    }
  }

  @override
  Future<int> savedCount() async => _saved.length;

  @override
  Future<bool> existsBySignature(Lead lead) async {
    final String signature = LeadSignature.of(lead);
    return _saved.values.any(
      (Lead saved) => LeadSignature.of(saved) == signature,
    );
  }

  /// Releases the change stream. The app never needs this; tests do.
  Future<void> dispose() => _changes.close();

  // ---------------------------------------------------------------------------

  Lead _store(Lead lead) {
    final Lead stored = lead.copyWith(
      isSaved: true,
      savedAt: lead.savedAt ?? _clock(),
    );
    _saved[stored.id] = stored;
    _known[stored.id] = stored;
    _recountLists();
    _notify();
    return stored;
  }

  /// Distinct tags, case-insensitively de-duplicated and sorted.
  List<String> _tagSnapshot() {
    final Map<String, String> byLower = <String, String>{};
    for (final Lead lead in _saved.values) {
      for (final String tag in lead.tags) {
        final String trimmed = tag.trim();
        if (trimmed.isNotEmpty) {
          byLower.putIfAbsent(trimmed.toLowerCase(), () => trimmed);
        }
      }
    }
    final List<String> tags = byLower.values.toList()
      ..sort(
        (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
      );
    return List<String>.unmodifiable(tags);
  }

  List<LeadList> _listSnapshot() {
    return List<LeadList>.unmodifiable(<LeadList>[
      for (final LeadList list in _lists.values) list,
    ]);
  }

  void _recountLists() {
    for (final String id in _lists.keys.toList()) {
      final LeadList list = _lists[id]!;
      final int count = _saved.values
          .where((Lead lead) => lead.listIds.contains(id))
          .length;
      if (count != list.count) {
        _lists[id] = list.copyWith(count: count);
      }
    }
  }

  Future<void> _pause() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
  }

  void _notify() {
    if (!_changes.isClosed) {
      _changes.add(null);
    }
  }
}
