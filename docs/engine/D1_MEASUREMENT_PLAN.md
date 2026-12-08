# D1 — Overture Places measurement plan (fixed before measuring)

**Status.** This document was written and committed **before any measurement
query was run against Overture data**. Its thresholds and definitions are the
pre-registration for the go/no-go gate: they are fixed so the verdict cannot be
rationalised after seeing the numbers. Any later change is a new commit with a
stated reason, and the original text stays in the history.

**Scope.** Research only. No app code, no `lib/`, no `pubspec.yaml`, no assets.
This is engineering research, **not legal advice**.

**Release under test.** `2026-11-18.0`, schema `2.0.0`, 90,295,748 places,
12.05 GB, 16 Parquet files (read 2026-12-08 from
`https://stac.overturemaps.org/catalog.json` and the S3 listing).

---

## 1. Live schema (discovery, no rows read)

The schema changed in the September 2026 release: `categories` was removed and
replaced by `taxonomy` + `basic_category`. Everything below is the **live**
`DESCRIBE` of `read_parquet(...)` for release `2026-11-18.0`, not the older
schema assumed in D0.

```
id               VARCHAR
geometry         GEOMETRY('OGC:CRS84')
confidence       DOUBLE
websites         VARCHAR[]
emails           VARCHAR[]
socials          VARCHAR[]
phones           VARCHAR[]
brand            STRUCT(wikidata VARCHAR,
                        "names" STRUCT("primary" VARCHAR,
                                       common MAP(VARCHAR, VARCHAR),
                                       rules STRUCT(variant VARCHAR,
                                                     "language" VARCHAR,
                                                     perspectives STRUCT("mode" VARCHAR, countries VARCHAR[]),
                                                     "value" VARCHAR,
                                                     "between" DOUBLE[],
                                                     side VARCHAR)[]))
addresses        STRUCT(freeform VARCHAR, locality VARCHAR, postcode VARCHAR,
                        region VARCHAR, country VARCHAR)[]
names            STRUCT("primary" VARCHAR, common MAP(VARCHAR, VARCHAR), rules STRUCT(...)[])
sources          STRUCT(property VARCHAR, dataset VARCHAR, license VARCHAR,
                        record_id VARCHAR, update_time VARCHAR, confidence DOUBLE,
                        "between" DOUBLE[], provider VARCHAR, "resource" VARCHAR,
                        "version" VARCHAR)[]
operating_status VARCHAR
basic_category   VARCHAR
taxonomy         STRUCT("primary" VARCHAR, hierarchy VARCHAR[], alternates VARCHAR[])
version          INTEGER
bbox             STRUCT(xmin DOUBLE, xmax DOUBLE, ymin DOUBLE, ymax DOUBLE)
theme            VARCHAR
type             VARCHAR
```

Facts that matter for the engine:

- **`bbox`** is a real struct with per-child Parquet statistics, so a bbox
  predicate prunes row groups. There is **no spatial partitioning** (files are
  Hive-partitioned on `theme`/`type` only), so pruning depends entirely on
  row-group statistics and on how spatially clustered the rows inside a file are.
- **`phones` / `emails` / `websites`** are `VARCHAR[]`, so "has a phone" is
  `len(phones) > 0`. `NULL` and empty list both mean absent.
- **`confidence`** is `DOUBLE` or `NULL`; the documentation states a
  `permanently_closed` place always carries `confidence` 0.
- **`operating_status`** documented values (read 2026-12-08): `open`,
  `temporarily_closed`, `permanently_closed`. `NULL` is possible and is counted
  as unknown.
- **`sources[]`** carries `dataset` and `license` **per record**, which is how
  per-record attribution travels into a pack.
- **`taxonomy.hierarchy`** is ordered most-general to most-specific and
  `taxonomy.primary` always equals the last element; `basic_category` is one of
  298 basic labels.

---

## 2. Cities and bounding boxes

Ten cities. The box is `(lon_min, lat_min, lon_max, lat_max)` on OGC:CRS84
(WGS84 degrees). **A box includes the surrounding area** — municipal boundaries
are not used, so a cell can include adjoining towns, industrial estates and
rural fringe. This inflates some counts and is the main known limitation of
every number in D1.

