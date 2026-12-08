# `tools/pack_research` — D1 Overture measurement tooling

Developer-machine tooling for **PROMPT D1**. Nothing here is part of the Flutter
app: no package listed below is a dependency of `pubspec.yaml`, and none of these
scripts ship in the APK.

This is **engineering research, not legal advice**.

## Exact tool versions used

| Tool | Version | How it was installed |
| --- | --- | --- |
| Python | 3.12.0 | already present at `C:\Users\<user>\AppData\Local\Programs\Python\Python312\python.exe` (not on `PATH` in Git Bash) |
| pip | 23.2.1 | bundled with that Python |
| duckdb (Python package) | 2.0.1 | `py -3 -m pip install duckdb` |
| phonenumbers | 9.0.45 | `py -3 -m pip install phonenumbers` |
| curl | 8.x (Git Bash `/ucrt64/bin/curl`) | pre-installed |

`py -3` is **not** on `PATH` on this machine. Every command below therefore uses
the interpreter's absolute path; substitute your own:

```bash
PY="/c/Users/<user>/AppData/Local/Programs/Python/Python312/python.exe"
```

Install (idempotent):

```bash
"$PY" -m pip install duckdb phonenumbers
```

DuckDB reads the public Parquet directly over HTTPS through its bundled
`httpfs` extension (autoloaded on first `read_parquet` of an `https://` path).

## Data location and gitignore

`cache/` and `out/` are **gitignored** (see the repository `.gitignore`). They
hold downloaded city slices, the taxonomy CSV and the pack prototype — all
row-level or bulky. Only aggregated counts and percentages are committed, under
`docs/engine/data/`.

## Live release and paths (read 2026-12-08)

| Fact | Value |
| --- | --- |
| Latest release id | `2026-11-18.0` (`https://stac.overturemaps.org/catalog.json`) |
| Schema version | `2.0.0` |
| Places row count | 90,295,748 |
| Places Parquet glob | `https://overturemaps-us-west-2.s3.us-west-2.amazonaws.com/release/2026-11-18.0/theme=places/type=place/*.parquet` |
| Partitioning | 16 files, Hive `theme`/`type` only — **no spatial partition** |
| Total dataset size | 12.05 GB (16 objects, from an S3 `ListObjectsV2` listing) |
| GeoParquet version | 1.1.0 |
| Taxonomy list | canonical 2,302 categories, 298 basic (`static/taxonomy/2026-09-23.0/taxonomy.csv` from `github.com/OvertureMaps/docs`, 315,501 bytes) |

The taxonomy CSV published for `2026-10-21.0` on the Taxonomy Explorer
(`labs.overturemaps.org`) is byte-identical in size to the canonical
`2026-09-23.0` file, so the vocabulary is the same as the 2026-11-18.0 data.

## Schema discovery

`probe_schema.py` prints the live `DESCRIBE` and the bbox row-group pruning
estimate. Run:

```bash
"$PY" tools/pack_research/probe_schema.py
```

### Live `DESCRIBE` (release 2026-11-18.0, theme=places, type=place)

```
id             VARCHAR
geometry       GEOMETRY('OGC:CRS84')
confidence     DOUBLE
websites       VARCHAR[]
emails         VARCHAR[]
socials        VARCHAR[]
phones         VARCHAR[]
brand          STRUCT(wikidata VARCHAR, "names" STRUCT("primary" VARCHAR, common MAP(VARCHAR, VARCHAR), rules STRUCT(...)[]))
addresses      STRUCT(freeform VARCHAR, locality VARCHAR, postcode VARCHAR, region VARCHAR, country VARCHAR)[]
names          STRUCT("primary" VARCHAR, common MAP(VARCHAR, VARCHAR), rules STRUCT(...)[])
sources        STRUCT(property VARCHAR, dataset VARCHAR, license VARCHAR, record_id VARCHAR, update_time VARCHAR, confidence DOUBLE, "between" DOUBLE[], provider VARCHAR, "resource" VARCHAR, "version" VARCHAR)[]
operating_status VARCHAR
basic_category VARCHAR
taxonomy       STRUCT("primary" VARCHAR, hierarchy VARCHAR[], alternates VARCHAR[])
version        INTEGER
bbox           STRUCT(xmin DOUBLE, xmax DOUBLE, ymin DOUBLE, ymax DOUBLE)
theme          VARCHAR
type           VARCHAR
```

`categories` is **gone** as of the September 2026 release; `taxonomy`
(`primary`, `hierarchy`, `alternates`) plus a flat `basic_category` replaces it.

`bbox` is a real struct column whose four children carry Parquet statistics
(`parquet_metadata` paths `bbox, xmin` / `bbox, xmax` / `bbox, ymin` /
`bbox, ymax`), so a bounding-box predicate prunes row groups. Row groups hold
~9,035 places, and `parquet_metadata` exposes `row_group_compressed_bytes`, which
is how D1 accounts bytes transferred without a DuckDB HTTP byte counter.

## Commands

| Step | Command |
| --- | --- |
| schema + pruning estimate | `"$PY" tools/pack_research/probe_schema.py` |
| row-group spatial index (footers only) | `"$PY" tools/pack_research/rg_index.py` |
| byte-budget projection per city | `"$PY" tools/pack_research/budget.py` |
| measure all city × niche cells | `"$PY" tools/pack_research/measure.py` |
| gate arithmetic and verdict | `"$PY" tools/pack_research/summarize.py` |
| post-hoc duplicate split by distance | `"$PY" tools/pack_research/posthoc_dedupe.py` |
| enrichment yield sample | `"$PY" tools/pack_research/enrichment_sample.py` |
| build the Ahmedabad pack prototype | `"$PY" tools/pack_research/build_pack.py` |
| project pack sizes for ten metros | `"$PY" tools/pack_research/project_sizes.py` |
| prove FTS5 / R\*Tree in the app's SQLite | `dart run tools/pack_research/fts_check.dart` |

Each script caches its downloads in `cache/`, so a rerun is cheap. `measure.py`
must be imported from inside this directory (`cd tools/pack_research` first),
because the other scripts import its helpers.
