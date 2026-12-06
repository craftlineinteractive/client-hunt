import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/constants/app_strings.dart';
import '../../domain/ads/ad_policy.dart';
import '../../domain/entitlements/feature_gate.dart';
import '../../domain/filters/filter_rules.dart';
import '../../domain/leads/lead_save_controller.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/repositories.dart';
import '../../domain/results/results_filter.dart';
import '../../domain/saved/saved.dart';
import 'lead_session.dart';
import 'results_state.dart';

/// One-shot things the screen must do but the controller must not.
///
/// The controller never touches a `BuildContext`, a snackbar or the navigator:
/// it emits an event and the page performs it. That keeps every rule testable
/// without a widget tree.
sealed class ResultsUiEvent {
  const ResultsUiEvent();
}

/// Show a snackbar with [text].
final class ResultsMessage extends ResultsUiEvent {
  const ResultsMessage(this.text);

  final String text;
}

/// Open the paywall with a typed [LockReason].
final class ResultsOpenPro extends ResultsUiEvent {
  const ResultsOpenPro(this.reason);

  final LockReason reason;
}

/// The user left the screen at a natural break; the page shows the interstitial.
final class ResultsAdBreak extends ResultsUiEvent {
  const ResultsAdBreak(this.trigger);

  final AdTrigger trigger;
}

/// Drives one Results screen.
///
/// Scoped per [SearchRequest] so two results screens (a retry pushed behind the
/// first, for example) can never share or overwrite each other's run.
///
/// **Quota and history belong to this controller**, because only it knows when a
/// run truly completed: one free search is spent and one history entry written
/// when — and only when — `SearchCompleted` arrives with `total >= 1`, exactly
/// once per search id ([_finalisedSearchIds]). A failed, cancelled, empty or
/// zero-lead run spends nothing and records nothing.
class ResultsController extends Notifier<ResultsState> {
  ResultsController(this.request);

  /// The request the route was opened with.
  final SearchRequest request;

  final StreamController<ResultsUiEvent> _events =
      StreamController<ResultsUiEvent>.broadcast();

  /// Search ids whose completion has already been applied. The idempotency
  /// mechanism: a duplicate `SearchCompleted`, a rebuilt screen or a late event
  /// from a cancelled run can never spend a second search or write a second
  /// history entry.
  final Set<String> _finalisedSearchIds = <String>{};

  StreamSubscription<SearchEvent>? _searchSubscription;
  StreamSubscription<SavedSnapshot>? _savedSubscription;
  LeadSearchEngine? _engine;

  /// Id of the run that has not ended yet, or `null`.
  String? _activeSearchId;
  bool _disposed = false;
  int _run = 0;

  /// One-shot events; the page subscribes in `initState`.
  Stream<ResultsUiEvent> get events => _events.stream;

  @override
  ResultsState build() {
    ref.onDispose(_onDispose);
    _subscribeToSavedLeads();
    _followEffectiveDefaults();

    final ResultsState initial = ResultsState(
      request: request,
      searchId: request.id,
      activeFilters: request.filters,
      defaults: ref.read(effectiveDefaultFiltersProvider),
      sort: request.filters.sortBy,
    );
    _startSearch(initial.searchId, request.filters);
    // The session is published by the first event, not here: a Notifier may not
    // modify another provider while it is building.
    return initial;
  }

  // ---------------------------------------------------------------------------
  // Actions
  // ---------------------------------------------------------------------------

  /// Starts a new run of the same query with a new search id.
  ///
  /// The previous subscription is cancelled first, so a slow batch from the old
  /// run can never land in the new one. Quota follows the normal rule: a retry
  /// that completes with leads spends a search like any other.
  void retry() {
    _searchSubscription?.cancel();
    _searchSubscription = null;
    _run++;
    final String searchId = '${request.id}#$_run';

    final ResultsState next = ResultsState(
      request: request,
      searchId: searchId,
      activeFilters: state.activeFilters,
      defaults: state.defaults,
      sort: state.sort,
      filter: state.filter,
      isNoteDismissed: state.isNoteDismissed,
      savedIds: state.savedIds,
    );
    _set(next);
    _publishSession(next, LeadSessionStatus.searching);
    _startSearch(searchId, state.activeFilters);
  }

