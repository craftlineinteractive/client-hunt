import 'package:clienthunt/data/db/app_database.dart';
import 'package:clienthunt/data/db/database_seeder.dart';
import 'package:clienthunt/data/db/db_lead_repository.dart';
import 'package:clienthunt/data/fake/fake.dart';
import 'package:clienthunt/domain/repositories/repositories.dart';

import 'repository_contract.dart';

/// The same contract, run twice: once against the fake screens are built on and
/// once against the SQLite repository that replaces it.
void main() {
  final DateTime now = DateTime(2026, 11, 26, 9);

  DummyDataSet data() => DummyData.build(now: now);

  late AppDatabase current;

  runLeadRepositoryContract(
    implementation: 'fake',
    create: () async => FakeLeadRepository(
      data: data(),
      latency: Duration.zero,
      clock: () => now,
    ),
    dispose: (LeadRepository repository) async {
      await (repository as FakeLeadRepository).dispose();
    },
    data: data,
  );

  runLeadRepositoryContract(
    implementation: 'sqlite',
    create: () async {
      current = AppDatabase.memory();
      final DummyDataSet set = data();
      await DatabaseSeeder(
        current,
        clock: () => now,
      ).replaceAll(leads: set.savedLeads, lists: set.lists);
      return DbLeadRepository(current, clock: () => now);
    },
    dispose: (LeadRepository repository) async {
      await current.close();
    },
    data: data,
  );
}
