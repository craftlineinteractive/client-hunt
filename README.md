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
| Settings: theme, default country/sources, max results, dedupe, skip saved, ad personalization | preferences (`SharedPreferencesAsync`, key `settings.*`) | Yes (C2) |
| Saved card density | preferences (`saved.density`) | Yes (C2) |
| Export preferences: format, columns, cleanup switches | preferences (`export.*`) | Yes (C2) |
| Subscription cache: tier, plan, renewal, verification time, offers snapshot | preferences (`subscription.*`) | Yes (C2) |
| Free daily search count | preferences, keyed by local date (`quota.date`, `quota.used`) | Yes (C2) |
| Ad counters and policy | memory (`AdPolicy`, `FakeAdService`) | No — session only by design |
| Follow-up reminders | the OS notification manager (inexact alarms), restored at launch and by the plugin's boot receiver | Yes (C2) |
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

### Subscription cache and cold start

The last known subscription and the time the store last confirmed it are stored
in preferences (`subscription.*`). At launch the cached status is used **before**
the store is contacted, so a paying user never sees a lock flash. The pure rule
lives in `SubscriptionTrust.effectiveStatus(cached, lastVerifiedAt, now, outcome)`
in `lib/domain/subscription/subscription_trust.dart`:

| Input | Result |
|---|---|
| store **confirmed** | the cached status, and `lastVerifiedAt` becomes now |
| store **expired** | Free immediately, no grace |
| store **unreachable**, cached Free | Free |
| store **unreachable**, cached Pro, never verified | Free — there is no evidence of a purchase |
| store **unreachable**, device clock more than 5 minutes behind `lastVerifiedAt` | Free until a verification succeeds |
| store **unreachable**, otherwise | cached Pro until the later of `renewsAt` and `lastVerifiedAt + 48h` |
| past that deadline | Free until a verification succeeds |

The cache stores only the status, its verification time and the last offers
snapshot; a corrupt or unknown cache reads back as Free and unverified.
Reconciliation runs once per launch, outside the first frame, through
`SubscriptionReconciler` (the fake for now, Play Billing in prompt E).

### Startup sequence (C2)

Cold start does as little as possible, in this order, and never opens the
database early:

1. `WidgetsFlutterBinding.ensureInitialized()`, font licences, portrait lock.
2. `AppStartup.load()`: one `SharedPreferencesAsync.getAll()` behind a **2 s**
   timeout. Settings, the subscription cache and the quota date key all come
   from that one read. On a timeout the app starts on defaults and the load
   continues in the background; the settings repository re-reads and emits when
   it lands.
3. `runApp`, with the loaded settings and the trust-derived subscription status
   overridden into the provider graph, so the **first frame** already has the
   stored theme and the right Free/Pro entitlements.
4. After the first frame: the database opens lazily on first use; the
   subscription reconcile runs; reminder restoration (`rescheduleAll`) runs; a
   notification that launched the app is routed to Lead Detail.

Measured on the emulator with `adb shell am start -W -n
com.craftlineinteractive.clienthunt/.MainActivity`, cold launches (force-stop
between runs, one warm-up run after each install), TotalTime in milliseconds:

| Build | Run 1 | Run 2 | Run 3 | Run 4 | Run 5 | Median |
|---|---|---|---|---|---|---|
| C1 release, before C2 | 1184 | 1162 | 1152 | 1311 | 1164 | **1164** |
| C2 release, after C2 | 1110 | 1227 | 1103 | 1293 | 1304 | **1227** |
| C2 debug (JIT), for reference | 8350 | 4511 | 3280 | — | — | — |

The release build is **5.4 % slower** than C1 (1227 ms against 1164 ms), inside
the 15 % budget, so no startup fix was made. Both runs used the same emulator,
AVD and Android version; the C1 figure came from a temporary worktree at
`bc167bf`, removed afterwards.

### Reminder timing decision (C3)

- Reminders stay **inexact**: the app never declares `SCHEDULE_EXACT_ALARM` or
  `USE_EXACT_ALARM`.
- On the API 36 emulator an inexact alarm is registered with a **1 hour window**,
  so a reminder may arrive up to about an hour after the chosen time (usually
  sooner, and never before it).
