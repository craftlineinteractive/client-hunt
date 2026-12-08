# Pack builder

Builds the on-device city packs from a pinned Overture release, plus the
manifest the app reads. Format: [`docs/engine/PACK_FORMAT.md`](../../docs/engine/PACK_FORMAT.md).

```bash
python tools/pack_builder/build.py --all                  # every configured city
python tools/pack_builder/build.py --city chennai --variant B
python tools/pack_builder/build.py --fixture              # the committed test pack
python -m unittest discover -s tools/pack_builder/tests -t tools/pack_builder
```

Packages: Python 3.12, `duckdb` (real builds only) and `phonenumbers` (optional —
`classify.normalise_phone` falls back to an Indian rule set without it).

## What it does

1. Reads one city's cached Overture slice
   (`tools/pack_research/cache/city=<id>.parquet`). It never downloads on its own;
   run `tools/pack_research/measure.py` first.
2. Keeps rows matching one of the twelve launch niches and drops permanently or
   temporarily closed places.
3. Folds names with the app's own rule, classifies websites, emails and phones.
4. Writes `assets/packs/pack_<city>.db`, gzips it, hashes both, and writes
   `assets/packs/manifest.json`.

Nothing under `assets/packs/` except `manifest.json` is committed. Real Overture
rows must not enter the repository; `.gitignore` enforces it and
`tools/release_preflight.py` checks it.

## Determinism

Rows are sorted by `(niche_id, name_fold, overture_id)` before insert, so input
order cannot change the output; `build_date` comes from `config.json`; the
database is `VACUUM`-ed; and the gzip header is stripped of its timestamp and
filename. Two runs with the same builder and SQLite version are byte-identical —
`tests/test_build.py` asserts exactly that, including over a reversed input.

Byte-identity across *different* SQLite versions is not promised: page layout and
`VACUUM` are library behaviour. The manifest hashes are the source of truth, and
any rebuild publishes new ones.

## Variants

`--variant` controls the search indexes only; the tables never change, so the
reader does not depend on which one shipped.

| Variant | Search | Radius |
| --- | --- | --- |
| `A` | FTS5 | R\*Tree |
| `B` | `place_tokens` | R\*Tree |
| `C` | FTS5 | lat/lon index |
| `D` | `place_tokens` | lat/lon index |

`docs/engine/PACK_BUDGET.md` records the measured sizes and which variant ships.

## Two rules the code enforces

**Only an own-domain URL is a website.** A Justdial listing or an Instagram page
in Overture's website field is stored as a link with `class='directory'` or
`'social'`, never as `class='own'`. The "no website" filter — and D4's crawler —
must key on `class='own'`, so this classification is the gate for both.

**Unparseable phones are dropped, not stored.** `contacts` only holds E.164
values with a line type. A number that does not parse is left out rather than
written as-is and repaired later.

## Licensing

Every `places` row carries its Overture `sources[0].dataset` and licence. The
builder **refuses to write a pack** for a licence it has no notice for, so a new
source cannot slip in without attribution (PACK_FORMAT.md §4).

## The Real Estate phone anomaly

D1 measured plausible-phone fill of 60.4 % for Chennai Real Estate against
85–97 % elsewhere. `investigate_re_phones.py` separates a data gap from a parser
bug, and the answer is the former:

| City / niche | any phone value | parses to E.164 |
| --- | --- | --- |
| Chennai — Real Estate | 60.9 % | 60.3 % |
| Chennai — Dentists (control) | 95.5 % | 95.4 % |
| Ahmedabad — Real Estate | 86.3 % | 85.9 % |
| Ahmedabad — Dentists (control) | 96.2 % | 96.2 % |

The parser keeps 99.0–99.6 % of the values it is given, and the rejected shapes
are a handful of 11–15 digit oddities. The 25-point gap is simply **no number in
the source** for those listings, and the same niche in Ahmedabad is 86 %.

So there is nothing to fix in the pipeline: Real Estate leads in Chennai and
Kolkata will arrive missing phones, the UI already handles a lead with no phone,
and the "has phone" filter is the honest way to hide them. Adding a crawler-side
phone lookup for this niche is a D4 decision, not a formatting repair.

Conclusion recorded as a measurement, not a suspicion: the number of listings
with *any* phone value and the number that parse differ by under one point in
every block above, which is what a data gap looks like and what a formatting bug
does not.
