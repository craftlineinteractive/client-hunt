# D1 — City pack schema, size and delivery

Engineering research, **not legal advice**. Live facts below were read on
**2026-12-08** with their URLs; anything not confirmed is marked UNVERIFIED.

## 1. Verified SQLite capabilities

The app uses `sqlite3 ^3.5.2` (with `drift`). Rather than assume what that build
contains, `tools/pack_research/fts_check.dart` opens the same library the app
links and asks:

```
sqlite version: 3.53.4
FTS5: available
R*Tree: available
JSON1: available
compile options mentioning FTS5/RTREE: ENABLE_FTS5, ENABLE_RTREE
```

`package:sqlite3` ships a bundled SQLite compiled with `SQLITE_ENABLE_FTS5` and
`SQLITE_ENABLE_RTREE`
(https://pub.dev/documentation/sqlite3/latest/topics/hook-topic.html, read
2026-12-08), so both are guaranteed rather than incidental. **FTS5 and R\*Tree
are confirmed, not UNVERIFIED.**

## 2. Proposed pack schema

One SQLite file per city. Read-only at runtime; the app opens it with
`sqlite3.open(path)` alongside its existing Drift database.

```sql
CREATE TABLE places (
  id             TEXT PRIMARY KEY,   -- Overture feature id
  niche          TEXT NOT NULL,      -- the app's canonical NicheCatalog name
  name           TEXT NOT NULL,
  name_fold      TEXT NOT NULL,      -- foldText(name)
  search_text    TEXT NOT NULL,      -- foldText(name + basic_category + locality + address)
  basic_category TEXT,
  taxonomy       TEXT,               -- hierarchy joined with ' > '
  address        TEXT, locality TEXT, postcode TEXT,
  lat REAL, lon REAL,
  phone TEXT, phone_digits TEXT,     -- digits only, last 10
  email TEXT,
  website TEXT, website_domain TEXT,
  socials TEXT,                      -- JSON array
  confidence REAL,
  operating_status TEXT,
  source_dataset TEXT, source_license TEXT
);

CREATE VIRTUAL TABLE places_fts USING fts5(
  name_fold, search_text, content='places', content_rowid='rowid');

CREATE VIRTUAL TABLE places_rtree USING rtree(
  id, min_lat, max_lat, min_lon, max_lon);

CREATE INDEX idx_places_niche   ON places(niche);
CREATE INDEX idx_places_phone   ON places(phone_digits);
CREATE INDEX idx_places_domain  ON places(website_domain);

CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);
```

**Normalised columns match the app's existing helper.** `name_fold` and
`search_text` are built with the same rule as `SavedQueryEngine.foldText`
(lower-cased, Latin diacritics folded), so `LIKE`/FTS results and the app's
in-memory matching agree. The prototype folds in Python; **D2's builder must
call the Dart `foldText` itself** (or ship a golden-list test comparing both), or
the two will drift apart for non-Latin input.

`source_dataset` and `source_license` are per record because the licence really
does differ per record — see §5.3.

### Search approach

Three composable predicates, all index-backed:

1. **Category** — `niche = ?` (the mapped Overture predicate is applied at build
   time, so the device never needs the taxonomy).
2. **Text** — `places_fts MATCH ?`, prefix-matched on the folded query.
3. **Area** — `places_rtree` window, then exact haversine radius in Dart for the
   "within N km" slider; an R\*Tree bounding box alone cannot express a circle.

### Pack metadata

`meta` carries: `release_id`, `schema_version`, `city`, `bbox`, `niches`,
`built_by`, `built_at`, `attribution`, `source_datasets`, `source_licenses`
(JSON). This is what lets the app render attribution and answer "how old is my
data" without any network call.

## 3. Prototype: one real Ahmedabad pack

Built by `tools/pack_research/build_pack.py` (12 niches, non-closed places only).

| Measure | Value |
| --- | --- |
| Rows | 16,125 |
| SQLite file | 12,431,360 B (12.4 MB) |
| gzip -9 | 4,037,646 B (4.0 MB) |
| zstd | **not available** on this machine (`zstd` not installed); not measured |
| Bytes per place, raw | 770.9 |
| Bytes per place, gzip | 250.4 |
| Places in the box | 89,412 |
| Niche share of places | 18.03 % |

