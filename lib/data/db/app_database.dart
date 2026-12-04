import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// **The on-device store for saved leads and their CRM data.**
///
/// Only leads the user saved are persisted. Leads that exist only inside a
/// search session stay in `LeadSession` in memory and are never written here.
///
/// Schema decisions (see the mockups README section 15.3):
///
/// * ids and dates: the model's `String` ids are kept verbatim; every `DateTime`
///   is stored as milliseconds since the epoch, UTC, in an `INTEGER` column.
/// * `leads.status` stores `LeadStatus.index`; the UI order is the enum order, so
///   sorting by status is sorting by that integer (README section 15.3).
/// * `leads.search_text` is the precomputed, diacritics-folded haystack built by
///   `LeadSearchText` with the **same** normalizer the pure engine uses, so SQL
///   text search and `SavedQueryEngine.matchesText` agree.
/// * foreign keys are enforced (`PRAGMA foreign_keys = ON` in `beforeOpen`) and
///   every child row cascades from its lead; list membership cascades from both
///   the list and the lead.
@DriftDatabase(
  tables: <Type>[
    Leads,
    ContactPoints,
    LeadSources,
    SocialLinks,
    Tags,
    Lists,
    ListMembers,
    SearchHistory,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// An in-memory database for tests and for integration flows. Each instance is
  /// independent.
  AppDatabase.memory() : super(NativeDatabase.memory());

  /// A database backed by [file], used by the app and by the persistence flow.
  AppDatabase.file(File file) : super(NativeDatabase(file));

  /// The app's database, opened on the first query rather than at startup.
  ///
  /// `LazyDatabase` defers the file open (and the documents-directory lookup)
  /// until the first statement, so `main` never waits for storage. A failure to
  /// open surfaces on that first query, which the repository turns into a
  /// `RepositoryException` and the Saved screen shows as its failure state.
  AppDatabase.lazy()
    : super(
        LazyDatabase(() async {
          final Directory dir = await getApplicationDocumentsDirectory();
          return NativeDatabase(File(p.join(dir.path, AppDatabase.fileName)));
        }),
      );

  /// The schema version this build writes.
  static const int currentSchemaVersion = 1;

  /// The name of the database file inside the app documents directory.
  static const String fileName = 'clienthunt.sqlite';

  @override
  int get schemaVersion => AppDatabase.currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
      await _createIndexes();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      // Every schema change lands as a [DbMigration] step. See the mockups
      // README section 15.4 for the procedure and an example from v1 to v2.
      for (final DbMigration step in dbMigrations) {
        if (migrationApplies(step, from: from, to: to)) {
          await step.apply(this, m);
        }
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Indexes that are not implied by a column declaration.
  ///
  /// `leads.status` and `leads.reminder_at` are declared `.indexed()`; these
  /// cover the lookups the Saved screen makes.
  Future<void> _createIndexes() async {
    await customStatement(
      'CREATE INDEX IF NOT EXISTS leads_signature_idx '
      'ON leads (signature)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS leads_saved_at_idx '
      'ON leads (saved_at)',
    );
    await customStatement(
      'CREATE UNIQUE INDEX IF NOT EXISTS lists_name_key_idx '
      'ON lists (name_key)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS search_history_at_idx '
      'ON search_history (created_at)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS list_members_lead_idx '
      'ON list_members (lead_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS tags_lead_idx '
      'ON tags (lead_id)',
    );
    await customStatement(
      'CREATE INDEX IF NOT EXISTS contact_points_lead_idx '
      'ON contact_points (lead_id)',
    );
  }

  /// Deletes every saved lead, list membership and list, and every search. Used
  /// by "Reset saved data" and by the debug seeder's wipe step.
  Future<void> wipe() async {
    await transaction(() async {
      await delete(listMembers).go();
      await delete(tags).go();
      await delete(contactPoints).go();
      await delete(leadSources).go();
      await delete(socialLinks).go();
      await delete(leads).go();
      await delete(lists).go();
      await delete(searchHistory).go();
    });
  }
}

/// One schema migration step.
///
/// Adding v2 (example — do not copy the column, it is illustrative):
///
/// 1. Change the table or add one, and raise [AppDatabase.schemaVersion] to 2.
/// 2. Add `DbMigration(from: 1, to: 2, describe: 'add leads.archived_at',
///    apply: (db, m) async { await m.addColumn(db.leads, db.leads.archivedAt); })`
///    to [dbMigrations].
/// 3. Regenerate (`dart run build_runner build --delete-conflicting-outputs`).
/// 4. Add a test to `test/data/db/migration_test.dart`: create a v1 file with
///    the v1 schema, insert a row, reopen with the new build, assert the row
///    survived and the new column has its default. `MigrationHarness` in that
///    file runs exactly this shape, so a new step is one record plus one test.
class DbMigration {
  const DbMigration({
    required this.from,
    required this.to,
    required this.describe,
    required this.apply,
  });

  final int from;
  final int to;
  final String describe;
  final Future<void> Function(AppDatabase db, Migrator migrator) apply;
}

/// Steps applied by [AppDatabase.migration]. Empty at schema version 1.
const List<DbMigration> dbMigrations = <DbMigration>[];

/// True when [step] is part of an upgrade from [from] to [to].
///
/// Pulled out of the migration loop so the harness can prove the selection rule
/// without a real schema change: an empty list means v1 to v1 is a no-op.
bool migrationApplies(DbMigration step, {required int from, required int to}) =>
    step.from >= from && step.to <= to;

// ---------------------------------------------------------------------------
// Tables
// ---------------------------------------------------------------------------

/// A saved lead: identity, discovery and CRM fields in one row.
@TableIndex(name: 'leads_status_idx', columns: <Symbol>{#status})
@TableIndex(name: 'leads_reminder_idx', columns: <Symbol>{#reminderAt})
@DataClassName('LeadRow')
class Leads extends Table {
  TextColumn get id => text()();

  TextColumn get name => text()();
  TextColumn get category => text().withDefault(const Constant(''))();
  TextColumn get address => text().withDefault(const Constant(''))();
  TextColumn get area => text().withDefault(const Constant(''))();
  TextColumn get city => text().withDefault(const Constant(''))();
  TextColumn get state => text().withDefault(const Constant(''))();
  TextColumn get country => text().withDefault(const Constant('India'))();

  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();

  TextColumn get website => text().nullable()();

  RealColumn get rating => real().nullable()();
  IntColumn get reviewCount => integer().nullable()();
  BoolColumn get isOpenNow => boolean().nullable()();
  TextColumn get openingHours => text().nullable()();

  IntColumn get confidenceScore => integer().withDefault(const Constant(0))();
  IntColumn get discoveredAt => integer()();

  BoolColumn get isSaved => boolean().withDefault(const Constant(true))();
  IntColumn get savedAt => integer().nullable()();

  /// `LeadStatus.index`.
  IntColumn get status => integer().withDefault(const Constant(0))();

  TextColumn get note => text().withDefault(const Constant(''))();

  /// Follow-up time; nullable, so filtered and sorted with NULLs last.
  IntColumn get reminderAt => integer().nullable()();

  /// `LeadSignature.of(lead)`, indexed for the `skipSaved` check.
  TextColumn get signature => text().withDefault(const Constant(''))();

  /// Folded haystack for text search; built by `LeadSearchText`.
  TextColumn get searchText => text().withDefault(const Constant(''))();

  /// Only the digits of the same haystack, for phone queries.
  TextColumn get searchDigits => text().withDefault(const Constant(''))();

  /// Folded name, so SQL name sorting matches the engine's `foldText(name)`.
  TextColumn get nameFold => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// One way to reach a saved lead: a phone number or an email address.
@DataClassName('ContactRow')
class ContactPoints extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get leadId =>
      text().references(Leads, #id, onDelete: KeyAction.cascade)();

  /// `'phone'` or `'email'`.
  TextColumn get kind => text()();

  TextColumn get value => text()();
  TextColumn get typeLabel => text().withDefault(const Constant(''))();

  /// `PhoneKind.index` for phone rows; null for emails.
  IntColumn get phoneKind => integer().nullable()();

  /// Email-only flags.
  BoolColumn get emailRoleBased =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get emailDisposable =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get emailDomainHasMx =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get emailMatchesWebsiteDomain =>
      boolean().withDefault(const Constant(false))();

  /// `ValidationStatus.index`.
  IntColumn get status => integer().withDefault(const Constant(0))();
  RealColumn get confidence => real().withDefault(const Constant(0))();
  TextColumn get foundOnUrl => text().nullable()();
  IntColumn get foundAt => integer().nullable()();
  BoolColumn get isPrimary => boolean().withDefault(const Constant(false))();

  /// Keeps discovery order, which the UI shows.
  IntColumn get position => integer().withDefault(const Constant(0))();
}

/// The sources a saved lead was discovered on.
@DataClassName('LeadSourceRow')
class LeadSources extends Table {
  TextColumn get leadId =>
      text().references(Leads, #id, onDelete: KeyAction.cascade)();
  IntColumn get source => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{leadId, source};
}

/// Social profile links (Instagram, LinkedIn, …) for a saved lead.
@DataClassName('SocialLinkRow')
class SocialLinks extends Table {
  TextColumn get leadId =>
      text().references(Leads, #id, onDelete: KeyAction.cascade)();
  IntColumn get source => integer()();
  TextColumn get url => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{leadId, source};
}

/// The user's tags. `tag_key` is the folded value; unique per lead.
@DataClassName('TagRow')
class Tags extends Table {
  TextColumn get leadId =>
      text().references(Leads, #id, onDelete: KeyAction.cascade)();
  TextColumn get tag => text()();
  TextColumn get tagKey => text()();
  IntColumn get position => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{leadId, tagKey};
}

/// A user-created list. `name_key` is folded, and unique case-insensitively.
@DataClassName('ListRow')
class Lists extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get nameKey => text()();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Which saved leads belong to which list. Cascades from both sides.
@DataClassName('ListMemberRow')
class ListMembers extends Table {
  TextColumn get listId =>
      text().references(Lists, #id, onDelete: KeyAction.cascade)();
  TextColumn get leadId =>
      text().references(Leads, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{listId, leadId};
}

/// One past search, newest first on Home.
@DataClassName('SearchHistoryRow')
class SearchHistory extends Table {
  TextColumn get id => text()();
  TextColumn get niches => text()();
  TextColumn get locations => text()();
  TextColumn get sources => text().withDefault(const Constant('maps'))();
  RealColumn get radiusKm => real().withDefault(const Constant(25))();
  TextColumn get country => text().withDefault(const Constant('India'))();
  IntColumn get leadCount => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

// ---------------------------------------------------------------------------
// Opening
// ---------------------------------------------------------------------------

/// Opens the app database lazily in the documents directory.
///
/// The first call creates the file; the app never awaits this before the first
/// frame — the provider that owns it is read by the stores, not by `main`.
Future<AppDatabase> openAppDatabase() async {
  final Directory dir = await getApplicationDocumentsDirectory();
  return AppDatabase.file(File(p.join(dir.path, AppDatabase.fileName)));
}

/// The path of the database file, for diagnostics and device checks.
Future<String> appDatabasePath() async {
  final Directory dir = await getApplicationDocumentsDirectory();
  return p.join(dir.path, AppDatabase.fileName);
}
