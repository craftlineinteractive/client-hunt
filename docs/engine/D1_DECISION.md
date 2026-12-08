# D1 — Gate verdict and revised plan

Engineering research, **not legal advice**. Thresholds and definitions come from
[`D1_MEASUREMENT_PLAN.md`](D1_MEASUREMENT_PLAN.md), which was committed and
pushed before any data query. Numbers come from [`D1_RESULTS.md`](D1_RESULTS.md).

## 1. Measured against each threshold

| # | Threshold (fixed before measuring) | Measured | Arithmetic | Result |
| --- | --- | --- | --- | --- |
| 1 | median places per dentist cell ≥ 30 | **2,297** | median(2,297 Mumbai, 2,737 Delhi, 1,607 Bengaluru) | **PASS**, 77× the bar |
| 2 | median plausible-phone fill ≥ 50 % | **86.9 %** | median of 9 cells = (86.8, 87.5, 84.7 / 95.2, 95.5, 95.5 / 86.3, 85.6, 86.9) | **PASS**, 37 pts clear |
| 3 | median own-domain website fill ≥ 30 % | **36.0 %** | median of the same 9 cells = (28.5, 27.4, 35.6 / 45.4, 50.4, 59.7 / 36.0, 30.1, 38.2) | **PASS**, 6 pts clear |
| 4 | closed share < 15 % | 0.0 % | 28 + 8 closed of 1,262,868 places | **NOT EVALUABLE** — 99.78 % of records have no status |
| 5 | near-duplicate rate < 10 % | **17.0 %** | median of 15.0–26.1 % | **FAIL as defined** — 96 % of it is the shared-phone leg |

NO-GO conditions, none met: phone fill 86.9 % (bar < 30 %), own-domain site fill
36.0 % (bar < 15 %), large-metro dentist cells 1,607–2,737 (bar < 15).

## 2. Verdict

**CONDITIONAL.**

Read literally, the pre-registered rules give this: one GO condition failed and
one could not be evaluated, and no NO-GO condition was met. The plan's
CONDITIONAL band is written for the phone and website ranges only, so this
verdict is reached by the GO/NOT-GO construction rather than by that clause. It
is recorded this way rather than as a GO because the rules were fixed in advance
specifically so the verdict could not be argued into existence afterwards.

**Why it is still safe to proceed, stated as evidence rather than as a
concession:**

- Threshold 5 fails on a definition artefact. The name-and-distance leg — the one
  that actually identifies the same business listed twice — measures **0.1–0.7 %**
  in the gate cells, against a 10 % bar. The shared-phone leg inflates it because
  Indian chains and franchises reuse one number across distant branches: only
  2.6–13.3 % of shared-phone places have a same-phone neighbour within 150 m.
  The 17 % is real arithmetic on a bad predicate, not a bad dataset.
- Threshold 4 is not a pass. Overture publishes no operating status for India, so
  the freshness question is **open**, not answered. It does not block launching a
  list-maker; it does block any claim that a listed business is still trading.

## 3. Conditions carried into D2

1. **Replace the duplicate definition.** D2 counts a duplicate only when the
   folded name matches within 100 m, or the phone matches **and** the places are
   within 150 m. Rationale and numbers: `D1_RESULTS.md` §5.2 and
   `data/d1_dedupe_posthoc.csv`. This is a correction to a bad predicate, not a
   loosening of the bar.
2. **Never filter or label by operating status.** The pack keeps
   `operating_status` because some places have it, but it must not become an
   "open businesses only" toggle, a "verified" badge, or a freshness line in copy.
3. **Keep the contact reality in the copy.** Most phones are mobiles and most
   emails are free-mail addresses belonging to a person. The UI must not call
   them business lines, switchboards or company mailboxes.

## 4. Recommended path

Proceed with **Option A**, as D0 recommended: on-device engine over Overture city
packs, no backend, no key, no paid API — now with three additions that D0 could
not size and D1 has measured:

| Addition | Measured basis |
| --- | --- |
| **Bundle** the packs in the app bundle | 10 metros × 12 niches = **57 MB gzipped**, 11 % of the 500 MB base-module limit — no delivery mechanism needed (`D1_PACK_AND_DELIVERY.md`) |
| **Curate to niches** instead of shipping all categories | 12 niches = 18.03 % of places and 57 MB vs **316 MB** for all categories |
| **Position deep search as a filler** | crawls find an email on 80 % of *reachable* sites, but 37.5 % of listed websites do not resolve and the pack already has a phone for ~90 % (`D1_ENRICHMENT.md`) |

Option B (thin backend + hosted OSM) stays the fallback and is **not** needed:
the NO-GO conditions that would have triggered it were cleared by a wide margin.

## 5. Revised prompt plan

