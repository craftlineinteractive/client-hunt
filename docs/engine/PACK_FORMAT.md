# Pack format specification (v1)

**`pack_format_version = 1`.** Engineering research, **not legal advice**.

This is the contract between the builder (`tools/pack_builder/`), the installer
and reader (`lib/data/packs/`) and, later, the D3 engine. A change to anything
marked **normative** needs a format version bump (§8).

---

## 1. Files and layout

| Artefact | Path | Committed? |
| --- | --- | --- |
| One pack per city | `assets/packs/pack_<cityid>.db.gz` | **no** (gitignored) |
| Manifest for all packs | `assets/packs/manifest.json` | **yes** |
| Fixture pack (fictional) | `test/fixtures/packs/pack_fixture_<cityid>.db.gz` | **yes**, < 300 KB |
| Installed (unpacked) pack | `<app support dir>/packs/pack_<cityid>.db` | runtime only |

`<cityid>` is a lowercase ASCII slug matching `[a-z][a-z0-9]{1,23}`:
`ahmedabad`, `mumbai`, `delhi`, `bengaluru`, `pune`, `surat`, `vadodara`,
`rajkot`, `jaipur`, `hyderabad`, `chennai`.

**The asset is gzip.** The installed file is the raw SQLite database. The
installer unpacks, verifies and renames (§7 of `PACK_BUDGET.md` and the
installer below); the app never opens the `.gz` directly.

**NORMATIVE:** a pack is read-only at runtime. The reader opens it with SQLite's
read-only flag and additionally sets `PRAGMA query_only = 1`. Writes must be
impossible, not merely avoided.

---

## 2. Tables

### 2.1 `places`

| Column | Type | Notes |
| --- | --- | --- |
| `id` | INTEGER PRIMARY KEY | Stable within a pack; deterministic (row order is sorted before insert) |
| `overture_id` | TEXT | The Overture feature id, for provenance |
| `name` | TEXT NOT NULL | As published |
| `name_fold` | TEXT NOT NULL | `foldText(name)` — §6 |
| `search_text` | TEXT NOT NULL | `foldText(name + ' ' + taxonomy_primary + ' ' + locality + ' ' + street)` — §6 |
| `niche_id` | INTEGER NOT NULL | 1–N, §3 |
| `taxonomy_primary` | TEXT | Overture `taxonomy.primary` |
| `street` | TEXT | `addresses[0].freeform` |
| `area` | TEXT | Reserved; empty in v1 |
| `locality` | TEXT | `addresses[0].locality` |
| `region` | TEXT | `addresses[0].region` |
| `postcode` | TEXT | `addresses[0].postcode` |
| `country` | TEXT | `addresses[0].country`, `IN` for launch packs |
| `lat` | REAL NOT NULL | Point latitude |
| `lon` | REAL NOT NULL | Point longitude |
| `confidence` | REAL | Overture existence confidence, 0–1, may be NULL |
| `operating_status` | TEXT | Overture value; **usually NULL for India** |
| `source_dataset` | TEXT NOT NULL | The Overture `sources[0].dataset` |
| `source_license` | TEXT NOT NULL | The Overture `sources[0].license` |

Empty strings are stored as `''`, never `NULL`, except `confidence` and
`operating_status`, where `NULL` carries meaning ("unknown").

### 2.2 `contacts`

A place has zero or more contacts. Ordering is significant and stable.

| Column | Type | Notes |
| --- | --- | --- |
| `place_id` | INTEGER NOT NULL | → `places.id` |
| `kind` | TEXT NOT NULL | `'phone'` or `'email'` |
| `value` | TEXT NOT NULL | **phone:** E.164 (`+919876543210`). **email:** lowercased address |
| `e164` | TEXT | Phone only; equals `value`, kept for a typed column |
| `phone_kind` | TEXT | Phone only: `mobile`, `landline`, `tollfree`, `other` |
| `email_class` | TEXT | Email only: `role`, `freemail`, `owndomain`, `other` |
| `email_domain_matches_website` | INTEGER | Email only: `1` when the address's domain equals the place's own-domain website domain, else `0` |
| `position` | INTEGER NOT NULL | 0-based order as found |

