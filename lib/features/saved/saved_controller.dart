import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/app_strings.dart';
import '../../domain/ads/ad_policy.dart';
import '../../domain/entitlements/feature_gate.dart';
import '../../domain/leads/crm_rules.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../../domain/results/contact_rules.dart';
import '../../domain/saved/saved.dart';
import 'saved_density_controller.dart';
import 'saved_state.dart';

/// One-shot work the Saved screen must do but the controller must not.
///
/// The controller never builds a dialog, snackbar or route: it emits an event and
/// the page performs it. That keeps the limit rules, selection pruning and bulk
/// accounting testable without a widget tree.
sealed class SavedUiEvent {
  const SavedUiEvent();
}

/// Show a snackbar with [text].
final class SavedMessage extends SavedUiEvent {
  const SavedMessage(this.text);

  final String text;
}

/// Open the paywall with [reason].
final class SavedOpenPro extends SavedUiEvent {
  const SavedOpenPro(this.reason);

  final LockReason reason;
}

/// Ask before deleting the [count] selected leads.
final class SavedConfirmDeleteLeads extends SavedUiEvent {
  const SavedConfirmDeleteLeads(this.count);

  final int count;
}

/// Ask before deleting list [listId].
final class SavedConfirmDeleteList extends SavedUiEvent {
  const SavedConfirmDeleteList(this.listId);

  final String listId;
}

/// Offer "Mark as contacted?" after a contact action on a New lead.
final class SavedMarkContactedOffer extends SavedUiEvent {
  const SavedMarkContactedOffer(this.leadId);

  final String leadId;
}

/// Hand [args] to the Export screen.
final class SavedOpenExport extends SavedUiEvent {
  const SavedOpenExport(this.args);

  final ExportArgs args;
}

/// Drives the Saved tab.
///
/// **One subscription, one snapshot.** Every read goes through
/// `LeadRepository.watchSaved(query)`; changing a filter swaps the subscription
/// and every count on screen comes from the new snapshot. There is no second
/// count source, so the header pill, the list chips and the status segments can
/// never disagree with the cards.
///
/// **Ads never interrupt.** No `AdTrigger` is ever requested from this screen;
/// bulk actions, list creation and lead deletion only call
/// `AdPolicy.recordUserAction()`.
class SavedController extends Notifier<SavedState> {
  final StreamController<SavedUiEvent> _events =
      StreamController<SavedUiEvent>.broadcast();

  StreamSubscription<SavedSnapshot>? _savedSubscription;
  StreamSubscription<List<LeadList>>? _listsSubscription;
  StreamSubscription<List<String>>? _tagsSubscription;
  Timer? _debounce;

  late LeadRepository _repository;
  late FeatureGate _gate;
  late AdPolicy _adPolicy;
  late ContactLauncher _launcher;

  bool _disposed = false;

  /// Set when the query changes so the next snapshot prunes the selection; a
  /// sort or density change never sets it.
  bool _prunePending = false;

  /// One-shot events; the page subscribes in `initState`.
  Stream<SavedUiEvent> get events => _events.stream;

  @override
  SavedState build() {
    _repository = ref.read(leadRepositoryProvider);
    _gate = ref.read(featureGateProvider);
    _adPolicy = ref.read(adPolicyProvider);
    _launcher = ref.read(contactLauncherProvider);
    ref.onDispose(_onDispose);

    ref.listen<FeatureGate>(featureGateProvider, (
      FeatureGate? _,
      FeatureGate next,
    ) {
      _gate = next;
      if (_disposed) {
        return;
      }
      _set(
        state.copyWith(
          limitState: next.savedLimitState(state.snapshot.totalSaved),
        ),
      );
    });

    _subscribeSaved(const SavedQuery());
    _listsSubscription = _repository.watchLists().listen((
      List<LeadList> lists,
    ) {
      if (_disposed) {
        return;
      }
      _set(state.copyWith(lists: lists));
      // A deleted list falls back to All instead of showing an empty screen.
      if (state.query.listId != null &&
          !lists.any((LeadList list) => list.id == state.query.listId)) {
        _setQuery(state.query.copyWith(clearList: true));
      }
    }, onError: (Object error) => debugPrint('[saved] lists failed: $error'));
    _tagsSubscription = _repository.watchAllTags().listen((List<String> tags) {
      if (_disposed) {
        return;
      }
      _set(state.copyWith(allTags: tags));
    }, onError: (Object error) => debugPrint('[saved] tags failed: $error'));

    return SavedState(
      limitState: _gate.savedLimitState(0),
      // Read once: a density change is applied by [setDensity] to the live state,
      // so watching it here would reset the whole screen on every toggle.
      density: ref.read(savedDensityProvider),
    );
  }