- Copy therefore says **"around"** and never promises an exact time: the row
  reads `Reminder around <date, time>` and the date picker says `You'll get a
  reminder around this time.`

### Follow-up reminders

A follow-up date on a saved lead now schedules a **local** notification; the
earlier B3 rule ("a date, never an alert") is superseded by C2.

- Channel: `follow_up_reminders`, "Follow-up reminders", default importance,
  monochrome small icon `@drawable/ic_follow_up`.
- Title `Follow up: <name>`, body the note's first line or `Time to follow up`,
  payload the lead id. Tapping opens Lead Detail, cold or warm start; a deleted
  lead shows the screen's existing not-found state.
- Scheduling is **inexact** (`inexactAllowWhileIdle`): no
  `SCHEDULE_EXACT_ALARM`, and the OS may deliver a reminder a few minutes late.
  That trade is deliberate for a follow-up.
- `POST_NOTIFICATIONS` is requested the first time a date is set, never at app
  start. A denied permission still saves the date and shows
  "Reminders are off..." with a button to the system notification settings.
- A past time is saved but not scheduled, and the row says the time has passed.
- Cancellation: clearing or changing the date, deleting the lead, unsaving it,
  deleting selected saved leads, and "Clear saved leads" all cancel or replace
  the reminder. Every launch re-schedules the future reminders from the database
  as a safety net, skipping past dates.
- Reminders are produced on the device only: no lead, note or reminder is sent
  anywhere. The privacy policy and the Play data-safety form should say so.

### C2 verification on the emulator (2026-12-06)

AVD `emulator-5554`, Android 16 (API 36), 1440x3120 at 560 dpi (411 dp).
Debug build for the interactive checks, release build for startup and packaging.

| Check | Result | Evidence |
|---|---|---|
| Settings survive a force-stop (theme Dark, sources Maps + Instagram, max results 100, both switches) | PASS | values still selected after relaunch |
| Dark theme on the first Flutter frame | PASS | Home rendered dark, Pro chips unlocked, no lock flash |
| No white flash before that frame | **FAIL** | the native launch window is white: `drawable/launch_background` uses `?android:colorBackground` from the Light `LaunchTheme`, and the app's own Dark choice does not change the Android night mode |
| Pro survives a cold start from cache | PASS | "Unlimited" and unlocked social chips after force-stop |
| Pro survives a cold start with the network off (inside the 48 h window) | PASS | airplane mode on, relaunch, still Pro |
| Quota survives a force-stop | PASS | 5/5, one search, 4/5 after relaunch |
| Permission dialog appears when the date is set, not at launch | PASS | dialog on the follow-up confirm, `POST_NOTIFICATIONS: granted=true` afterwards |
| Follow-up date saved and an alarm registered | PASS | `reminder_at` in SQLite; `dumpsys alarm` shows `RTC_WAKEUP ... ScheduledNotificationReceiver` with a 1 h inexact window |
| Notification delivered, shade screenshot, tap routing, denial, cancellation, reboot | **NOT RUN** | ran out of session budget; the alarm above was set for 22:00 and the emulator was reset before it fired |
| Calendar date forward/backward quota rules on device | **NOT RUN** | covered by `test/data/prefs/quota_storage_test.dart` |
| 320 dp / 1.3 text / dark sweep of all eight screens | **NOT RUN** | the app never painted a frame during the 320 dp attempt; no Flutter exception in logcat, cause not established |
| Release packaging: 66.4 MB, minSdk 24, targetSdk 36, `zipalign -c -P 16 4` OK, every `PT_LOAD` at 0x4000 or 0x10000 | PASS | see the C2 report |

A defect found here is fixed in `fix(lead-detail): report a follow-up date that
could not be saved`: a follow-up on a lead that is no longer in the store failed
silently, with the date reverting and no message.

### C3 verification on the emulator (2026-12-07)

Same AVD as C2: Android 16 (API 36), 1440x3120 at 560 dpi (411 dp). Debug build
installed with `adb install` and driven only through `adb` (taps, swipes,
`uiautomator dump`, `screencap`) plus the integration suite.