**NORMATIVE — unparseable phones are dropped.** A number that does not validate
as an Indian (or otherwise E.164-parseable) number is **not stored at all**. The
builder normalises; the reader never sees garbage. E.164 and `phone_kind` are
produced by the builder, so D6's validation is display-level, not a repair pass.

**NORMATIVE — free-mail emails are kept**, but always carry `email_class`, so a
later business-domain-only filter needs no re-derivation.

### 2.3 `links`

| Column | Type | Notes |
| --- | --- | --- |
| `place_id` | INTEGER NOT NULL | → `places.id` |
| `kind` | TEXT NOT NULL | `'website'` or `'social'` |
| `url` | TEXT NOT NULL | Absolute URL as published |
| `class` | TEXT NOT NULL | `own`, `social`, `directory`, `other` |
| `registrable_domain` | TEXT | e.g. `example.com`, `example.co.in` |
| `position` | INTEGER NOT NULL | 0-based |

**NORMATIVE — only an own-domain website is "the place's website".** `places` has
no website column on purpose: the website is a `links` row with
`kind='website' AND class='own'`. Everything else is a link with its class.

**NORMATIVE — `class='social'` and `class='directory'` links must never be
crawled.** They are stored to be *displayed as a link*, never fetched. A social
page or an aggregator listing is not the business's own site, and D4's crawler
must filter on `class='own'` only. This rule is enforced in the builder (only
own-domain URLs can become `kind='website'`) and must be enforced again in D4.

**The "no website" filter** is therefore: a place with **no row in `links` where
`kind='website' AND class='own'`**. D1 measured that ~64 % of listings are in
this state, which is why it is the Pro differentiator.

### 2.4 `niches`

| Column | Type | Notes |
| --- | --- | --- |
| `niche_id` | INTEGER PRIMARY KEY | 1–N |
| `name` | TEXT NOT NULL | The app's canonical `NicheCatalog.name` |
| `name_fold` | TEXT NOT NULL | `foldText(name)` |

### 2.5 `meta`

Key/value pairs, all `TEXT`.

| Key | Example | Meaning |
| --- | --- | --- |
| `pack_format_version` | `1` | §8 |
| `city_id` | `ahmedabad` | Matches the filename |
| `city_name` | `Ahmedabad` | Display |
| `overture_release_id` | `2026-11-18.0` | Pinned release |
| `build_date` | `2026-12-08T00:00:00Z` | UTC, fixed for reproducibility |
| `builder_version` | `1.0.0` | `tools/pack_builder/VERSION` |
| `bbox` | `72.45,22.90,72.68,23.13` | lon_min,lat_min,lon_max,lat_max |
| `license_notices` | JSON array | Per-licence notice text, §5 |
| `attribution_text` | `…` | The exact string the app must show |
| `source_datasets` | JSON array | e.g. `["Overture","meta","Foursquare"]` |
| `row_count_places` | `16125` | |
| `row_count_contacts` | `…` | |
| `row_count_links` | `…` | |
| `niche_ids` | `1,2,3` | Which niches this pack covers |

### 2.6 Search indexes

The schema above is variant-independent. The **search index objects** are chosen
by the measurements in [`PACK_BUDGET.md`](PACK_BUDGET.md):

- **Variant A:** `places_fts` (FTS5 over `name_fold`, `search_text`) + `places_rtree`
  (R\*Tree over `lat`/`lon`).
- **Variant B:** FTS5 replaced by an indexed `name_fold` plus a `place_tokens`
  table (`token`, `place_id`) for token matching.
- **Variant C:** R\*Tree replaced by ordinary indexes on `lat` and `lon`.
- **Variant D:** B + C, plus trimmed columns.

