import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/models/models.dart';
import '../../domain/repositories/lead_repository.dart';
import '../results/lead_session.dart';

/// Turns the ids in an [ExportArgs] back into leads.
///
/// Results and Saved pass ids, not objects, so the Export screen can be opened
/// again after the list has changed underneath it. Resolution order matches Lead
/// Detail: the current search session first (so an unsaved result exports exactly
/// as the card showed it), then the saved store. An id that is in neither is
/// dropped, which is what makes a cold-started export show its empty state
/// instead of failing.
class LeadResolver {
  const LeadResolver({required this.session, required this.repository});

  /// The latest search session, or `null` before the first search.
  final LeadSession? session;

  /// Saved leads, the fallback for ids the session does not know.
  final LeadRepository repository;

  /// Every lead that could be resolved, in [ids] order.
  ///
  /// The session is indexed once for the whole call. A 1000-lead export
  /// therefore costs one map build plus up to 1000 repository lookups, instead
  /// of a linear scan of the session per id (which was O(n²) and visibly slow
  /// at the top of the range).
  Future<List<Lead>> resolve(List<String> ids) async {
    if (ids.isEmpty) {
      return const <Lead>[];
    }
    final Map<String, Lead> sessionLeads =
        session?.leadsById ?? const <String, Lead>{};
    final List<Lead?> resolved = await Future.wait<Lead?>(
      ids.map(
        (String id) async => sessionLeads[id] ?? await repository.getLead(id),
      ),
    );
    return <Lead>[for (final Lead? lead in resolved) ?lead];
  }
}

/// The resolver for the current session and saved store.
final Provider<LeadResolver> leadResolverProvider = Provider<LeadResolver>((
  Ref ref,
) {
  return LeadResolver(
    session: ref.watch(leadSessionProvider),
    repository: ref.watch(leadRepositoryProvider),
  );
});