Smoke-tested against the built file: `places_fts MATCH 'dent*'` returns 912 rows,
an R\*Tree window returns 5,982 rows, and `EXPLAIN QUERY PLAN` shows the FTS5 and
R\*Tree virtual tables are used rather than a full scan.

## 4. Projected sizes

Extrapolated from the measured prototype (18.03 % of places are in the 12
niches, 250.4 gzip bytes per place).

| City | places | ~niche rows | gzip MB | raw MB |
| --- | --- | --- | --- | --- |
| ahmedabad | 89,412 | 16,125 | 4.0 | 12.4 |
| mumbai | 218,132 | 39,339 | 9.9 | 30.3 |
| delhi | 311,646 | 56,204 | 14.1 | 43.3 |
| bengaluru | 206,173 | 37,182 | 9.3 | 28.7 |
| pune | 114,742 | 20,693 | 5.2 | 16.0 |
| surat | 54,467 | 9,823 | 2.5 | 7.6 |
| vadodara | 28,886 | 5,209 | 1.3 | 4.0 |
| rajkot | 21,553 | 3,887 | 1.0 | 3.0 |
| jaipur | 65,626 | 11,835 | 3.0 | 9.1 |
| hyderabad | 152,231 | 27,454 | 6.9 | 21.2 |
| **10 metros, 12 niches** | 1,262,868 | **227,751** | **57.0** | **175.6** |
| **10 metros, all categories** | 1,262,868 | 1,262,868 | **316.2** | **973.6** |

Two conclusions:

- **A 12-niche pack for all ten metros is 57 MB gzipped.** That is small enough
  to bundle. Curation is worth ~5.5× against shipping everything.
- **An all-category pack is 316 MB gzipped**, which cannot be bundled
  comfortably and is where Play Asset Delivery or a download becomes necessary.

Projections assume niche density and per-place byte cost stay constant across
cities; tier-2 cities have thinner contact data, so real packs there will be
slightly smaller per row, not larger.

## 5. Delivery options

### 5.1 Live facts