  // ---------------------------------------------------------------------------
  // Query
  // ---------------------------------------------------------------------------

  /// Selects a list; a null [listId] is "All".
  void setList(String? listId) {
    _setQuery(
      listId == null
          ? state.query.copyWith(clearList: true)
          : state.query.copyWith(listId: listId),
    );
  }

  /// Selects a status; null is "All".
  void setStatus(LeadStatus? status) {
    _setQuery(
      status == null
          ? state.query.copyWith(clearStatus: true)
          : state.query.copyWith(status: status),
    );
  }

  /// Updates the search text, debounced by 250 ms.
  ///
  /// The selection is pruned immediately for the *new* query, so a lead hidden by
  /// the text can never stay selected.
  void setText(String text) {
    _setQuery(state.query.copyWith(text: text), debounce: true);
  }

  void setSort(SavedSort sort) {
    // Sorting changes order only: the visible set, and therefore the selection,
    // stays exactly as it was.
    _setQuery(state.query.copyWith(sort: sort), prune: false);
  }

  /// Replaces the tag filter; any of the tags matches.
  void setTags(Set<String> tags) {
    _setQuery(
      tags.isEmpty
          ? state.query.copyWith(clearTags: true)
          : state.query.copyWith(tags: tags),
    );
  }

  void setFollowUp(FollowUpFilter followUp) {
    _setQuery(state.query.copyWith(followUp: followUp));
  }

  /// Clears status, text, tags and follow-up, keeping the selected list.
  void clearFilters() {
    _setQuery(
      state.query.copyWith(
        clearStatus: true,
        text: '',
        clearTags: true,
        followUp: FollowUpFilter.any,
      ),
    );
  }

  void setSearchMode(bool isOn) {
    if (isOn) {
      _set(state.copyWith(isSearchMode: true));
      return;
    }
    // Closing the field clears the text so the list goes back to the list view.
    _setQuery(state.query.copyWith(text: ''), immediate: !isOn);
    _set(state.copyWith(isSearchMode: false));
  }

  /// Applies the density and remembers it for the next launch.
  void setDensity(SavedDensity density) {
    ref.read(savedDensityProvider.notifier).set(density);
    _set(state.copyWith(density: density));
  }

  // ---------------------------------------------------------------------------
  // Selection
  // ---------------------------------------------------------------------------

  void toggleSelect(String leadId) {
    final Set<String> next = Set<String>.of(state.selectedIds);
    if (!next.remove(leadId)) {
      next.add(leadId);
    }
    _set(state.copyWith(selectedIds: next));
  }

  /// Selects every visible lead (never the hidden ones).
  void selectAllVisible() {
    _set(
      state.copyWith(
        selectedIds: <String>{for (final Lead lead in state.leads) lead.id},
      ),
    );
  }

  void clearSelection() {
    if (state.selectedIds.isEmpty) {
      return;
    }
    _set(state.copyWith(clearSelection: true));
  }

  /// True when every visible lead is selected (used by the Select all checkbox).
  bool get isAllVisibleSelected =>
      state.leads.isNotEmpty &&
      state.leads.every((Lead lead) => state.selectedIds.contains(lead.id));

  // ---------------------------------------------------------------------------
  // Lists
  // ---------------------------------------------------------------------------