Whichever variant ships, `PRAGMA user_version` holds `pack_format_version`, and
the reader requires only the **tables** in §2.1–2.5; it must not assume a
particular index exists.

---

## 3. Niche ids (normative)

Ids are stable for the life of format v1. Adding a niche appends; it never
renumbers.

| id | Niche | id | Niche |
| --- | --- | --- | --- |
| 1 | Dentists | 7 | Lawyers |
| 2 | Cafes | 8 | Clinics |
| 3 | Gyms | 9 | Hotels |
| 4 | Salons | 10 | Schools |
| 5 | Restaurants | 11 | Coaching Centers |
| 6 | Real Estate Agents | 12 | Interior Designers |

Ids 13+ are reserved for the extended niche set in `PACK_BUDGET.md` §5.

---

## 4. Per-record licensing and attribution

This is **not** a lawyered opinion; the obligations are with the lawyer
(`LAWYER_BRIEF.md`). The format's job is to make the facts travel.

**NORMATIVE:** every `places` row carries `source_dataset` and `source_license`.
Three licence strings occur in the measured data:

| Dataset(s) | Licence string | What the app must show |
| --- | --- | --- |
| Overture (its own conflated records), meta, Microsoft, DAC, Uberall, PinMeTo, OpenTravel, Overture-signals | `CDLA-Permissive-2.0` | "Contains data from Overture Maps Foundation, licensed under CDLA-Permissive-2.0." plus the Overture attribution line |
| Foursquare | `Apache-2.0` | "Contains data from Foursquare, licensed under the Apache License 2.0." plus the NOTICE text carried in `meta.license_notices` |
| AllThePlaces | `CC0-1.0` | No condition; credit is optional and should be included for honesty |

`meta.attribution_text` is the single string the app renders; `meta.license_notices`
is a JSON array of `{dataset, license, notice}` so an attribution screen can list
them per licence rather than per pack. A pack that contains Foursquare records
**must** carry the Apache-2.0 NOTICE text; the builder refuses to write a pack
whose datasets have no notice registered.

---

## 5. Text folding contract (normative)

`name_fold` and `search_text` **must equal** the app's
`SavedQueryEngine.foldText` output, applied to the same inputs. The app's
existing `search_text`/`name_fold` columns in SQLite already depend on this
parity, so the pack inherits the same rule rather than inventing one.

### 5.1 The contract file

`tools/pack_builder/testdata/fold_cases.json` holds **1,069** `(input, expected)`
pairs. Expected values are **produced from the Dart function**, never written by
hand: `tools/pack_builder/gen_fold_cases_test.dart` calls
`SavedQueryEngine.foldText` and writes the JSON.