  /// Cancels a running search. The page then leaves the screen.
  Future<void> cancel() async {
    if (_disposed || !state.isRunning) {
      return;
    }
    final String searchId = state.searchId;
    _activeSearchId = null;
    await _searchSubscription?.cancel();
    _searchSubscription = null;
    // The screen is often popped in the same tap that cancels: by the time the
    // subscription is torn down the controller may already be disposed.
    if (_disposed) {
      return;
    }
    _set(state.copyWith(phase: ResultsPhase.cancelled));
    _publishSession(state, LeadSessionStatus.cancelled);
    try {
      await ref.read(leadSearchEngineProvider).cancel(searchId);
    } catch (error) {
      debugPrint('[results] cancel failed: $error');
    }
  }

  /// Called when the screen is being removed.
  ///
  /// While a search is running the run is cancelled silently and **no ad** is
  /// requested; the return value says whether one is. Otherwise this records one
  /// completed user action and asks the page for an interstitial at
  /// `AdTrigger.resultsClosed`.
  ///
  /// The returned bool is the synchronous answer the page needs before it pops;
  /// [ResultsAdBreak] is the same fact on the event stream, for anything that
  /// listens rather than calls.
  bool leave() {
    if (state.isRunning) {
      unawaited(cancel());
      return false;
    }
    ref.read(adPolicyProvider).recordUserAction();
    _emit(const ResultsAdBreak(AdTrigger.resultsClosed));
    return true;
  }

  /// Selects or deselects one lead.
  void toggleSelect(String leadId) {
    final Set<String> next = <String>{...state.selectedIds};
    if (!next.remove(leadId)) {
      next.add(leadId);
    }
    _set(state.copyWith(selectedIds: next));
  }

  /// Selects every currently visible lead, or clears when all are selected.
  ///
  /// Hidden leads keep whatever selection they had: the checkbox is about what
  /// the user can see.
  void selectAllVisible() {
    if (state.allVisibleSelected) {
      _set(state.copyWith(selectedIds: const <String>{}));
      return;
    }
    _set(
      state.copyWith(
        selectedIds: <String>{
          ...state.selectedIds,
          for (final Lead lead in state.visibleLeads) lead.id,
        },
      ),
    );
  }

  /// Drops the selection.
  void clearSelection() => _set(state.copyWith(selectedIds: const <String>{}));

  /// Applies a chip.
  void setChip(ResultsChip chip) =>
      _setPruning(state.copyWith(filter: state.filter.copyWith(chip: chip)));

  /// Applies a text query.
  void setQuery(String text) =>
      _setPruning(state.copyWith(filter: state.filter.copyWith(text: text)));

  /// Shows or hides the inline search field; hiding clears the query.
  void setSearchMode(bool isSearchMode) {
    _setPruning(
      state.copyWith(
        isSearchMode: isSearchMode,
        filter: isSearchMode ? state.filter : state.filter.copyWith(text: ''),
      ),
    );
  }

  /// Replaces the query with an empty one.
  void clearQuery() =>
      _setPruning(state.copyWith(filter: state.filter.copyWith(text: '')));

  /// Applies an ordering.
  void setSort(SortOption sort) => _set(state.copyWith(sort: sort));

  /// Dismisses the unverified-emails note for this session.
  void dismissNote() => _set(state.copyWith(isNoteDismissed: true));

  /// Applies the filters returned by the Filters screen.
  ///
  /// Contact presence, rating, reviews and keywords are re-applied to the leads
  /// already received. Anything that changes what the engine searches for
  /// (open status, depth, result cap, cleanup flags) sets [ResultsState
  /// .filtersChanged], and the screen offers "Search again".
  void applyFilters(SearchFilters filters) {
    // The split is one pure table (`FilterRules`): local filters are visible
    // immediately, engine filters set the note until the user searches again.
    final FiltersChange change = FilterRules.requiresNewSearch(
      state.activeFilters,
      filters,
    );
    _setPruning(
      state.copyWith(
        activeFilters: filters,
        filtersChanged: change.needsSearch,
      ),
    );
  }

  /// Clears the chip and the text query — the local-empty action.
  void clearLocalFilters() =>
      _setPruning(state.copyWith(filter: const ResultsFilter()));