D0 wrote a D1–D9 plan. D1 changes it in two places: **D2 now owns the pack
builder tooling**, and **D2 also owns the chosen delivery method**, both of which
D0 left out entirely.

| Prompt | Scope (revised) |
| --- | --- |
| ~~D1~~ | **Done.** Measurement, enrichment sample, pack prototype, delivery evaluation, lawyer brief. Gate: CONDITIONAL, proceeding. |
| **D2** | **Pack production + engine skeleton.** (a) A real, committed pack builder (promoted from `tools/pack_research/build_pack.py`) that builds one SQLite pack per city from a pinned Overture release, with the `meta` table, FTS5, R\*Tree and per-record licence columns; (b) the packs bundled as app assets for the launch city set and loaded read-only at runtime; (c) the engine skeleton: add `dio`, `html`, `phone_numbers_parser`, `string_similarity`, `robots_txt`, `email_validator`; (d) query parsing and a `LeadSearchEngine` that returns listings only. **No crawling yet.** |
| **D3** | Local search over the pack: category mapping, text/radius filters, `maxResults`, normalisation via the existing `foldText`, the **corrected** dedupe signature, confidence ranking, full `SearchEvent` stream and cancellation. |
| **D4** | Deep search: robots.txt, per-host politeness, 3-page cap, `mailto:`/`tel:`/`wa.me`/JSON-LD extraction, provenance per contact point. **Blocked until a real contact URL exists for the production User-Agent.** |
| **D5** | Validation: E.164 + line type, email syntax/role/disposable, optional MX over DoH, `removeInvalidPhones`, accuracy harness on a 50-lead sample. Must re-test the Dart phone package against D1's `phonenumbers` results. |
| **D6** | Truthful UI: rename Maps→Listings, hide rating/reviews/open-now, reword social copy, entitlement changes, attribution screen (CDLA + Apache NOTICE, from the pack's `meta`), freshness wording that promises nothing. |
| **D7** | Tests and hardening: recorded fixtures, golden query set, contract tests, offline determinism, performance budget, pack schema and release pinned. |
| **D8** *(conditional)* | Thin backend (Option B) or Play Asset Delivery **only if** an all-category pack (316 MB) or cities beyond ten become a requirement. Not planned. |
| **D9** *(later)* | Pro data expansion: paid places tier or a Hunter OEM arrangement, metering, cost caps, re-priced Pro. |

## 6. Exact D2 scope, for owner approval

D2 is approved to do **only** this:

1. **Pack builder as a committed tool** (not research scratch): builds
   `assets/packs/<city>.pack.sqlite` per city from release `2026-11-18.0`, with a
   pinned release id, the 12 niche predicates from D1, the corrected duplicate
   rule applied at build time, and `meta` carrying release id, build date,
   attribution and licence JSON.
2. **Reproducibility:** `name_fold`/`search_text` built by the **Dart**
   `foldText` (or a golden test proving the Python and Dart rules agree), and a
   build hash recorded in `meta`.
3. **Launch city set:** the ten measured cities — Ahmedabad, Mumbai, Delhi NCT,
   Bengaluru, Pune, Surat, Vadodara, Rajkot, Jaipur, Hyderabad — **or** the ten D0
   named, if the owner prefers, in which case Chennai and Kolkata must be measured
   first (§7).
4. **Bundling:** packs ship as app assets, loaded read-only next to the Drift
   database; no network, no download, no Asset Delivery.
5. **Engine skeleton:** packages, query parsing, `LeadSearchEngine` returning
   listings only, behind the existing interface.
6. **Prove it:** one city end-to-end, measured against D1's numbers.

D2 is **not** approved to: crawl websites, add a backend, add a paid API, show
ratings or reviews, filter by operating status, or change any copy outside what
D6 owns.

## 7. Decisions the owner still has to make

1. **Launch city set — and a real gap.** D0's decision 10 names ten cities
   including **Chennai and Kolkata**, which D1 did **not** measure (D1's
   pre-registered list used Vadodara and Rajkot instead). Either measure Chennai
   and Kolkata (~0.05 GB, minutes) before D2, or launch on the ten measured
   cities. This is open.
2. **Duplicate definition.** Approve the corrected rule (§3.1), or the 17 % figure
   stands and must be explained in the release notes.
3. **Lawyer review before launch** (D0 decision 9). The brief is ready:
   [`LAWYER_BRIEF.md`](LAWYER_BRIEF.md). The three licence strings travelling per
   record, and the fact that most emails are free-mail personal mailboxes, are
   the two things most likely to change the design.
4. **Deep-search wording.** Approve positioning it as a filler, not the Pro
   headline, on the measured evidence in `D1_ENRICHMENT.md` §3.
5. **The production crawler's contact URL.** Needed before D4 can exist.