Coverage: empty and whitespace-only; plain case; the Latin diacritics the catalog
uses (`Café`, `Müller`, `Škoda`, `Žižek`, `Ångström`, `Ærø`, `Œuvre`, `Ñandú`,
`Łódź`, `Dvořák`, `İstanbul`); punctuation the app keeps (`&`, `'`, `-`, `.`, `_`,
`/`, `\`, quotes, `#`, `@`); digits and alphanumerics (`24x7`, `A1 Plumbers`);
whitespace shapes (leading, trailing, tabs, newlines, runs); very long strings
(360 and 520 characters); emoji and symbols; currency; and the separator
characters `|`, `—`, `–`.

### 5.2 What the Dart function actually does

Observed from the generated file:

- **Case folds, Latin diacritics fold correctly:** `Café → cafe`, `CAFÉ → cafe`,
  `Müller → muller`, `Łódź → lodz`, `İstanbul → istanbul`, `Dvořák → dvorak`.
- **Whitespace is preserved, not trimmed:** `'  Cafe  ' → '  cafe  '`.
  The builder must therefore **not trim** before folding, and must build
  `search_text` from already-normalised parts so double spaces do not appear.
- **Punctuation is preserved:** `"O'Neil's" → "o'neil's"`, `'Café & Co.' → 'café & co.'`.
- **Emoji and symbols pass through:** `'Café ☕' → 'cafe ☕'`.

### 5.3 Scripts it cannot fold — recorded, not changed

The function **does not transliterate** non-Latin scripts. Verified expectations,
generated from the function itself:

| Input | Expected (from the Dart function) |
| --- | --- |
| `अहमदाबाद` (Devanagari) | `अहमदाबाद` — unchanged |
| `अहमदाबाद डेंटिस्ट` | `अहमदाबाद डेंटिस्ट` — unchanged |
| `અમદાવાદ` (Gujarati) | `અમદાવાદ` — unchanged |
| `தமிழ்` / `சென்னை` (Tamil) | unchanged |
| `বাংলা` (Bengali) | unchanged |

So an Indian-language business name is only findable by a query in the **same
script** — searching `ahmedabad` will not match `अहमदाबाद`. That is a real
limitation for an India-first product and it is **recorded here rather than
fixed**, because the folding rule is shared with the existing saved-lead search
and silently changing it would break that parity. A later prompt may add a
transliteration layer as a *separate, additive* column; that is not v1.

### 5.4 The two guards

1. **Dart** (`test/packs/fold_contract_test.dart`): reads the JSON and asserts
   `foldText(input) == expected` for every pair. This fails the moment someone
   changes the folding rule, forcing a deliberate JSON regeneration.
2. **Python** (`tools/pack_builder/tests/test_fold.py`): asserts the builder's
   `fold()` matches the same JSON for every pair. This fails if the builder drifts
   from the app.

Both read the same committed file, so there is one source of truth.

---

## 6. Manifest

```json
{
  "pack_format_version": 1,
  "overture_release_id": "2026-11-18.0",
  "build_date": "2026-12-08T00:00:00Z",
  "builder_version": "1.0.0",
  "attribution_text": "…",
  "license_notices": [{"dataset": "Foursquare", "license": "Apache-2.0", "notice": "…"}],
  "cities": [
    {
      "city_id": "ahmedabad",
      "city_name": "Ahmedabad",
      "asset": "pack_ahmedabad.db.gz",
      "sha256_gz": "…",
      "sha256_db": "…",
      "bytes_gz": 4037646,
      "bytes_db": 12431360,
      "row_count_places": 16125,
      "niche_ids": [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
    }
  ]
}
```

**NORMATIVE:** the installer verifies `sha256_db` after unpacking, and refuses a
file whose size differs from `bytes_db`. `sha256_gz` lets a preflight check the
committed asset without unpacking it.

---

## 7. Versioning rules

- **The reader reads `meta.pack_format_version` (and `PRAGMA user_version`) and
  the manifest's `pack_format_version`.** If they disagree, or either is newer
  than the reader supports, the reader returns a typed
  `PackUnsupportedVersion` error. **It never crashes, never guesses, and never
  partially opens.**
- A pack with a missing required table is `PackCorrupt`. A pack whose hash does
  not match is `PackCorrupt` too, and the installer reinstalls it.
- **Introducing a new version:** bump `pack_format_version`, keep the previous
  builder able to write `N-1` for one release, and add the reader branch before
  any `N` pack ships. Because packs are bundled, the app and its packs always
  ship together — a version mismatch can only come from a corrupted or
  hand-swapped file, which is exactly the case the typed error covers.
- **Additive changes** that older readers can ignore (a new column, a new niche
  id) still require a version bump, because the reader checks required tables
  explicitly rather than a schema hash.

---

## 8. Why one file per city

A single national pack would be ~176 MB unpacked for 12 niches and would force the
whole country onto every device. One file per city means: install on first use,
delete to reclaim space, and per-city hashes so a corrupted pack costs one city,
not everything. The manifest is the only global file and it is a few kilobytes.