| City | lon_min | lat_min | lon_max | lat_max | Reasoning |
| --- | --- | --- | --- | --- | --- |
| Ahmedabad | 72.45 | 22.90 | 72.68 | 23.13 | **Exactly D0's OSM box**, unchanged, so the Overture and OSM numbers are directly comparable |
| Mumbai | 72.77 | 18.89 | 73.02 | 19.27 | Island city plus the contiguous western/eastern suburbs, Thane and the northern edge of Navi Mumbai; the tightest box that still contains the built-up agglomeration |
| Delhi (NCT) | 76.84 | 28.40 | 77.35 | 28.88 | Approximates the National Capital Territory, which is itself close to a rectangle; includes the trans-Yamuna edge and the airport corridor |
| Bengaluru | 77.45 | 12.83 | 77.75 | 13.14 | Covers the BBMP area plus Whitefield, Electronic City and the northern tech corridor |
| Pune | 73.73 | 18.42 | 73.98 | 18.65 | Old city plus Pimpri-Chinchwad and Hinjawadi; PMC+PCMC built-up area |
| Surat | 72.72 | 21.08 | 72.95 | 21.28 | City plus the industrial estates to the north-east, which contain many of the businesses |
| Vadodara | 73.10 | 22.25 | 73.28 | 22.38 | City plus the Makarpura and Gorwa industrial belts |
| Rajkot | 70.72 | 22.22 | 70.88 | 22.38 | City plus the ring-road industrial area; a mid-size tier-2 market |
| Jaipur | 75.70 | 26.82 | 75.92 | 27.02 | Wall city plus the newer southern and western extensions and the Sitapura belt |
| Hyderabad | 78.30 | 17.25 | 78.60 | 17.55 | Twin cities plus Gachibowli/HITEC City and the airport road |