| Check | Result | Evidence |
|---|---|---|
| Bookmarking a result saves it, and Saved lists it | **NOT RUN** | the integration harness could not flip the card's bookmark after five attempts, so no flow was left in the tree; the real-database tests (`results_saved_state_test.dart`, `results_saved_invariant_test.dart`) cover the same path |
| Native launch window follows the app's Dark choice on a Light system | PASS | launcher, then `rgb(11,11,11)` splash frames, then the dark app; C2 captured `rgb(252,252,252)` for the same launch |
| Native launch window follows the app's Light choice on a Dark system | PASS | `cmd uimode night yes` with the app set to Light: splash and app both `rgb(251,251,251)` |
| Theme switch keeps the tab and the typed search text | PASS | "statecheck" was still in the niche field after Dark to System, and the tab did not reset |
| Notification permission is asked by the action, not at launch | PASS | revoking `POST_NOTIFICATIONS`, then tapping "Show test reminder now", showed the system dialog |
| A test notification is posted with the follow-up copy | PASS | shade screenshot: "Follow up: Test lead / Posted by the debug controls" |
| A forced store answer reaches the trust rule | PASS | "Expired" produced the snackbar, "effective Free" and the Go Pro card in place of the Pro card |
| Scheduled reminder delivered, tap routing, denial copy, cancellation, reboot restore | **NOT RUN** | the session budget ran out while driving the gallery's debug controls; these were also left open by C2 |
| Quota calendar rules on the device clock | **NOT RUN** | covered by `quota_storage_test.dart` and the debug-clock test; the gallery clock was not exercised past the forced downgrade |
| 320 dp / 1.3 text sweep of all eight screens | **NOT RUN** | not attempted this session |
| Integration suite | PASS | `flutter test integration_test -d emulator-5554`, all 8 flows |

The launch window is now set with `UiModeManager.setApplicationNightMode` over
the `clienthunt/app_night_mode` channel, applied at launch and on every theme
change. It is a no-op below API 31, where Android has no per-app night mode, so
on API 24-30 a Light system still shows a light launch window for a Dark app.

Debug builds also carry a **Device checks** section in the design gallery: post
a test reminder now, schedule one two minutes out, force each store answer, age
the last successful store check by 0, 47 or 49 hours, and move the clock that
the quota and the subscription trust rule read. It exists only behind the
debug-only gallery route.

## Release checklist (privacy and store)

Release blockers found up to and including C2. None of these is a code defect;
each one must be closed before a production upload.

1. **Privacy Policy and Terms of Use must be hosted and rewritten.**
   `AppLinks` still points at `example.com/clienthunt/{terms,privacy}`. The old
   GetLead policy does not describe subscriptions and billing, local follow-up
   notifications, the ads consent flow, backup exclusion, or that leads and
   notes live only on the device.
2. **Support email.** `support@yourdomain` is a placeholder in `AppLinks` and in
   `AppStrings` (the Settings screen shows it verbatim).
3. **Play data-safety form.** Declare: CRM data and reminders stored on the
   device only; no account and no cloud sync; Google Play Billing for
   purchases; ads with an advertising ID after consent; notification permission
   asked only when a follow-up date is set.
4. **Notification permission wording.** The system dialog is Android's; the app
   preface ("Reminders are off...") is in `app_strings.dart`. Store listing copy
   must say reminders are local and optional.
5. **Real signing keystore.** Release builds are signed with the debug key
   (`flutter build apk --release` succeeded, but not with an upload key).
6. **App size.** Release APK is 66.4 MB (C1: 63.7 MB). Split per ABI or ship an
   App Bundle; the reminder stack added ~2.7 MB, mostly `timezone` data.
7. **AdMob test to production IDs.** The rewarded flow uses a sample ad; prompt
   E swaps in AdMob with test unit ids first.
8. **minSdk 24.** Raised in C2 for `flutter_local_notifications` 22.3.3 and core
   library desugaring. The share of devices below API 24 was **not verified** in
   this run; check the Android Studio distribution dashboard before uploading.
9. **Sample reviews removal.** `kShowSampleProReviews` is debug-only; make sure
   the release build does not show the sample reviews (the flag defaults to
   `kDebugMode`, so this holds, but the mockups must not be copied into store
   screenshots).
10. **Placeholders in `lib/`.** `TODO(release)` markers remain in
    `lib/core/constants/app_links.dart` (terms, privacy, help, support email,
    Play listing). `AppStrings.supportEmail` duplicates the placeholder.

## Package decisions