  /// Saves or unsaves a lead, respecting the plan's saved-lead cap.
  ///
  /// A save past the cap opens the paywall through [ResultsOpenPro]; the page
  /// performs the navigation, so this stays testable.
  Future<void> toggleSave(Lead lead) async {
    final LeadSaveController writer = LeadSaveController(
      repository: ref.read(leadRepositoryProvider),
      gate: ref.read(featureGateProvider),
    );
    final LeadSaveOutcome outcome = await writer.toggle(lead);
    switch (outcome) {
      case LeadSaveOutcome.saved:
        _emit(const ResultsMessage(ResultsStrings.savedToast));
      case LeadSaveOutcome.unsaved:
        _emit(const ResultsMessage(ResultsStrings.unsavedToast));
      case LeadSaveOutcome.limitReached:
        _emit(const ResultsOpenPro(LockReason.savedLeadLimitReached));
    }
  }

  // ---------------------------------------------------------------------------
  // Search events
  // ---------------------------------------------------------------------------

  void _startSearch(String searchId, SearchFilters filters) {
    final LeadSearchEngine engine = ref.read(leadSearchEngineProvider);
    _engine = engine;
    _activeSearchId = searchId;
    // The area group lives on the filters; the engine reads it from the query.
    final SearchRequest runRequest = SearchRequest(
      id: searchId,
      query: request.query.copyWith(
        radiusKm: filters.radiusKm.toDouble(),
        country: filters.countryOr(request.query.country),
      ),
      filters: filters,
    );
    _searchSubscription = engine
        .search(runRequest)
        .listen(
          _onEvent,
          onError: (Object error) {
            _onEvent(
              SearchFailed(
                searchId: searchId,
                error: SearchError(
                  type: SearchErrorType.unknown,
                  message: error.toString(),
                ),
              ),
            );
          },
        );
  }

  void _onEvent(SearchEvent event) {
    if (_disposed) {
      return;
    }
    // A late event from a replaced run is never applied.
    if (event.searchId != state.searchId) {
      return;
    }
    switch (event) {
      case SearchStarted(:final List<LeadSource> sources):
        _set(
          state.copyWith(
            phase: state.leads.isEmpty
                ? ResultsPhase.searching
                : ResultsPhase.partial,
            sources: sources,
            sourceStatuses: <LeadSource, SourceStatus>{
              for (final LeadSource source in sources)
                source: state.sourceStatuses[source] ?? SourceStatus.pending,
            },
          ),
        );
      case SearchProgress(
        :final SearchStage stage,
        :final Map<LeadSource, SourceStatus> sourceStatuses,
        :final int leadsFoundSoFar,
      ):
        _set(
          state.copyWith(
            phase: state.leads.isEmpty
                ? ResultsPhase.searching
                : ResultsPhase.partial,
            stage: stage,
            sourceStatuses: sourceStatuses.isEmpty
                ? state.sourceStatuses
                : sourceStatuses,
            foundSoFar: leadsFoundSoFar > state.foundSoFar
                ? leadsFoundSoFar
                : state.foundSoFar,
          ),
        );
      case SearchPartialResults(:final List<Lead> leads, :final int foundSoFar):
        _appendLeads(leads, foundSoFar: foundSoFar);
      case SearchCompleted(:final SearchSummary summary):
        _complete(summary);
      case SearchFailed(:final SearchError error):
        _fail(error);
    }
  }

  void _appendLeads(List<Lead> batch, {required int foundSoFar}) {
    final Set<String> known = <String>{
      for (final Lead lead in state.leads) lead.id,
    };
    final List<Lead> merged = <Lead>[...state.leads];
    for (final Lead lead in _withSaved(batch, state.savedIds)) {
      if (known.add(lead.id)) {
        merged.add(lead);
      }
    }
    // Defence in depth: the engine is supposed to respect `maxResults`, but a
    // buggy or hostile one must not be able to push the list past the plan's
    // cap. Extras are dropped in arrival order, so the first leads (the best
    // matches) survive.
    final int cap = state.request.filters.maxResults;
    final List<Lead> kept = merged.length > cap
        ? merged.sublist(0, cap)
        : merged;
    final ResultsState next = state.copyWith(
      leads: List<Lead>.unmodifiable(kept),
      foundSoFar: kept.length,
      phase: ResultsPhase.partial,
    );
    _set(next);
    _publishSession(next, LeadSessionStatus.partial);
  }