Boxes are the planner's rectangles, sized from the city's generally accepted
centre and the extent of its contiguous built-up area, deliberately generous
because Overture place density in India is expected to fall off sharply toward
rural edges. They are **not** sourced from an official boundary dataset.
Ahmedabad is the only box with an external source (D0's OSM test).

---

## 3. Niches and the mapping to the Overture taxonomy

Twelve niches: the three D0 niches for comparability, plus nine from the app's
`NicheCatalog`. Mapping uses **`basic_category`** where the basic label is
already the right granularity, and `list_contains(taxonomy.hierarchy, ...)` where
the right granularity is a subtree. Predicates are fixed here, before counting.

| # | App niche (`NicheCatalog.name`) | Overture predicate | Note |
| --- | --- | --- | --- |
| 1 | Dentists | `basic_category = 'dental_clinic'` | Includes `general_/cosmetic_/pediatric_dentistry`; excludes `dentistry_school` |
| 2 | Cafes | `basic_category = 'cafe'` | Excludes `cafeteria` (basic `restaurant`) and `vr_cafe` |
| 3 | Gyms | `basic_category IN ('gym','fitness_studio')` | Narrower than "all fitness facilities"; `gym` is the closest analogue of OSM's `leisure=fitness_centre` |
| 4 | Salons | `basic_category = 'personal_or_beauty_service'` | Whole beauty subtree: hair, beauty, barber, nails, threading, spa-adjacent skin services |
| 5 | Restaurants | `basic_category = 'restaurant'` | Excludes `fast_food_restaurant`, `casual_eatery` |
| 6 | Real Estate Agents | `basic_category = 'real_estate_service'` | Includes agents, builders, property management, commercial |
| 7 | Lawyers | `basic_category = 'attorney_or_law_firm'` | Legal subtree |
| 8 | Clinics | `basic_category IN ('primary_care_or_general_clinic','pediatric_clinic','vision_or_eye_care_clinic','urgent_care_clinic','walk_in_clinic','behavioral_or_mental_health_clinic')` | Excludes `dental_clinic` (niche 1) and hospital subcategories |
| 9 | Hotels | `basic_category = 'hotel'` | Excludes `hotel_bar`, guest houses, lodges |
| 10 | Schools | `list_contains(taxonomy.hierarchy,'school')` | K-12 and specialty schools; colleges/universities are a different hierarchy |
| 11 | Coaching Centers | `basic_category IN ('tutoring_service','specialty_school')` | Tutoring + coaching institutes |
| 12 | Interior Designers | `list_contains(taxonomy.hierarchy,'interior_design')` | A single taxonomy branch |

**Niches with no sensible mapping:** none of the twelve is unmappable, but three
are weaker than the rest and are flagged in the results: *Gyms* (narrow basic
labels), *Interior Designers* (one category, low absolute counts expected) and
*Schools* (a whole subtree, so it is not a B2B niche of comparable meaning).
*CA and Accountants*, *Pharmacies*, *Car Dealers* and *Travel Agencies* are
mappable too but were not selected, so they stay untested at launch.

---

## 4. Definitions (fixed before measuring)

Every share below is computed **over non-closed places in the cell** unless
stated otherwise, and is reported to one decimal place.

- **A place counts** only if `operating_status IS DISTINCT FROM 'permanently_closed'
  AND operating_status IS DISTINCT FROM 'temporarily_closed'`. The distinct
  `operating_status` values seen are listed in the results; `NULL` is treated as
  "not closed" but its share is reported, because `NULL` may mean the provider
  never said.
- **Closed share** = share of all rows in the cell whose status is
  `permanently_closed` or `temporarily_closed` (both reported separately).
- **has_phone** = `len(phones) > 0` after dropping empty strings.
- **plausible India phone** = the first phone parses as a **valid** Indian
  number. Measurement uses Python `phonenumbers` 9.0.45 with region `IN` and
  `is_valid_number_after_normalisation`: strip non-digits, keep a leading `+`,
  and prefix `+91` when the bare national number is 10 digits starting 6–9.
  The app will **not** use this library (it is Python); prompt D5 must re-test
  the chosen Dart package against these same numbers.
- **phone type shares** from `phonenumbers.number_type`: `MOBILE`,
  `FIXED_LINE`, `FIXED_LINE_OR_MOBILE`, `TOLL_FREE`, `VOIP`, `OTHER`.
- **has_email** = `len(emails) > 0` after dropping empty strings.
- **email class**, for the first address: **role** if the local part is in
  `ROLE_EMAIL_PREFIXES`; **free-mail** if the domain is in `FREEMAIL_DOMAINS`;
  **own-domain** if the domain is neither free-mail nor a known non-personal
  host and the local part is not a role word (this is the "personal-looking but
  on the business domain" class); **other** otherwise.
- **has_website** = `len(websites) > 0` after dropping empty strings.
- **website class**, for the first URL's registrable domain: **own domain**
  (none of the lists below), **social platform** (`SOCIAL_DOMAINS`), **directory
  or aggregator** (`DIRECTORY_DOMAINS`), **other**. Registrable domain uses
  `domain_lists.MULTI_LABEL_SUFFIXES` so `x.co.in` is one domain.
  Only **own domain** sites are candidates for the enrichment crawl.
- **has_socials** = `len(socials) > 0` after dropping empty strings.
- **confidence** = percentiles (p10, p50, p90) of non-`NULL` `confidence` in the
  cell, plus the share at `>= 0.5`, `>= 0.7`, `>= 0.9`.
- **dataset mix** = counts by `sources[].dataset`, and the **distinct `license`
  strings** observed per dataset. A place can appear under more than one source;
  shares are over place-source pairs, labelled as such.
- **near-duplicate rate** = share of non-closed places that are either (a) in a
  group of two or more places whose name folds to the same normalised string
  **and** that lie within 100 m of another member, or (b) in a group sharing the
  same normalised phone digits. Normalisation folds case and accents, drops
  punctuation and collapses whitespace — the same rule as the app's
  `SavedQueryEngine.foldText` plus punctuation stripping. 100 m is haversine on
  the point geometry.

The domain and role lists live in `tools/pack_research/domain_lists.py`.

---

## 5. Thresholds (fixed before measuring)

Evaluated **per city × niche cell**, and the gate is read off **medians** taken
over the three largest launch metros — **Mumbai, Delhi, Bengaluru** — for the
three D0-comparable niches (**dentists, cafes, gyms**). "Dentist cells" in the
GO rule means the dentist cell in each of those three metros.

### GO

1. **Median places per dentist cell ≥ 30.**
   Rationale: the app pages 200 leads and a dentist search must feel populated in
   the smallest of the three metros, not just Ahmedabad; 30 is the point below
   which a city reads as "empty" in the result list.
2. **Median plausible-phone fill (non-closed places) ≥ 50 %.**
   Rationale: phone is the only contact channel that works without a crawl and is
   the primary reason a user opens a lead; below half, most cards are unusable.
3. **Median own-domain website fill ≥ 30 %.**
   Rationale: own-domain sites are the input to enrichment, so this doubles as
   the reachability ceiling for deep search; 30 % of a 30-place cell is ~9 sites.
4. **Closed share < 15 %.**
   Rationale: above that, a meaningful slice of results is dead businesses and
   the app's no-false-promise stance is broken.
5. **Near-duplicate rate < 10 %.**
   Rationale: duplicates are visible to the user as the same business twice and
   they waste the free-tier quota; 10 % is roughly the point where it reads as
   a bug rather than as noise.

### CONDITIONAL

- **plausible-phone fill 30 %–50 %**, **or own-domain website fill 15 %–30 %**.
  Proceed only with a written plan to merge a second source (Foursquare OS
  Places) and/or to position deep search as the Pro value; the report must state
  what that merge would require (schema join keys, licence obligations, pack
  size) before any engine code is written.

### NO-GO

- **plausible-phone fill < 30 %**, **or own-domain website fill < 15 %**, **or
  fewer than 15 places in the large-metro dentist cells**.
  Recommend Option B (hosted OSM with a thin backend, the D0 fallback) or another
  path, and stop before D2.

### Arithmetic

For each of the three metros and three niches: `fill = contacts / non_closed`,
`closed_share = closed / total_rows`, `dupe_rate = duplicated_non_closed /
non_closed`. The gate uses the **median of the three metro values** for
dentists, cafes and gyms — nine cells for the quality metrics, three for the
dentist count rule. Medians of three are reported as the middle value and the
three underlying numbers are always shown so the median can be checked by hand.

---

## 6. Comparison with D0's OSM numbers

D0 measured Ahmedabad on a public Overpass mirror for the same three niches. The
Overture Ahmedabad cells are reported **side by side** with those figures:

| Niche | D0 OSM places | D0 phone | D0 website | D0 email |
| --- | --- | --- | --- | --- |
| Dentists | 20 | 10 % | 5 % | 5 % |
| Cafes | 41 | 12 % | 12 % | 2 % |
| Gyms | 15 | 33 % | 20 % | 7 % |

The comparison is like-for-like only in the box, the city and the niche intent —
not in the category predicate (OSM `amenity`/`leisure` tags vs Overture
`basic_category`), and not in coverage (Overture conflates several providers, so
a higher count is expected and is not by itself evidence of better quality).
The comparison answers one question only: **does Overture clear the contact-fill
bar that OSM failed**, in the one city where both were measured.

---

## 7. Method, budget and accounting

- **Bytes.** DuckDB exposes no HTTP byte counter, so transferred bytes are
  accounted from Parquet footer metadata: for each of the 16 files, the row
  groups whose `bbox` statistics intersect the city box are selected and their
  `row_group_compressed_bytes` summed. This is an upper bound on the column data
  a scan touches and is reported per city. Only footers (kilobytes) are read to
  compute it.
- **Budget.** Total for the whole measurement ≈ 3 GB. Each city slice is
  downloaded once into the gitignored `cache/` as Parquet (projected columns,
  city bbox only) and every later query reads the cache. If the running total
  would exceed ~3 GB the run stops and the options are reported instead of
  continuing.
- **Caching.** `cache/city=<name>.parquet` is the unit of reuse; deleting it
  forces a refetch. `cache/` is gitignored.
- **No row-level data is committed.** Outputs under `docs/engine/data/` are
  aggregated counts and percentages only: no business names, phone numbers,
  emails, URLs or coordinates.

## 8. Out of scope

Ratings, reviews, opening hours, social-platform content, Google Search and
Google Maps were ruled out in D0 and are not measured here. Nothing in this
document is legal advice; the licensing and DPDP questions go to a lawyer
(`docs/engine/LAWYER_BRIEF.md`).

---

## 9. Addendum (D2): Chennai and Kolkata

Appended in prompt **D2**, and committed and pushed **before the measurement
ran**, for the same reason as §5: D0's first-pack list names Chennai and Kolkata,
which D1's original ten cities did not cover.

**Nothing above changes.** The niches (§3), the definitions (§4), the contact
classes, the domain lists, the folding and the duplicate rule are exactly the D1
ones, and `tools/pack_research/measure_addendum.py` imports them from
`measure.py` rather than copying them. The bytes are accounted the same way (§7).

### 9.1 The two boxes

| City | lon_min | lat_min | lon_max | lat_max | Reasoning |
| --- | --- | --- | --- | --- | --- |
| Chennai | 80.15 | 12.90 | 80.33 | 13.20 | City plus the southern IT corridor (OMR) and the western industrial belt; the box straddles the Cooum and Adyar basins and stops before the far northern outskirts |
| Kolkata | 88.28 | 22.45 | 88.45 | 22.65 | Core city plus Salt Lake / New Town to the east and the Howrah bank to the west, which together are the contiguous built-up area |

Same limitation as §2: a rectangle includes surrounding areas and is not a
municipal boundary.

### 9.2 Inclusion rule (fixed before running)

Per city, medians over the **three comparable niches** (dentists, cafes, gyms),
which are the only ones with D0 and D1 history:

1. **median places per niche cell ≥ 30**
2. **median plausible-phone fill ≥ 50 %**
3. **median own-domain website fill ≥ 25 %**

The website bar is 25 % here rather than D1's gate 30 %, because this decides
whether a *city* is worth shipping, not whether the whole Indian dataset is
worth using — the D1 gate already passed at a 36 % median, and a city that clears
25 % is still above the CONDITIONAL floor of 15 %. A city must pass **all three**
to join the launch set.

### 9.3 Launch set rule

The launch set is the ten measured cities plus each of Chennai and Kolkata that
passes — up to twelve. A city that fails is recorded with its numbers and left
out; it is not retried with a different box.

### 9.4 Results (2026-12-08)

Aggregated only; the per-niche rows are in
[`data/d1_cells_addendum.csv`](data/d1_cells_addendum.csv). 0.047 GB transferred,
within budget.

| City | places in box | median places (3 niches) | median plausible phone | median own-domain site | Result |
| --- | --- | --- | --- | --- | --- |
| Chennai | 125,219 | 1,119 | 90.6 % | 35.2 % | **PASS** |
| Kolkata | 122,214 | 1,034 | 92.5 % | **23.1 %** | **FAIL** (website below 25 %) |

Per niche (dentists / cafes / gyms), plausible phone — own-domain website:

| City | Dentists | Cafes | Gyms |
| --- | --- | --- | --- |
| Chennai | 95.4 % — 46.6 % | 88.0 % — 26.1 % | 90.6 % — 35.2 % |
| Kolkata | 96.9 % — 40.6 % | 92.5 % — 21.8 % | 89.3 % — 23.1 % |

Kolkata misses on the website leg only, and narrowly. It is **left out** of the
launch set as §9.3 requires rather than retried with a different box; across all
twelve niches its median own-domain fill is 30.7 %, so it is a candidate for a
later pack rather than a bad city.

**Launch city set (11):** Ahmedabad, Mumbai, Delhi, Bengaluru, Pune, Surat,
Vadodara, Rajkot, Jaipur, Hyderabad, **Chennai**.

**Effect on pack size:** Chennai adds ~22.6k niche rows, taking the projected
12-niche total from ~57.0 MB to **~62.7 MB gzipped**. That is above the D2
budget of 60 MB, so the format work in `docs/engine/PACK_BUDGET.md` has to
recover at least ~3 MB.
