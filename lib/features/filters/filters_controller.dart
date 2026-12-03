import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/entitlements/entitlements.dart';
import '../../domain/entitlements/feature_gate.dart';
import '../../domain/filters/filter_rules.dart';
import '../../domain/models/models.dart';
import 'filters_args.dart';
import 'filters_state.dart';

/// One-shot things the Filters screen must do but the controller must not.
sealed class FiltersUiEvent {
  const FiltersUiEvent();
}

/// Show a snackbar with [text].
final class FiltersMessage extends FiltersUiEvent {
  const FiltersMessage(this.text);

  final String text;
}

/// Open the paywall with [reason], leaving the draft untouched.
final class FiltersOpenPro extends FiltersUiEvent {
  const FiltersOpenPro(this.reason);

  final LockReason reason;
}

/// The user asked to close with unapplied changes; the page confirms.
final class FiltersConfirmDiscard extends FiltersUiEvent {
  const FiltersConfirmDiscard();
}

/// The route is done: pop with [result] (the applied filters, or null).
final class FiltersPop extends FiltersUiEvent {
  const FiltersPop(this.result);

  final SearchFilters? result;
}

/// Drives one Filters route.
///
/// Auto-disposed and scoped to its [FiltersArgs], so leaving the screen drops the
/// draft. It never touches a context or the navigator: it emits events and the
/// page performs them.
class FiltersController extends Notifier<FiltersState> {
  FiltersController(this.args);

  /// The route's typed extra.
  final FiltersArgs args;

  final StreamController<FiltersUiEvent> _events =
      StreamController<FiltersUiEvent>.broadcast();

  /// One-shot events; the page subscribes in `initState`.
  Stream<FiltersUiEvent> get events => _events.stream;

  @override
  FiltersState build() {
    ref.onDispose(_events.close);

    final FeatureGate gate = ref.read(featureGateProvider);
    final SearchFilters defaults = ref.read(effectiveDefaultFiltersProvider);

    // Watch the plan without rebuilding (a rebuild would throw the draft away):
    // the gate and the sanitized draft update live when the debug plan changes.
    ref.listen<AsyncValue<Entitlements>>(entitlementsProvider, (
      AsyncValue<Entitlements>? previous,
      AsyncValue<Entitlements> next,
    ) {
      final Entitlements? entitlements = next.value;
      if (entitlements == null) {
        return;
      }
      final FeatureGate updated = FeatureGate(entitlements);
      state = state.copyWith(
        gate: updated,
        draft: FilterRules.sanitizeForPlan(state.draft, updated),
      );
    });

    // Defaults have exactly one source. When it moves, the caption and Reset's
    // target move with it, and the screen keeps counting the same number as
    // Home; an untouched draft adopts the new defaults rather than becoming a
    // deviation from them.
    ref.listen<SearchFilters>(effectiveDefaultFiltersProvider, (
      SearchFilters? previous,
      SearchFilters next,
    ) {
      final FeatureGate currentGate = FeatureGate(
        ref.read(entitlementsProvider).value ?? freeEntitlements,
      );
      state = state.copyWith(
        gate: currentGate,
        defaults: next,
        draft: FilterRules.followDefaults(
          current: state.draft,
          defaults: state.defaults,
          nextDefaults: next,
          gate: currentGate,
        ),
      );
    });

    return FiltersState(
      initial: args.initial,
      draft: FilterRules.sanitizeForPlan(args.initial, gate),
      defaults: defaults,
      sources: args.sources,
      gate: gate,
    );
  }

  // ---------------------------------------------------------------------------
  // Contact and quality
  // ---------------------------------------------------------------------------

  /// Flips one Contact switch. A locked "No website" opens the paywall and
  /// never changes the draft.
  void toggleContact(FiltersContactField field) {
    if (field == FiltersContactField.noWebsite) {
      final LockReason? reason = state.noWebsiteLockReason;
      if (reason != null) {
        _emit(FiltersOpenPro(reason));
        return;
      }
    }
    state = state.copyWith(
      draft: switch (field) {
        FiltersContactField.hasEmail => state.draft.copyWith(
          hasEmail: !state.draft.hasEmail,
        ),
        FiltersContactField.hasPhone => state.draft.copyWith(
          hasPhone: !state.draft.hasPhone,
        ),
        FiltersContactField.hasWebsite => state.draft.copyWith(
          hasWebsite: !state.draft.hasWebsite,
        ),
        FiltersContactField.hasWhatsApp => state.draft.copyWith(
          hasWhatsApp: !state.draft.hasWhatsApp,
        ),
        FiltersContactField.hasSocial => state.draft.copyWith(
          hasSocial: !state.draft.hasSocial,
        ),
        FiltersContactField.noWebsite => state.draft.copyWith(
          noWebsite: !state.draft.noWebsite,
        ),
      },
    );
  }

  /// Sets the minimum rating; null is Any.
  void setMinRating(double? rating) {
    state = state.copyWith(
      draft: rating == null
          ? state.draft.copyWith(clearMinRating: true)
          : state.draft.copyWith(minRating: rating),
    );
  }

  /// Sets the minimum review count; null is Any.
  void setMinReviews(int? reviews) {
    state = state.copyWith(
      draft: reviews == null
          ? state.draft.copyWith(clearMinReviews: true)
          : state.draft.copyWith(minReviews: reviews),
    );
  }