Every package below was checked on pub.dev and in the resolved artifacts
(`.dart_tool/package_config.json` and the package's own `android/build.gradle`),
not from memory. Checked 2026-12-04.

### Settings and small preferences: key-value storage, not the database

| Candidate | Version checked | Facts |
|---|---|---|
| `shared_preferences` (flutter.dev, verified) | 2.5.6, published about two months before this check | Three APIs: legacy `SharedPreferences`, `SharedPreferencesAsync` (no cache, every read hits the platform), `SharedPreferencesWithCache` (loads once, then synchronous reads). Android implementation `shared_preferences_android` 2.5.5. |
| drift (already a dependency) | 2.35.4 | Transactional and consistent with the lead tables, but a settings read would open the database, and C2 keeps the database closed until after the first frame. |
| platform `SharedPreferences` via a channel | — | Hand-written Kotlin/Swift storage and migration code for six fields; no benefit over the maintained plugin. |

**Choice: `shared_preferences` 2.5.6**, read through `SharedPreferencesAsync`
and cached in memory by the repository. The rule of thumb applied: a value that
must stay consistent with other tables or needs a transaction belongs in the
database; settings, the subscription cache and the daily quota are independent
values, so key-value storage is enough. The deciding constraint is the startup
rule: these values must be readable before `runApp`, and the database must not be
opened before the first frame. `SharedPreferencesWithCache` was considered and
rejected as the primary API because its cache goes stale when a background
isolate (the notification plugin) writes; the repository keeps its own cache and
writes through `SharedPreferencesAsync`, which always reads the platform truth.

### Reminders: local notifications

| Candidate | Version checked | Facts |
|---|---|---|
| `flutter_local_notifications` (dexterx.dev, verified) | 23.0.4 newest, **22.3.3 chosen** | 23.0.4 requires `compileSdk 37`; only platform 36 is installed and `platforms;android-37` is not published in the SDK repository, so the app cannot build against 37 without an SDK the toolchain does not have. 22.3.3 (published about five weeks before this check) requires `compileSdk 36`, `minSdk 24`, Dart `^3.10.0`, Flutter `>=3.38.1` — all satisfied. Both require `coreLibraryDesugaring` with `desugar_jdk_libs 2.1.4`. Android plugin is Kotlin/Java only — **ships no `.so`**, so it adds no native library and no new 16 KB page risk. `zonedSchedule` for wall-clock times, `AndroidScheduleMode.inexactAllowWhileIdle` for permission-free scheduling, `requestNotificationsPermission()` for Android 13+, and tap callbacks for cold and warm start. The plugin declares `POST_NOTIFICATIONS` and `VIBRATE`; the boot receiver is declared by the app.
| `awesome_notifications` (carda.me, verified) | 0.12.1, published about three months before this check | Min Dart 2.19. Rich notification layouts, buttons and media — none of which a follow-up reminder needs, and a larger permission and lifecycle surface to test. |
| thin platform channel | — | Would mean owning Kotlin alarm scheduling, a `BOOT_COMPLETED` receiver, the Android 13 permission flow and tap routing ourselves. |

**Choice: `flutter_local_notifications` 22.3.3**, with `timezone` 0.11.2 (the
plugin's scheduling API takes a `TZDateTime`) and `flutter_timezone` 5.1.1 to
read the device's IANA zone (`tz.local` defaults to UTC, which would fire a
reminder at the wrong wall-clock time).

Consequences recorded here because they change the Android build:

- `minSdk` is now **24** (was Flutter's default, below the plugin's floor). This
  drops Android 5.x/6.0 devices; Android 7.0+ is the supported range for C2.
- Core library desugaring is enabled (`desugar_jdk_libs:2.1.4`), required by the
  plugin for `java.time` below API 26.
- No `SCHEDULE_EXACT_ALARM` and no `USE_EXACT_ALARM`: reminders are inexact and
  may arrive a few minutes after the chosen time. `POST_NOTIFICATIONS` is the
  only notification permission declared.
- `kotlin.incremental=false` in `android/gradle.properties`: Kotlin 2.x on this
  Windows toolchain fails to close the incremental caches of plugin modules
  (`shared_preferences_android`, `flutter_timezone`,
  `flutter_local_notifications`), which fails the build before any app code
  runs. Full recompiles are slower but deterministic.
