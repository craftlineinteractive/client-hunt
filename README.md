# clienthunt

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Integration tests

`integration_test/` holds eight on-device smoke flows over the real app: cold
start and tab state, a free search through the rewarded test ad, Lead Detail
edits, Saved list/tag/filter/delete, the Filters Pro gate, export, Settings
(theme, defaults, clears), and the badge/caption filter count parity.

```bash
# Every flow, on one connected device or emulator.
flutter test integration_test -d <device-id>

# A single flow by its description prefix.
flutter test integration_test -d <device-id> --plain-name "4. Saved"
```

`flutter test integration_test` builds and installs a debug APK first, so it
needs a running emulator or device and takes a few minutes per run.

Each flow starts from `pumpApp` in `integration_test/support/app_harness.dart`,
which pumps `ClientHuntApp` inside its own `ProviderScope` with:

- fresh in-memory fakes for leads, lists, settings, quota, subscriptions,
  history, share, contact launching and store actions, so flows never share
  state;
- zero-latency fakes and a fixed clock (`kTestNow`);
- rewarded ads through the labelled test ad page with a zero countdown
  (`kInstantAds`), so a flow never waits on an ad;
- `debugToolsEnabledProvider` enabled, so the debug tool entry points exist.

No network call, purchase or real ad request is made. Flows keep to the same
store and UI the widget tests use, and every step goes through the public
widgets, not the controllers directly (the harness only reads state to assert).

### Keys added for the suite

- `home-niche-suggestion-<label>` and `home-city-suggestion-<label>`: the Home
  typeahead rows, so `enterSearch` picks a suggestion instead of the raw text.

## Local database

Saved leads, lists, tags and search history live in a local SQLite database
(`drift`), at `<app documents>/clienthunt.sqlite`. The decision record, the schema
and the migration procedure are in `Client Hunt Mockups/README.md` sections 15.1
to 15.4.

The drift code is generated and committed, so a fresh checkout compiles without
running the generator. Regenerate after changing a table in
`lib/data/db/app_database.dart`:

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Persistence status

| State | Where it lives | Persisted |
|---|---|---|
| Saved leads: identity, contacts, sources, social links | SQLite tables `leads`, `contact_points`, `lead_sources`, `social_links` | Yes (C1) |
| CRM fields: status, tags, note, follow-up date | `leads` and `tags` | Yes (C1) |
| Lists and membership | `lists`, `list_members` | Yes (C1) |
| Recent searches | `search_history` | Yes (C1) |
| Settings, card density, export preferences | memory (`FakeSettingsRepository`, `SavedState.density`) | No — C2 |
| Subscription cache, search quota, ad counters | memory (fakes) | No — C2 |
| Follow-up reminders as notifications | not implemented | C2 |
| Search-session results | `LeadSession` in memory | Never: unsaved results are not part of the store |

### C1 decisions

- **Sorts are total.** `SavedQueryEngine` tie-breaks on `id` after the folded
  name, matching `ORDER BY name_fold, id`. Without it two leads with the same
  name can swap between the engine and SQL, and position-by-position parity has
  no meaning. The change affects no visible order for distinct names.
- **The unfiltered 10,000-lead view is accepted for v1.** Measured at about
  279 ms per re-emission on the host (first and re-emission), because it
  materialises every visible lead and sorts 10,000 rows (`SCAN leads | USE TEMP
  B-TREE FOR ORDER BY`). Free caps saved leads at 50, so the shipped view is far
  smaller. The documented later fix is paging the saved list or an FTS table for
  the text filter; both belong to a later prompt, not to C1.
- **`LeadRepository.saveIfBelowLimit` is the only way to save under a cap.** The
  count check and the insert happen in one transaction, so two concurrent saves
  at 49/50 cannot both succeed. `saveLead` remains for edits and debug paths and
  is documented as internal-only.
- **The stream trigger is `tableUpdates`, not a `SELECT 1` watcher.** drift caches
  one stream per SQL string, so a cancelled and re-subscribed `SELECT 1` trigger
  stopped emitting. `watchTableChanges` subscribes to
  `TableUpdateQuery.onAllTables(...)` and dedupes equal snapshots.
- **Release size and signing are unchanged.** The release APK after C1 is about
  60.7 MB (63,684,032 bytes) against 53.8 MB before, and is still signed with the
  debug key. Real signing, size work and store packaging belong to prompt F.

Only leads the user saved are written. The app opens the database on first use
(`AppDatabase.lazy()`), so startup never waits for storage; if it cannot open, the
Saved tab shows "We couldn\u2019t open your saved data." with Try again and Reset
saved data.

### Backups

The database is excluded from Android cloud backup and device-to-device transfer
in `android/app/src/main/res/xml/data_extraction_rules.xml` (Android 12+) and
`android/app/src/main/res/xml/backup_rules.xml` (Android 11 and lower), including
the `-wal` and `-shm` side files. **The privacy policy must state that saved
leads are stored only on the device and are excluded from backups.**