  /// Creates [name] and selects it. Returns false when the name is invalid or the
  /// plan has no list slot left (the paywall event is emitted instead).
  Future<bool> createList(String name) async {
    final ListNameError? error = ListRules.validate(
      name,
      existing: state.lists.map((LeadList list) => list.name),
    );
    if (error != null) {
      _emit(SavedMessage(_listErrorText(error)));
      return false;
    }
    if (!_gate.canCreateList(state.lists.length)) {
      _emit(const SavedOpenPro(LockReason.listLimitReached));
      return false;
    }
    try {
      final LeadList list = await _repository.createList(
        ListRules.normalize(name),
      );
      _adPolicy.recordUserAction();
      _setQuery(state.query.copyWith(listId: list.id));
      _emit(SavedMessage(SavedStrings.listCreated(list.name)));
      return true;
    } catch (error) {
      debugPrint('[saved] createList failed: $error');
      _emit(const SavedMessage(SavedStrings.bulkFailed));
      return false;
    }
  }

  /// Renames list [id]. Returns false for an invalid or duplicate name.
  Future<bool> renameList(String id, String name) async {
    final ListNameError? error = ListRules.validate(
      name,
      existing: state.lists
          .where((LeadList list) => list.id != id)
          .map((LeadList list) => list.name),
    );
    if (error != null) {
      _emit(SavedMessage(_listErrorText(error)));
      return false;
    }
    try {
      final LeadList? renamed = await _repository.renameList(
        id,
        ListRules.normalize(name),
      );
      if (renamed == null) {
        return false;
      }
      _adPolicy.recordUserAction();
      _emit(SavedMessage(SavedStrings.listRenamed(renamed.name)));
      return true;
    } catch (error) {
      debugPrint('[saved] renameList failed: $error');
      _emit(const SavedMessage(SavedStrings.bulkFailed));
      return false;
    }
  }

  /// Asks the page to confirm deleting list [id] (deleting a list keeps leads).
  void requestDeleteList(String id) {
    _emit(SavedConfirmDeleteList(id));
  }

  /// Deletes list [id] for real, after the confirmation. Leads stay saved.
  Future<void> confirmDeleteList(String id) async {
    final SavedSnapshot previous = state.snapshot;
    final List<LeadList> previousLists = state.lists;
    final String? selected = state.query.listId;
    _set(
      state.copyWith(
        lists: previousLists.where((LeadList list) => list.id != id).toList(),
        snapshot: _leadsOnly(
          previous,
          previous.leads
              .map(
                (Lead lead) => lead.listIds.contains(id)
                    ? lead.copyWith(
                        listIds: lead.listIds
                            .where((String other) => other != id)
                            .toList(),
                      )
                    : lead,
              )
              .toList(),
        ),
      ),
    );
    if (selected == id) {
      _setQuery(state.query.copyWith(clearList: true));
    }
    try {
      await _repository.deleteList(id);
      _adPolicy.recordUserAction();
      _emit(const SavedMessage(SavedStrings.listDeletedToast));
    } catch (error) {
      debugPrint('[saved] deleteList failed: $error');
      if (_disposed) {
        return;
      }
      _set(state.copyWith(snapshot: previous, lists: previousLists));
      _emit(const SavedMessage(SavedStrings.bulkFailed));
    }
  }

  /// Adds the selection to list [listId], with a count message.
  Future<void> addSelectedToList(String listId) async {
    final List<String> ids = state.selectedIds.toList();
    if (ids.isEmpty) {
      return;
    }
    final String name = state.lists
        .firstWhere(
          (LeadList list) => list.id == listId,
          orElse: () => LeadList(id: listId, name: listId),
        )
        .name;
    await _runBulk(
      write: () => _repository.addToList(ids, listId),
      optimistic: state.leads
          .map(
            (Lead lead) =>
                ids.contains(lead.id) && !lead.listIds.contains(listId)
                ? lead.copyWith(listIds: <String>[...lead.listIds, listId])
                : lead,
          )
          .toList(),
      message: (BulkResult result) => _join(
        SavedStrings.bulkAdded(result.changed, name),
        SavedStrings.bulkSkipped(result.skipped),
      ),
    );
  }

