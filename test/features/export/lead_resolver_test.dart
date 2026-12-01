import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/models/models.dart';
import 'package:clienthunt/domain/repositories/lead_search_engine.dart';
import 'package:clienthunt/features/export/lead_resolver.dart';
import 'package:clienthunt/features/results/lead_session.dart';
import 'package:flutter_test/flutter_test.dart';

/// Export can be handed the whole visible pool, so resolution must not be
/// quadratic in the session size.
void main() {
  test('resolves 1000 ids in order through one session index', () async {
    final DummyDataSet data = DummyData.build();
    final Lead base = data.dentistResults.first;
    final List<Lead> leads = <Lead>[
      for (int index = 0; index < 1000; index++)
        base.copyWith(id: 'bulk-$index', name: 'Dental practice $index'),
    ];
    final LeadResolver resolver = LeadResolver(
      session: LeadSession(
        request: const SearchRequest(
          id: 'resolver-1000',
          query: SearchQuery(
            niches: <String>['Dentists'],
            locations: <String>['Ahmedabad'],
          ),
        ),
        leads: leads,
        status: LeadSessionStatus.completed,
      ),
      repository: FakeLeadRepository(data: data, latency: Duration.zero),
    );

    final List<String> ids = <String>[for (final Lead lead in leads) lead.id];
    final List<Lead> resolved = await resolver.resolve(ids);

    expect(resolved, hasLength(1000));
    expect(resolved.first.id, 'bulk-0');
    expect(resolved.last.id, 'bulk-999');
    expect(resolved.map((Lead lead) => lead.id).toList(), orderedEquals(ids));
  });
}