  /// Sets Any / Open now.
  void setOpenStatus(OpenStatus status) {
    state = state.copyWith(draft: state.draft.copyWith(openStatus: status));
  }

  // ---------------------------------------------------------------------------
  // Keywords
  // ---------------------------------------------------------------------------

  /// Adds [raw] to one list, or records the validation error. [raw] is normalized
  /// before it reaches the draft.
  void addKeyword(KeywordTarget target, String raw) {
    final KeywordError? error = FilterRules.validateKeyword(
      raw,
      existingInclude: state.draft.mustInclude,
      existingExclude: state.draft.exclude,
      target: target,
    );
    if (error != null) {
      state = target == KeywordTarget.include
          ? state.copyWith(includeError: error, clearExcludeError: true)
          : state.copyWith(excludeError: error, clearIncludeError: true);
      return;
    }
    final String keyword = FilterRules.normalizeKeyword(raw);
    final List<String> include = <String>[...state.draft.mustInclude];
    final List<String> exclude = <String>[...state.draft.exclude];
    if (target == KeywordTarget.include) {
      include.add(keyword);
    } else {
      exclude.add(keyword);
    }
    state = state.copyWith(
      draft: state.draft.copyWith(mustInclude: include, exclude: exclude),
      clearIncludeError: true,
      clearExcludeError: true,
    );
  }

  /// Removes [keyword] from one list.
  void removeKeyword(KeywordTarget target, String keyword) {
    final List<String> include = <String>[...state.draft.mustInclude];
    final List<String> exclude = <String>[...state.draft.exclude];
    if (target == KeywordTarget.include) {
      include.remove(keyword);
    } else {
      exclude.remove(keyword);
    }
    state = state.copyWith(
      draft: state.draft.copyWith(mustInclude: include, exclude: exclude),
      clearIncludeError: true,
      clearExcludeError: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Area
  // ---------------------------------------------------------------------------

  /// Country is a fixed list with one entry, so this is a no-op for now; it
  /// exists so the screen can call it once more countries arrive.
  void setCountry(String? country) {
    // Countries are not user-selectable yet (kSupportedCountries has one entry).
  }

  /// Sets the radius, clamped to the supported range.
  void setRadius(int km) {
    state = state.copyWith(
      draft: state.draft.copyWith(
        radiusKm: km.clamp(kMinRadiusKm, kMaxRadiusKm),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Results and cleanup
  // ---------------------------------------------------------------------------

  /// Sets Fast or Deep. Deep on Free opens the paywall and changes nothing.
  void setDepth(SearchDepth depth) {
    final LockReason? reason = depth.isPro
        ? state.gate.reasonForDepth(depth)
        : null;
    if (reason != null) {
      _emit(FiltersOpenPro(reason));
      return;
    }
    state = state.copyWith(draft: state.draft.copyWith(depth: depth));
  }

  /// Sets the result cap. A locked cap opens the paywall and changes nothing.
  void setMaxResults(int value) {
    final LockReason? reason = state.gate.reasonForMaxResults(value);
    if (reason != null) {
      _emit(FiltersOpenPro(reason));
      return;
    }
    state = state.copyWith(draft: state.draft.copyWith(maxResults: value));
  }

  /// Sets the ordering.
  void setSort(SortOption sort) {
    state = state.copyWith(draft: state.draft.copyWith(sortBy: sort));
  }

  /// Flips one Cleanup switch.
  void toggleCleanup(FiltersCleanupField field) {
    state = state.copyWith(
      draft: switch (field) {
        FiltersCleanupField.dedupe => state.draft.copyWith(
          dedupe: !state.draft.dedupe,
        ),
        FiltersCleanupField.skipSaved => state.draft.copyWith(
          skipSaved: !state.draft.skipSaved,
        ),
        FiltersCleanupField.removeInvalidPhones => state.draft.copyWith(
          removeInvalidPhones: !state.draft.removeInvalidPhones,
        ),
        FiltersCleanupField.groupByCity => state.draft.copyWith(
          groupByCity: !state.draft.groupByCity,
        ),
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Apply, reset, close
  // ---------------------------------------------------------------------------

  /// Returns the draft to the defaults.
  void reset() {
    state = state.copyWith(
      draft: state.defaults,
      clearIncludeError: true,
      clearExcludeError: true,
    );
  }

  /// Emits the draft as the route result. The page pops with it.
  void apply() {
    _emit(FiltersPop(state.draft));
  }

  /// Asks to leave: with changes the page confirms, without them it just pops.
  void requestClose() {
    if (state.hasChanges) {
      _emit(const FiltersConfirmDiscard());
      return;
    }
    _emit(const FiltersPop(null));
  }

  /// Discards the draft and pops with null (after the page's confirmation).
  void discard() {
    _emit(const FiltersPop(null));
  }

  void _emit(FiltersUiEvent event) {
    if (!_events.isClosed) {
      _events.add(event);
    }
  }
}

/// One controller per Filters route, alive only while the screen watches it.
final filtersControllerProvider = NotifierProvider.autoDispose
    .family<FiltersController, FiltersState, FiltersArgs>(
      FiltersController.new,
    );
