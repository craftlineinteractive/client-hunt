import 'package:flutter/foundation.dart';

import '../models/models.dart';
import '../saved/saved_query.dart';

/// What a bulk write actually changed, and how many items it left alone.
///
/// Bulk actions report numbers instead of a bare success: "Added 12 leads to
/// Hot leads. 2 skipped." [changed] counts the leads that were modified,
/// [skipped] the ones that were already in that state (already in the list,
/// already had every requested tag, or already at `CrmRules.maxTags`).
@immutable
class BulkResult {
  const BulkResult({required this.changed, required this.skipped});

  /// A write that changed and skipped nothing.
  const BulkResult.empty() : changed = 0, skipped = 0;

  /// Leads or tags that were written.
  final int changed;

  /// Leads that were left unchanged.
  final int skipped;

  /// How many leads the action touched.
  int get total => changed + skipped;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BulkResult &&
          other.changed == changed &&
          other.skipped == skipped;

  @override
  int get hashCode => Object.hash(changed, skipped);

  @override
  String toString() => 'BulkResult(changed: $changed, skipped: $skipped)';
}

/// What [LeadRepository.saveIfBelowLimit] did.
///
/// [alreadySaved] means the lead was already in the store, so the check did not
/// consume a slot (the row is updated with the caller's copy).
/// [limitReached] means the store was full and **nothing was written**.
enum LeadSaveResult {
  /// A new lead was stored.
  saved,

  /// The lead was already saved; its row was updated.
  alreadySaved,

  /// The cap was reached; the store is unchanged.
  limitReached,
}

/// A partial CRM update.
///
/// Sent to [LeadRepository.updateLead]; every field is optional so the UI can
/// change one thing at a time. [clearReminder] exists because `reminderAt: null`
/// cannot distinguish "leave it" from "remove it" — the same trap the `Lead`
/// model documents.
@immutable
class LeadUpdate {
  const LeadUpdate({
    this.status,
    this.tags,
    this.note,
    this.reminderAt,
    this.clearReminder = false,
  }) : assert(
         !(clearReminder && reminderAt != null),
         'Set a reminder or clear it, not both',
       );

  /// New CRM stage.
  final LeadStatus? status;

  /// Replacement tag list.
  final List<String>? tags;

  /// Replacement note.
  final String? note;

  /// New follow-up reminder.
  final DateTime? reminderAt;

  /// Remove the existing reminder.
  final bool clearReminder;

  /// True when the update changes nothing.
  bool get isEmpty =>
      status == null &&
      tags == null &&
      note == null &&
      reminderAt == null &&
      !clearReminder;
}

/// Saved leads and user lists — the on-device CRM.
///
/// Implemented by `FakeLeadRepository` in development and by the SQLite-backed
/// repository in prompt C. Reads are streams so the Saved screen, the Saved
/// count on Home and the quota checks all update from one write.
abstract interface class LeadRepository {
  /// One consistent read of the saved store for [query].
  ///
  /// The snapshot carries the visible leads **and** every count the Saved screen
  /// shows (total, per list, per status), so the list, the chips and the
  /// segments can never disagree. Implementations must match
  /// `SavedQueryEngine.apply` exactly; that engine is the specification.
  Stream<SavedSnapshot> watchSaved(SavedQuery query);

  /// One lead by id, saved or not (search results are not in this store). Null
  /// when the id is unknown.
  Future<Lead?> getLead(String id);

  /// Saves a lead **only if** the store has room for it.
  ///
  /// The count check and the write are one atomic operation, so two saves
  /// started at the same moment at 49 of 50 can never both succeed: exactly one
  /// gets [LeadSaveResult.saved] and the other [LeadSaveResult.limitReached].
  /// A lead that is already saved is updated and counted as
  /// [LeadSaveResult.alreadySaved], so re-saving never consumes a slot.
  ///
  /// [maxSaved] is the plan's cap; null means unlimited.
  Future<LeadSaveResult> saveIfBelowLimit(Lead lead, int? maxSaved);

  /// Saves (or re-saves) a lead and returns the stored copy with `isSaved` and
  /// `savedAt` set.
  ///
  /// Unconditional. For the data layer, the debug seeder and tests only:
  /// screens go through `LeadSaveController`, which uses [saveIfBelowLimit] so
  /// the plan's cap cannot be exceeded.
  Future<Lead> saveLead(Lead lead);

  /// Saves several leads, preserving order.
  Future<List<Lead>> saveMany(Iterable<Lead> leads);

  /// Applies a partial CRM update. Returns the updated lead, or null when the id
  /// is not saved.
  Future<Lead?> updateLead(String id, LeadUpdate update);

  /// Removes leads by id; unknown ids are ignored.
  Future<void> deleteLeads(Iterable<String> ids);

  /// Removes every saved lead — notes, tags and follow-ups included — and
  /// returns how many were deleted.
  ///
  /// Lists are kept; their membership empties, so each list remains with a zero
  /// count. Search history is a different store and is untouched.
  Future<int> deleteAllSaved();

  /// The user's lists with their live counts.
  Stream<List<LeadList>> watchLists();

  /// Creates a list; an existing name returns the existing list.
  Future<LeadList> createList(String name);

  /// Renames a list, keeping its id, leads and count. Returns null when the id
  /// is unknown.
  Future<LeadList?> renameList(String id, String name);

  /// Deletes a list. The leads stay saved; only their membership goes.
  Future<void> deleteList(String id);

  /// Adds leads to a list; leads already in it are counted as skipped.
  Future<BulkResult> addToList(Iterable<String> leadIds, String listId);

  /// Removes leads from a list, leaving them saved. Leads not in the list are
  /// counted as skipped.
  Future<BulkResult> removeFromList(String listId, Iterable<String> leadIds);

  /// Adds [tags] to every one of [leadIds].
  ///
  /// Follows `CrmRules`: a tag that is already on a lead, or that would take it
  /// past `CrmRules.maxTags` (10), is not written. A lead at the cap is
  /// skipped entirely and counted in [BulkResult.skipped].
  Future<BulkResult> addTags(Iterable<String> leadIds, Iterable<String> tags);

  /// Removes [tags] from every one of [leadIds]; leads without them are
  /// skipped.
  Future<BulkResult> removeTags(
    Iterable<String> leadIds,
    Iterable<String> tags,
  );

  /// Every distinct tag across the saved leads, sorted case-insensitively.
  ///
  /// Used by Lead Detail's "Add tag" sheet as suggestions. A stream, so a tag
  /// added on another lead is suggested next time without a reload.
  Stream<List<String>> watchAllTags();

  /// Number of saved leads.
  Future<int> savedCount();

  /// True when an equivalent lead is already saved (name + best phone/domain
  /// fingerprint). Used to implement `skipSaved`.
  Future<bool> existsBySignature(Lead lead);
}