  /// Removes the selection from the list being viewed (only inside a list).
  Future<void> removeSelectedFromList() async {
    final String? listId = state.query.listId;
    final List<String> ids = state.selectedIds.toList();
    if (listId == null || ids.isEmpty) {
      return;
    }
    final String name = state.selectedList?.name ?? '';
    await _runBulk(
      write: () => _repository.removeFromList(listId, ids),
      optimistic: state.leads
          .where((Lead lead) => !ids.contains(lead.id))
          .toList(),
      message: (BulkResult result) => _join(
        SavedStrings.bulkRemoved(result.changed, name),
        SavedStrings.bulkSkipped(result.skipped),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Bulk tags
  // ---------------------------------------------------------------------------

  /// Adds [tag] to the selection, respecting `CrmRules`.
  Future<void> addTagToSelected(String tag) async {
    final List<String> ids = state.selectedIds.toList();
    if (ids.isEmpty) {
      return;
    }
    await _runBulk(
      write: () => _repository.addTags(ids, <String>[tag]),
      optimistic: state.leads
          .map(
            (Lead lead) =>
                ids.contains(lead.id) &&
                    lead.tags.length < CrmRules.maxTags &&
                    !lead.tags.any(
                      (String existing) =>
                          existing.toLowerCase() == tag.toLowerCase(),
                    )
                ? lead.copyWith(tags: <String>[...lead.tags, tag])
                : lead,
          )
          .toList(),
      message: (BulkResult result) => _join(
        SavedStrings.bulkTagged(result.changed),
        SavedStrings.bulkSkipped(result.skipped),
      ),
    );
  }

  /// Removes [tag] from the selection.
  Future<void> removeTagFromSelected(String tag) async {
    final List<String> ids = state.selectedIds.toList();
    if (ids.isEmpty) {
      return;
    }
    await _runBulk(
      write: () => _repository.removeTags(ids, <String>[tag]),
      optimistic: state.leads
          .map(
            (Lead lead) => ids.contains(lead.id)
                ? lead.copyWith(
                    tags: lead.tags
                        .where(
                          (String existing) =>
                              existing.toLowerCase() != tag.toLowerCase(),
                        )
                        .toList(),
                  )
                : lead,
          )
          .toList(),
      message: (BulkResult result) => _join(
        SavedStrings.bulkUntagged(result.changed),
        SavedStrings.bulkSkipped(result.skipped),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Delete
  // ---------------------------------------------------------------------------

  /// Asks the page to confirm deleting the selection.
  void requestDeleteSelected() {
    if (state.selectedIds.isEmpty) {
      return;
    }
    _emit(SavedConfirmDeleteLeads(state.selectedIds.length));
  }

  /// Deletes the selected leads for real, after the confirmation.
  Future<void> confirmDeleteSelected() async {
    final List<String> ids = state.selectedIds.toList();
    if (ids.isEmpty) {
      return;
    }
    final SavedSnapshot previous = state.snapshot;
    _set(
      state.copyWith(
        clearSelection: true,
        snapshot: _leadsOnly(
          previous,
          previous.leads.where((Lead lead) => !ids.contains(lead.id)).toList(),
        ),
      ),
    );
    try {
      await _repository.deleteLeads(ids);
      // A deleted lead takes its reminder with it.
      for (final String id in ids) {
        await ref.read(reminderSchedulerProvider).cancel(id);
      }
      _adPolicy.recordUserAction();
      _emit(const SavedMessage(SavedStrings.deletedToast));
    } catch (error) {
      debugPrint('[saved] deleteLeads failed: $error');
      if (_disposed) {
        return;
      }
      _set(state.copyWith(snapshot: previous));
      _emit(const SavedMessage(SavedStrings.bulkFailed));
    }
  }

  // ---------------------------------------------------------------------------
  // Export
  // ---------------------------------------------------------------------------

  /// Exports every visible lead.
  void exportVisible() {
    if (state.leads.isEmpty) {
      return;
    }
    _emit(SavedOpenExport(_exportArgs()));
  }

  /// Exports the selection in the order it appears on screen.
  void exportSelected() {
    if (state.selectedIds.isEmpty) {
      return;
    }
    _emit(SavedOpenExport(_exportArgs(selectedOnly: true)));
  }

  /// The pool is always the whole visible list, so the Export screen can switch
  /// between "All leads" and "Selected only" without going back.
  ExportArgs _exportArgs({bool selectedOnly = false}) {
    final List<Lead> visible = state.leads;
    return ExportArgs(
      title: state.scopeName,
      leadIds: <String>[for (final Lead lead in visible) lead.id],
      selectedIds: selectedOnly
          ? <String>[
              for (final Lead lead in visible)
                if (state.selectedIds.contains(lead.id)) lead.id,
            ]
          : const <String>[],
      resultCount: state.snapshot.totalSaved,
      withEmail: visible.where((Lead lead) => lead.hasEmail).length,
      withPhone: visible.where((Lead lead) => lead.hasPhone).length,
    );
  }

  // ---------------------------------------------------------------------------
  // Contact actions
  // ---------------------------------------------------------------------------

  /// Calls [leadId] through `ContactLauncher`, with the shared snackbars.
  Future<void> call(String leadId) => _contact(leadId, _ContactKind.call);

  /// Opens WhatsApp for [leadId] (mobile numbers only).
  Future<void> whatsApp(String leadId) =>
      _contact(leadId, _ContactKind.whatsApp);

  /// Opens the mail composer for [leadId].
  Future<void> email(String leadId) => _contact(leadId, _ContactKind.email);

  Future<void> _contact(String leadId, _ContactKind kind) async {
    Lead? lead;
    for (final Lead candidate in state.leads) {
      if (candidate.id == leadId) {
        lead = candidate;
        break;
      }
    }
    if (lead == null) {
      return;
    }
    final ContactLaunchResult result = switch (kind) {
      _ContactKind.call =>
        lead.hasPhone
            ? await _launcher.call(lead.primaryPhone!.value)
            : ContactLaunchResult.unavailable,
      _ContactKind.whatsApp =>
        ContactRules.whatsAppPhone(lead) != null
            ? await _launcher.whatsApp(ContactRules.whatsAppPhone(lead)!.value)
            : ContactLaunchResult.unavailable,
      _ContactKind.email =>
        lead.hasEmail
            ? await _launcher.email(lead.primaryEmail!.value)
            : ContactLaunchResult.unavailable,
    };
    if (_disposed) {
      return;
    }
    _emit(
      SavedMessage(switch (result) {
        ContactLaunchResult.launched => switch (kind) {
          _ContactKind.call => CommonStrings.launchingCall,
          _ContactKind.whatsApp => CommonStrings.launchingWhatsApp,
          _ContactKind.email => CommonStrings.launchingEmail,
        },
        ContactLaunchResult.unavailable => CommonStrings.contactUnavailable,
        ContactLaunchResult.failed => CommonStrings.contactFailed,
      }),
    );
    if (result == ContactLaunchResult.launched &&
        lead.status == LeadStatus.newLead) {
      // Never silent: the page offers the status change; the user decides.
      _emit(SavedMarkContactedOffer(lead.id));
    }
  }

  /// Sets [leadId] to Contacted from the mark offer.
  Future<void> markContacted(String leadId) async {
    try {
      await _repository.updateLead(
        leadId,
        const LeadUpdate(status: LeadStatus.contacted),
      );
      _adPolicy.recordUserAction();
      _emit(const SavedMessage(SavedStrings.markedContacted));
    } catch (error) {
      debugPrint('[saved] markContacted failed: $error');
      _emit(const SavedMessage(SavedStrings.bulkFailed));
    }
  }

  // ---------------------------------------------------------------------------
  // Limit note
  // ---------------------------------------------------------------------------

  /// Dismisses the near-limit note for this session (45–49 only).
  void dismissLimitNote() {
    if (state.limitState != SavedLimitState.nearLimit) {
      return;
    }
    _set(state.copyWith(isLimitNoteDismissed: true));
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  void _subscribeSaved(SavedQuery query) {
    _savedSubscription?.cancel();
    _savedSubscription = _repository
        .watchSaved(query)
        .listen(_onSnapshot, onError: _onStoreError);
  }

  /// The store could not be read (it would not open, or a migration failed).
  ///
  /// The screen replaces its list with a calm failure state; nothing is
  /// cleared, so a retry can still succeed.
  void _onStoreError(Object error) {
    debugPrint('[saved] snapshot failed: $error');
    if (_disposed) {
      return;
    }
    _set(state.copyWith(phase: SavedPhase.failed));
  }

  void _onSnapshot(SavedSnapshot snapshot) {
    if (_disposed) {
      return;
    }
    Set<String> selection = state.selectedIds;
    if (_prunePending) {
      final Set<String> visible = <String>{
        for (final Lead lead in snapshot.leads) lead.id,
      };
      selection = selection.where(visible.contains).toSet();
      _prunePending = false;
    }
    _set(
      state.copyWith(
        snapshot: snapshot,
        selectedIds: selection,
        phase: SavedPhase.loaded,
        limitState: _gate.savedLimitState(snapshot.totalSaved),
      ),
    );
  }

  /// Swaps the query and its subscription.
  ///
  /// [prune] says whether the selection must be narrowed to the new visible set
  /// (a filter change) or kept (sort and density). [debounce] waits 250 ms so
  /// typing does not restart the stream on every keystroke.
  void _setQuery(
    SavedQuery query, {
    bool prune = true,
    bool debounce = false,
    bool immediate = false,
  }) {
    if (query == state.query && !prune) {
      return;
    }
    if (prune) {
      _prunePending = true;
    }
    _set(state.copyWith(query: query));
    _debounce?.cancel();
    if (debounce && !immediate) {
      _debounce = Timer(
        const Duration(milliseconds: 250),
        () => _subscribeSaved(query),
      );
      return;
    }
    _subscribeSaved(query);
  }

  Future<void> _runBulk({
    required Future<BulkResult> Function() write,
    required List<Lead> optimistic,
    required String Function(BulkResult) message,
  }) async {
    if (state.isBulkRunning) {
      return;
    }
    final SavedSnapshot previous = state.snapshot;
    _set(
      state.copyWith(
        snapshot: _leadsOnly(previous, optimistic),
        isBulkRunning: true,
      ),
    );
    try {
      final BulkResult result = await write();
      _adPolicy.recordUserAction();
      _emit(SavedMessage(message(result)));
    } catch (error) {
      debugPrint('[saved] bulk write failed: $error');
      if (_disposed) {
        return;
      }
      _set(state.copyWith(snapshot: previous));
      _emit(const SavedMessage(SavedStrings.bulkFailed));
    } finally {
      if (!_disposed) {
        _set(state.copyWith(isBulkRunning: false));
      }
    }
  }

  /// The same counts and facets with a different visible list.
  SavedSnapshot _leadsOnly(SavedSnapshot snapshot, List<Lead> leads) {
    return SavedSnapshot(
      leads: List<Lead>.unmodifiable(leads),
      totalSaved: snapshot.totalSaved,
      listCounts: snapshot.listCounts,
      statusCounts: snapshot.statusCounts,
      matchedCount: leads.length,
    );
  }

  String _join(String message, String skipped) {
    return skipped.isEmpty ? message : '$message. $skipped.';
  }

  String _listErrorText(ListNameError error) => switch (error) {
    ListNameError.empty => SavedStrings.listNameEmpty,
    ListNameError.tooLong => SavedStrings.listNameTooLong,
    ListNameError.invalidCharacters => SavedStrings.listNameInvalid,
    ListNameError.duplicate => SavedStrings.listNameDuplicate,
  };

  void _set(SavedState next) {
    if (_disposed) {
      return;
    }
    state = next;
  }

  void _emit(SavedUiEvent event) {
    if (_disposed || _events.isClosed) {
      return;
    }
    _events.add(event);
  }

  void _onDispose() {
    _disposed = true;
    _debounce?.cancel();
    _savedSubscription?.cancel();
    _listsSubscription?.cancel();
    _tagsSubscription?.cancel();
    _events.close();
  }
}

enum _ContactKind { call, whatsApp, email }

/// The Saved tab's controller.
///
/// Not auto-disposing: the shell keeps the tab alive in an IndexedStack, and the
/// selection and density must survive switching tabs. An app restart rebuilds it,
/// which is exactly the promised lifetime.
final NotifierProvider<SavedController, SavedState> savedControllerProvider =
    NotifierProvider<SavedController, SavedState>(SavedController.new);