**Google Play size limits** (read 2026-12-08,
https://support.google.com/googleplay/android-developer/answer/9859372):

| Component | Limit |
| --- | --- |
| Base module | 500 MB |
| Individual feature module | 500 MB |
| Individual asset pack | 1.5 GB |
| All modules + install-time asset packs, cumulative | 4 GB |
| On-demand + fast-follow asset packs, cumulative | 30 GB |
| Max asset packs per bundle | 100 |
| Total compressed download size | 34 GB |

All limits are on **compressed download size** as Play computes it. Two softer
rules matter more in practice: an app above 200 MB shows a non-blocking "large
download on mobile data" dialog, and an app above 1 GB must target API 21+.
Older documentation still quotes a 200 MB base-module cap; that is out of date
and the Play Console page above is the current source.

**Play Asset Delivery** (read 2026-12-08,
https://developer.android.com/guide/app-bundle/asset-delivery): install-time
packs ship as split APKs with the install; fast-follow packs download
automatically after install without the app opening; on-demand packs download
while the app runs. Fast-follow and on-demand packs are served as **archive
files** and expanded into internal storage, so the app must query their location
through the Play Asset Delivery library and must not assume a path — the library
may move or delete them, and the files must be treated as read-only because
patches depend on their integrity.

**Static hosting free tiers** (all read 2026-12-08):

| Host | Free allowance | Max single file | Notes |
| --- | --- | --- | --- |
| Cloudflare R2 (https://developers.cloudflare.com/r2/pricing) | 10 GB-month storage, 1M Class A, 10M Class B ops/month; **egress free** | none stated | $0.015/GB-month beyond 10 GB; free tier is Standard class only |
| Firebase Hosting (https://firebase.google.com/docs/hosting/usage-quotas-pricing, https://firebase.google.com/pricing) | 10 GB storage; transfer **360 MB/day** per the pricing page vs **10 GB/month** per the Hosting docs — the two pages disagree | 2 GB | On Spark, exceeding transfer disables the site until the next month |
| GitHub Releases (https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases) | 1,000 assets per release, each under 2 GiB; **no total size or bandwidth limit** | 2 GiB | Not a CDN contract; intended for release binaries |

### 5.2 Comparison

| Option | Fits launch need | Cost | Privacy / Play impact | Update story |
| --- | --- | --- | --- | --- |
| **Bundle in the app** | 57 MB for 10 metros — yes | ₹0 | No new network calls, no Data safety change | New app release per pack update; Play handles delivery |
| **Play Asset Delivery** | Yes, up to 1.5 GB/pack | ₹0 | No third-party network call; still a Play delivery | Asset packs update with the app release; on-demand packs fetch without a full update |
| **R2 download** | Yes | ₹0 up to 10 GB stored / 10M reads; egress free | App contacts a host you operate → must be declared in Data safety and the privacy policy; needs hash verification | Instant, no store review |
| **Firebase Hosting** | Yes, but 360 MB/day is ~6 downloads/day of a 57 MB pack | ₹0 then $0.15/GB | Same as R2; vendor is Google | Instant |
| **GitHub Releases** | Technically yes | ₹0 | Same as R2; and GitHub's terms are for releases, not a distribution CDN for an app's data | Instant |

**Flutter support for Play Asset Delivery is the weak spot.** There is no
established package: `store_asset_packs` 1.0.0 is 9 days old with 1 like and an
unverified uploader; `asset_delivery` 1.1.0 dates from Feb 2025 and its README
says to install from git; `freight` is early-development and its README states
Android has not been run against Play services (all read 2026-12-08 on pub.dev).
Choosing Asset Delivery means writing the Gradle asset-pack modules and a
method-channel wrapper, or taking a dependency on a very young package.

### 5.3 Recommendation

**Bundle the ten-metro, 12-niche pack (57 MB gzipped) in the app bundle for
launch.** Reasons:

1. It is 11 % of the 500 MB base-module limit and 28 % of the 200 MB warning
   line, so no size mechanism is needed at all.
2. It keeps D0's promise of **no backend and no network at search time**, so the
   Play Data safety form does not have to declare a data-collection endpoint and
   the privacy story stays "everything stays on the device".
3. It removes the whole update/integrity/rollback problem for v1: Play signs and
   delivers it, and a pack update rides a normal app release.
4. It avoids depending on an immature Flutter Asset Delivery package before the
   engine exists.

Revisit Play Asset Delivery only when an all-category pack (316 MB) or
city-packs-beyond-ten becomes a requirement. If a network download is ever
needed, **R2 is the better host** than Firebase (free egress, no daily transfer
cliff) or GitHub Releases (no contract for app data); it needs a SHA-256 in the
app config, a verified atomic swap of the old pack, and a Data safety + privacy
policy update.

## 6. Build pipeline

- **Who:** the developer (or CI) runs `tools/pack_research/build_pack.py`, one
  invocation per city. It is a developer tool; nothing in it ships.
- **How often:** monthly, matching Overture's monthly releases. Overture keeps
  the public Parquet for ~60 days (D0), so the release id must be pinned and the
  bytes cached or the pack rebuilt from an identical release id, never "whatever
  the glob returns today".
- **Reproducibility:** the release id, the box, the niche predicates and the
  row ordering are all fixed inputs; the builder sorts deterministically before
  insert and records `built_at`, `release_id` and a per-file hash in `meta`, so
  two builds from the same release can be diffed.
- **Versioning:** pack version = `<release_id>`; the app stores the pack version
  it has and shows it in About, so a stale pack is visible rather than silent.
- **Attribution travel:** `meta.attribution`, `meta.source_datasets` and
  `meta.source_licenses` plus the per-row `source_dataset`/`source_license`
  columns mean the obligation is carried by the data itself, and an About/Licences
  screen can render it from the pack. CDLA-Permissive-2.0 and the Apache-2.0
  NOTICE obligations for the Foursquare records are for the lawyer to confirm;
  see `LAWYER_BRIEF.md`.

## 7. Risks

- **Licence mixing per record.** Three licence strings (CDLA, Apache-2.0, CC0) in
  one table. Attribution must be per dataset, not per pack.
- **No freshness signal.** `operating_status` is 99.78 % NULL for India, so a
  pack cannot be filtered to "open" places and the UI must not imply freshness.
- **Projection uncertainty.** The 10-metro figures extrapolate from one city;
  treat 57 MB / 316 MB as ±20 %.
- **zstd unmeasured.** gzip is the only compression figure here; Android's asset
  pipeline may compress differently again.