  void _complete(SearchSummary summary) {
    if (state.phase == ResultsPhase.completed ||
        state.phase == ResultsPhase.empty) {
      return;
    }
    final bool isFirstCompletion = _finalisedSearchIds.add(state.searchId);
    _activeSearchId = null;
    final SearchSummary effective = _cappedSummary(summary);
    final ResultsState next = state.copyWith(
      phase: effective.total > 0 ? ResultsPhase.completed : ResultsPhase.empty,
      summary: effective,
      foundSoFar: summary.total,
      clearError: true,
    );
    _set(next);
    _publishSession(
      next,
      effective.total > 0
          ? LeadSessionStatus.completed
          : LeadSessionStatus.empty,
    );

    // The one place a search is spent and recorded. A duplicate completion, a
    // rebuild or a late event fails this guard and changes nothing.
    if (!isFirstCompletion || effective.total < 1) {
      return;
    }
    unawaited(_recordCompletedSearch(effective));
  }

  /// The summary the screen may show: when the engine reported more leads than
  /// the plan's cap allowed us to keep, the totals describe the kept leads.
  ///
  /// Otherwise the stats strip would claim 200 leads above a 50-lead list.
  SearchSummary _cappedSummary(SearchSummary summary) {
    final int cap = state.request.filters.maxResults;
    if (summary.total <= cap) {
      return summary;
    }
    return SearchSummary(
      total: state.leads.length,
      withEmail: state.leads.where((Lead lead) => lead.hasEmail).length,
      withPhone: state.leads.where((Lead lead) => lead.hasPhone).length,
      duration: summary.duration,
      perSource: summary.perSource,
    );
  }

  Future<void> _recordCompletedSearch(SearchSummary summary) async {
    // Captured before the first await: the entry must describe the run that
    // completed, even if the page is gone when the writes land.
    final String searchId = state.searchId;
    try {
      await ref.read(quotaRepositoryProvider).consumeOne();
      await ref
          .read(searchHistoryRepositoryProvider)
          .add(
            SearchHistoryEntry(
              id: 'history-$searchId',
              query: request.query,
              resultCount: summary.total,
              searchedAt: DateTime.now(),
            ),
          );
    } catch (error) {
      // A counter write failing must never invalidate results the user can see.
      debugPrint('[results] could not record the completed search: $error');
    }
  }

  void _fail(SearchError error) {
    final ResultsPhase phase = switch (error.type) {
      SearchErrorType.cancelled => ResultsPhase.cancelled,
      SearchErrorType.noResults => ResultsPhase.empty,
      _ => ResultsPhase.failed,
    };
    _activeSearchId = null;
    final ResultsState next = state.copyWith(phase: phase, error: error);
    _set(next);
    _publishSession(next, switch (phase) {
      ResultsPhase.cancelled => LeadSessionStatus.cancelled,
      ResultsPhase.empty => LeadSessionStatus.empty,
      _ => LeadSessionStatus.failed,
    });
  }

  // ---------------------------------------------------------------------------
  // Plumbing
  // ---------------------------------------------------------------------------

  /// Keeps this run on the one defaults source.
  ///
  /// Home follows a Settings or plan change while its form is untouched; an
  /// untouched run does the same here, so opening Filters from Results counts
  /// exactly what Home's badge counts instead of comparing against the filters
  /// the engine ran with minutes ago. A customized run keeps its filters and is
  /// only re-sanitized.
  void _followEffectiveDefaults() {
    ref.listen<SearchFilters>(effectiveDefaultFiltersProvider, (
      SearchFilters? previous,
      SearchFilters next,
    ) {
      if (_disposed || next == state.defaults) {
        return;
      }
      final FeatureGate gate = FeatureGate(
        ref.read(currentEntitlementsProvider),
      );
      _set(
        state.copyWith(
          defaults: next,
          activeFilters: FilterRules.followDefaults(
            current: state.activeFilters,
            defaults: state.defaults,
            nextDefaults: next,
            gate: gate,
          ),
        ),
      );
    });
  }

