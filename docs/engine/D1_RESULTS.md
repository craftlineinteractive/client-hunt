# D1 — Overture Places measurement results (India)

**What this is.** The measurements defined in
[`D1_MEASUREMENT_PLAN.md`](D1_MEASUREMENT_PLAN.md), which was committed and
pushed **before any data query ran**. Every definition and threshold below is
that document's; nothing was re-tuned after seeing the numbers.

Engineering research, **not legal advice**.

## 1. What was measured

| Item | Value |
| --- | --- |
| Dataset | Overture Maps `places` (theme=places, type=place) |
| Release | `2026-11-18.0`, schema `2.0.0` (read 2026-12-08) |
| Rows in release | 90,295,748 |
| Cities | 10 (Ahmedabad on D0's exact box, plus Mumbai, Delhi NCT, Bengaluru, Pune, Surat, Vadodara, Rajkot, Jaipur, Hyderabad) |
| Niches | 12 (Dentists, Cafes, Gyms, Salons, Restaurants, Real Estate Agents, Lawyers, Clinics, Hotels, Schools, Coaching Centers, Interior Designers) |
| Cells measured | 120 |
| Places inside the 10 boxes | 1,262,868 |
| **Bytes transferred** | **0.246 GB** — row-group bbox statistics pruned the 11.96 GB dataset by ~48x; the 3 GB budget was never at risk |
| Queries that read place rows | one projection per city, cached; all later work read the cache |

Only the `bbox` predicate was pushed down. The rows inside each file are
spatially clustered enough that a city box touches 3–18 of 6,912 row groups.

## 2. Per-city results

Median across the 12 measured niches in that city's box.

| City | places in box | median niche places | plausible phone % | own-domain site % | email % | dupe % |
| --- | --- | --- | --- | --- | --- | --- |
| ahmedabad | 89,412 | 1,114 | 91.7 | 38.0 | 57.9 | 19.2 |
| mumbai | 218,132 | 2,694 | 89.3 | 38.5 | 48.6 | 15.5 |
| delhi | 311,646 | 5,160 | 90.2 | 43.8 | 51.7 | 17.1 |
| bengaluru | 206,173 | 3,052 | 87.7 | 47.0 | 46.8 | 18.7 |
| pune | 114,742 | 1,784 | 90.5 | 43.4 | 56.1 | 17.6 |
| surat | 54,467 | 515 | 91.2 | 27.2 | 58.1 | 19.1 |
| vadodara | 28,886 | 360 | 92.3 | 41.0 | 53.6 | 20.8 |
| rajkot | 21,553 | 186 | 88.5 | 27.1 | 56.3 | 14.4 |
| jaipur | 65,626 | 836 | 86.0 | 36.3 | 53.6 | 15.1 |
| hyderabad | 152,231 | 1,922 | 85.0 | 40.3 | 44.0 | 16.8 |

## 3. Per-niche results

Median across the 10 cities, so one weak metro cannot decide a niche.

| Niche | median places | plausible phone % | own-domain site % | email % | socials % | dupe % |
| --- | --- | --- | --- | --- | --- | --- |
| Dentists | 1,098 | 95.6 | 47.5 | 64.8 | 88.8 | 22.2 |
| Cafes | 736 | 86.8 | 22.4 | 48.5 | 96.7 | 15.5 |
| Gyms | 1,085 | 87.3 | 30.3 | 50.8 | 95.3 | 17.9 |
| Salons | 2,247 | 92.2 | 27.0 | 54.3 | 95.4 | 16.0 |
| Restaurants | 4,874 | 87.7 | 24.1 | 35.4 | 95.0 | 16.1 |
| Real Estate Agents | 4,457 | 82.3 | 37.1 | 57.9 | 98.7 | 16.1 |
| Lawyers | 208 | 93.5 | 52.4 | 72.4 | 97.2 | 11.4 |
| Clinics | 465 | 94.0 | 56.1 | 58.2 | 84.2 | 15.9 |
| Hotels | 2,190 | 77.5 | 33.2 | 34.4 | 92.2 | 23.0 |
| Schools | 2,464 | 80.4 | 40.8 | 46.5 | 95.6 | 17.6 |
| Coaching Centers | 1,909 | 91.5 | 54.6 | 53.4 | 81.2 | 24.6 |
| Interior Designers | 930 | 95.2 | 56.5 | 78.0 | 91.9 | 18.2 |

`Lawyers` is the thinnest niche (208 median places), `Restaurants` the densest.
`Hotels` has the weakest contacts and the highest directory share (9.7–22.7 % of
websites are OTAs), which is expected: hotels outsource their web presence.

The full 120-cell table is committed as [`data/d1_cells.csv`](data/d1_cells.csv).

## 4. The gate, exactly as committed

Cells used: Mumbai / Delhi / Bengaluru × Dentists / Cafes / Gyms.

| Niche | metric | Mumbai | Delhi | Bengaluru | median |
| --- | --- | --- | --- | --- | --- |
| Dentists | places (non-closed) | 2,297 | 2,737 | 1,607 | **2,297** |
| Dentists | plausible phone % | 95.2 | 95.5 | 95.5 | **95.5** |
| Dentists | own-domain site % | 45.4 | 50.4 | 59.7 | **50.4** |
| Cafes | places | 1,176 | 2,123 | 1,373 | 1,373 |
| Cafes | plausible phone % | 86.8 | 87.5 | 84.7 | 86.8 |
| Cafes | own-domain site % | 28.5 | 27.4 | 35.6 | 28.5 |
| Gyms | places | 2,249 | 4,276 | 2,447 | 2,447 |
| Gyms | plausible phone % | 86.3 | 85.6 | 86.9 | 86.3 |
| Gyms | own-domain site % | 36.0 | 30.1 | 38.2 | 36.0 |
| All nine | closed share % | 0.0 | 0.0 | 0.0 | 0.0 |
| All nine | near-duplicate % | 15.0–26.1 | — | — | 17.0 |

### Against the five GO conditions

| # | Threshold | Measured | Result |
| --- | --- | --- | --- |
| 1 | median places per dentist cell ≥ 30 | 2,297 | **PASS** (77× the bar) |
| 2 | median plausible-phone fill ≥ 50 % | 86.9 % (9 cells: 84.7–95.5) | **PASS** |
| 3 | median own-domain website fill ≥ 30 % | 36.0 % (9 cells: 27.4–59.7) | **PASS** |
| 4 | closed share < 15 % | 0.0 % | **NOT EVALUABLE** — see §5.1 |
| 5 | near-duplicate rate < 10 % | 17.0 % | **FAIL as defined** — see §5.2 |

No NO-GO condition is met: phone fill is 86.9 % (bar: below 30 %), own-domain
site fill is 36.0 % (bar: below 15 %), dentist cells are 1,607–2,737 (bar: below
15).

**Verdict under the pre-registered rules: CONDITIONAL.** One GO condition failed
(near-duplicate) and one could not be evaluated (closed share). The CONDITIONAL
band in the plan is written only for the phone and website ranges, so this
verdict is reached by the plan's GO/NOT-GO construction rather than by that
clause; it is stated plainly here rather than stretched.

## 5. Findings that change how the numbers should be read

### 5.1 `operating_status` is essentially absent for India

Across all 1,262,868 places in the ten boxes:

| `operating_status` | places | share |
| --- | --- | --- |
| `NULL` | 1,260,070 | 99.78 % |
| `open` | 2,762 | 0.22 % |
| `permanently_closed` | 28 | 0.0000 % |
| `temporarily_closed` | 8 | 0.0000 % |

So the measured "closed share 0.0 %" is **not evidence that listings are fresh** —
it means Overture does not publish operating status for Indian places. The
threshold cannot be tested with this source, and the "exclude closed places"
rule is, in practice, a no-op. This is recorded as UNVERIFIED, not PASS.

Consequence: a pack must not show only businesses that Overture marks open, and
the app cannot promise "still in business". The existing copy rules already
forbid saying that about our data, so nothing in the UI needs to change to stay
honest — but the engine must not imply it either.

### 5.2 The duplicate metric failed on a definition artefact

The pre-registered definition counted a place as duplicated if its folded name
repeats within 100 m **or** it shares a phone number. Splitting the two legs:

| City | Niche | by name + 100 m | by shared phone |
| --- | --- | --- | --- |
| Mumbai | Dentists | 0.2 % | 16.2 % |
| Delhi | Dentists | 0.7 % | 23.1 % |
| Bengaluru | Dentists | 0.1 % | 26.1 % |
| Mumbai | Cafes | 0.2 % | 15.1 % |
| Delhi | Gyms | 0.4 % | 17.3 % |

Essentially all of it is shared phone numbers, and a post-hoc probe
([`data/d1_dedupe_posthoc.csv`](data/d1_dedupe_posthoc.csv), clearly labelled
post-hoc and not a threshold change) shows those places are **not** the same
business twice: only 2.6–13.3 % of places sharing a phone have their nearest
same-phone partner within 150 m. The rest are chains, franchises, or one number
used across several branches.

So the true duplicate-listing rate — same name, same 100 m — is **0.1–0.7 %**,
far under the 10 % bar, and the failing 17 % is a false-positive generator, not
a data-quality problem. The pre-registered number stands as measured; the
recommendation in
[`D1_DECISION.md`](D1_DECISION.md) is that D2 replaces the phone leg with
"same phone **and** within 150 m", which is defensible in this market.

### 5.3 Real Estate Agents have a contact anomaly

Their plausible-phone fill is 58.9 % in Mumbai, 64.5 % in Bengaluru, 65.6 % in
Hyderabad and 69.5 % in Pune, against 82–92 % elsewhere. The likely cause is
agency listings carrying office switchboard numbers that do not validate, or
landlines with area-code formats `phonenumbers` rejects. Worth a look in D2
before that niche is promoted; it is not a gate metric.

### 5.4 Suspicious cells were checked

No cell returned zero rows, and the smallest is Rajkot/Lawyers at 46 places. Each
box was checked against the plan before this was accepted: row counts rise with
box area and with known metro density (Delhi 311,646 > Mumbai 218,132 >
Bengaluru 206,173 > Hyderabad 152,231 > Pune 114,742 > Ahmedabad 89,412 >
Jaipur 65,626 > Surat 54,467 > Vadodara 28,886 > Rajkot 21,553). A missing
category mapping would show as a niche with near-zero rows in every city; none
does. The one thing this cannot separate is Overture density from real-world
density — the boxes are generous and include suburbs and fringe.

## 6. Side by side with D0's OSM numbers (Ahmedabad)

| Niche | D0 OSM places | D0 phone | D0 website | D0 email | D1 Overture places | D1 has any phone | D1 plausible phone | D1 own-domain site | D1 email |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Dentists | 20 | 10 % | 5 % | 5 % | **903** | 96.2 % | 96.2 % | 46.7 % | 65.8 % |
| Cafes | 41 | 12 % | 12 % | 2 % | **667** | 87.1 % | 86.7 % | 24.3 % | 48.1 % |
| Gyms | 15 | 33 % | 20 % | 7 % | **648** | 90.3 % | 89.8 % | 35.8 % | 57.6 % |

Like-for-like only in box, city and niche intent — the category predicate
differs (OSM `amenity`/`leisure` tags vs Overture `basic_category`) and Overture
conflates about ten providers. But the answer to the question D0 could not
answer is unambiguous: **Overture clears the contact-fill bar that public OSM
failed, by 8–45 × on places and 3–9 × on fill.**

## 7. Data composition

### 7.1 Source datasets and per-record licences

2,528,534 place-source pairs across the ten boxes (a place can carry several
sources, so this is pairs, not places).

| `sources[].dataset` | pairs | share | licence string observed |
| --- | --- | --- | --- |
| Overture | 1,262,868 | 49.9 % | CDLA-Permissive-2.0 |
| meta | 1,056,439 | 41.8 % | CDLA-Permissive-2.0 |
| Microsoft | 154,430 | 6.1 % | CDLA-Permissive-2.0 |
| Foursquare | 32,382 | 1.3 % | **Apache-2.0** |
| AllThePlaces | 11,756 | 0.5 % | **CC0-1.0** |
| DAC | 5,396 | 0.2 % | CDLA-Permissive-2.0 |
| Uberall | 2,835 | 0.1 % | CDLA-Permissive-2.0 |
| PinMeTo | 2,394 | 0.1 % | CDLA-Permissive-2.0 |
| OpenTravel | 32 | 0.0 % | CDLA-Permissive-2.0 |
| Overture-signals | 2 | 0.0 % | CDLA-Permissive-2.0 |

Three licence strings really occur, and they arrive **per record**, which is why
the pack must carry `source_dataset` and `source_license` columns. "Overture" as
a dataset is Overture's own conflated edits, not a fourth-party source.

Important nuance for the lawyer: the Apache-2.0 NOTICE and CDLA obligations
attach to the **Foursquare** and **Overture-provided** records respectively, and
CC0 imposes none. A single pack therefore mixes three regimes.

### 7.2 Website classes (share of non-closed places)

| Niche (median) | own domain | social platform | directory / aggregator |
| --- | --- | --- | --- |
| Dentists | 47.5 | 1.5 | 1.2 |
| Cafes | 22.4 | 2.9 | 2.3 |
| Gyms | 30.3 | 3.1 | 0.6 |
| Hotels | 33.2 | 0.7 | **15.4** |
| Restaurants | 24.1 | 1.5 | 2.3 |

The remainder of each cell's website fill is a site that is neither social nor a
known directory (a booking platform, a Google Sites page, a parked domain). The
per-cell split is `site_own_pct` / `site_social_pct` / `site_directory_pct` /
`site_other_pct` in the CSV.

Social-platform and directory sites are never crawled; only **own domain** is a
candidate for enrichment.

### 7.3 Email classes (share of places that have an email)

| City × niche | role | free-mail | own-domain personal-looking | other |
| --- | --- | --- | --- | --- |
| Mumbai Dentists | 9.0 | 87.2 | 3.8 | — |
| Delhi Dentists | 9.2 | 88.4 | 2.4 | — |
| Bengaluru Dentists | 10.8 | 84.2 | 5.0 | — |
| Mumbai Cafes | 12.3 | 76.3 | 11.2 | — |
| Delhi Gyms | 8.1 | 79.6 | 12.2 | — |

**Most observed emails are free-mail addresses** (Gmail, Yahoo, Rediffmail,
Outlook) — overwhelmingly personal-looking rather than role mailboxes. This is
the single most important fact in the lawyer brief: the emails in a pack look
like individual people's mailboxes, not `info@` business mailboxes.

### 7.4 Phone types (share of plausible phones)

| City × niche | mobile | landline | toll-free |
| --- | --- | --- | --- |
| Mumbai Dentists | 84.0 | 15.8 | 0.2 |
| Mumbai Cafes | 75.3 | 23.3 | 1.4 |
| Delhi Gyms | 85.4 | 14.4 | 0.2 |
| Bengaluru Dentists | 72.8 | 24.6 | 0.3 |

Mobile dominates (73–85 %), so most phone contacts are personal mobile numbers
rather than business landlines. VoIP is under 0.2 % throughout.

### 7.5 Confidence

`confidence` is populated for most places. Median by cell is 0.66–0.83, and the
share at ≥ 0.7 is 45–66 % (Dentists highest at 62–66 %, Cafes lowest at 46–47 %).
p10/p90 are in [`data/d1_cells.csv`](data/d1_cells.csv). This gives a usable
ranking signal and a threshold for pack inclusion, but it is *existence*
confidence, not a measure of contact correctness.

## 8. UNVERIFIED

- **Closed share / freshness.** `operating_status` is 99.78 % NULL for India, so
  no freshness claim can be made from this source (§5.1).
- Whether the tier-2 boxes (Surat, Vadodara, Rajkot) are representative: only one
  box each, no second source to cross-check.
- Whether the `Real Estate Agents` phone anomaly is a `phonenumbers` formatting
  issue or a data issue (§5.3).
- Apache-2.0 and CDLA-Permissive-2.0 obligations as they apply to a distributed
  SQLite pack: read as documents, not advised on — see `LAWYER_BRIEF.md`.

## 9. Reproduce

```bash
PY="…/python.exe"          # Python 3.12.0, duckdb 2.0.1, phonenumbers 9.0.45
"$PY" tools/pack_research/rg_index.py      # footers only
"$PY" tools/pack_research/budget.py        # confirms 0.246 GB
"$PY" tools/pack_research/measure.py       # writes docs/engine/data/d1_*.csv
"$PY" tools/pack_research/summarize.py     # gate arithmetic
"$PY" tools/pack_research/posthoc_dedupe.py
```