  void _subscribeToSavedLeads() {
    _savedSubscription = ref
        .read(leadRepositoryProvider)
        .watchSaved(const SavedQuery())
        .listen(
          (SavedSnapshot snapshot) {
            if (_disposed) {
              return;
            }
            final Set<String> ids = <String>{
              for (final Lead lead in snapshot.leads) lead.id,
            };
            // The store just changed: re-stamp the leads it affects, so no card
            // and no session copy can keep the previous answer.
            _set(
              state.copyWith(
                savedIds: ids,
                leads: _withSaved(state.leads, ids),
              ),
            );
          },
          onError: (Object error) =>
              debugPrint('[results] saved-lead watch failed: $error'),
        );
  }

  /// Rewrites each lead's `isSaved` from the store's saved set.
  ///
  /// The engine's flag describes the search result; only the database knows
  /// whether the user saved it, so the two must never diverge in state or in
  /// the published session.
  List<Lead> _withSaved(Iterable<Lead> leads, Set<String> saved) => <Lead>[
    for (final Lead lead in leads)
      if (lead.isSaved == saved.contains(lead.id))
        lead
      else
        lead.copyWith(isSaved: saved.contains(lead.id)),
  ];

  void _publishSession(ResultsState next, LeadSessionStatus status) {
    if (_disposed) {
      return;
    }
    ref
        .read(leadSessionProvider.notifier)
        .set(
          LeadSession(
            request: SearchRequest(
              id: next.searchId,
              query: request.query.copyWith(
                radiusKm: next.activeFilters.radiusKm.toDouble(),
                country: next.activeFilters.countryOr(request.query.country),
              ),
              filters: next.activeFilters,
            ),
            // Stamp each lead from the store's saved set: the session copy is
            // what Lead Detail shows while it loads, and the engine's own
            // `isSaved` would leak a search flag into a CRM field.
            leads: <Lead>[
              for (final Lead lead in next.leads)
                lead.isSaved == next.savedIds.contains(lead.id)
                    ? lead
                    : lead.copyWith(isSaved: next.savedIds.contains(lead.id)),
            ],
            summary: next.summary,
            status: status,
          ),
        );
  }

  void _set(ResultsState next) {
    if (_disposed) {
      return;
    }
    state = next;
  }

  /// Sets a state produced by a filter change, dropping now-hidden lead ids.
  ///
  /// Selection is about what the user can act on: a lead hidden by a chip or a
  /// query must not stay selected, or Export would ship leads the user cannot
  /// see. Sorting never hides anything, so it does not come through here.
  void _setPruning(ResultsState next) {
    final Set<String> visible = <String>{
      for (final Lead lead in next.visibleLeads) lead.id,
    };
    _set(
      next.copyWith(
        selectedIds: <String>{
          for (final String id in next.selectedIds)
            if (visible.contains(id)) id,
        },
      ),
    );
  }

  void _emit(ResultsUiEvent event) {
    if (!_events.isClosed) {
      _events.add(event);
    }
  }

  void _onDispose() {
    _disposed = true;
    _searchSubscription?.cancel();
    _searchSubscription = null;
    _savedSubscription?.cancel();
    _savedSubscription = null;
    _events.close();

    // The screen is gone while a search is still running: stop the work, not
    // just our subscription, so a slow source is not left crawling.
    final String? runningId = _activeSearchId;
    final LeadSearchEngine? engine = _engine;
    _activeSearchId = null;
    if (runningId != null && engine != null) {
      unawaited(
        engine.cancel(runningId).catchError((Object error) {
          debugPrint('[results] could not cancel $runningId: $error');
        }),
      );
    }
  }
}

/// One controller per request, alive only while the screen watches it.
///
/// Keyed by the whole [SearchRequest] (which has value equality), so a rebuild of
/// the same route resolves to the same run instead of starting a second one.
/// Auto-dispose means removing the screen releases the run, its leads and its
/// subscriptions — and cancels a search that was still going.
final resultsControllerProvider = NotifierProvider.autoDispose
    .family<ResultsController, ResultsState, SearchRequest>(
      ResultsController.new,
    );
