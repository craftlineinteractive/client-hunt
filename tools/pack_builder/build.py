"""Build ClientHunt city packs from the pinned Overture release.

One read-only SQLite database per city, gzipped, plus a manifest with hashes.
The output of this script is **not committed**: real Overture rows must never
enter the repository (PACK_FORMAT.md §1). Only the manifest and a small fictional
fixture pack are versioned.

Run:

    python tools/pack_builder/build.py --all
    python tools/pack_builder/build.py --city ahmedabad --variant B
    python tools/pack_builder/build.py --fixture

Determinism: rows are sorted before insert, ``build_date`` comes from the config
rather than the clock, the database is ``VACUUM``-ed, and the gzip header is
stripped of its timestamp and filename. Two runs at the same builder version with
the same SQLite version produce byte-identical files.
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import os
import shutil
import sqlite3
import sys
from typing import Any, Iterable

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)

import classify  # noqa: E402
import fold as fold_mod  # noqa: E402
import taxonomy  # noqa: E402

CONFIG_PATH = os.path.join(HERE, "config.json")
RESEARCH_CACHE = os.path.join(ROOT, "tools", "pack_research", "cache")
#: The builder's own cache, so it never depends on which columns a research run
#: happened to keep. Gitignored.
BUILDER_CACHE = os.path.join(HERE, "cache")

#: Every column a pack needs, selected in the fetch step.
FULL_SELECT = """
    id, confidence, websites, emails, socials, phones, operating_status,
    basic_category, taxonomy, names, sources, bbox, addresses
"""

ATTRIBUTION = (
    "Contains data from Overture Maps Foundation, licensed under "
    "CDLA-Permissive-2.0. https://docs.overturemaps.org/attribution/"
)

LICENCE_NOTICES: dict[str, str] = {
    "CDLA-Permissive-2.0": (
        "Contains data from Overture Maps Foundation, licensed under "
        "CDLA-Permissive-2.0."
    ),
    "Apache-2.0": (
        "Contains data from Foursquare, licensed under the Apache License, "
        "Version 2.0. See the NOTICE file distributed with this work."
    ),
    "CC0-1.0": "Contains data from AllThePlaces, dedicated to the public domain.",
}

SCHEMA = """
PRAGMA user_version = {version};

CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);

CREATE TABLE niches (
  niche_id  INTEGER PRIMARY KEY,
  name      TEXT NOT NULL,
  name_fold TEXT NOT NULL
);

CREATE TABLE places (
  id               INTEGER PRIMARY KEY,
  overture_id      TEXT NOT NULL,
  name             TEXT NOT NULL,
  name_fold        TEXT NOT NULL,
  search_text      TEXT NOT NULL,
  niche_id         INTEGER NOT NULL REFERENCES niches(niche_id),
  taxonomy_primary TEXT NOT NULL DEFAULT '',
  street           TEXT NOT NULL DEFAULT '',
  area             TEXT NOT NULL DEFAULT '',
  locality         TEXT NOT NULL DEFAULT '',
  region           TEXT NOT NULL DEFAULT '',
  postcode         TEXT NOT NULL DEFAULT '',
  country          TEXT NOT NULL DEFAULT '',
  lat              REAL NOT NULL,
  lon              REAL NOT NULL,
  confidence       REAL,
  operating_status TEXT,
  source_dataset   TEXT NOT NULL DEFAULT '',
  source_license   TEXT NOT NULL DEFAULT ''
);

CREATE TABLE contacts (
  place_id                  INTEGER NOT NULL REFERENCES places(id),
  kind                      TEXT NOT NULL,
  value                     TEXT NOT NULL,
  e164                      TEXT,
  phone_kind                TEXT,
  email_class               TEXT,
  email_domain_matches_site INTEGER,
  position                  INTEGER NOT NULL
);

CREATE TABLE links (
  place_id          INTEGER NOT NULL REFERENCES places(id),
  kind              TEXT NOT NULL,
  url               TEXT NOT NULL,
  class             TEXT NOT NULL,
  registrable_domain TEXT NOT NULL DEFAULT '',
  position          INTEGER NOT NULL
);
"""

TOKENS = """
CREATE TABLE place_tokens (
  token    TEXT NOT NULL,
  place_id INTEGER NOT NULL REFERENCES places(id)
);
"""


def load_config() -> dict[str, Any]:
    with open(CONFIG_PATH, encoding="utf-8") as handle:
        return json.load(handle)


def sha256_file(path: str) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def gzip_deterministic(raw_path: str, gz_path: str, level: int) -> None:
    """gzip with no timestamp and no embedded filename."""
    with open(raw_path, "rb") as src, open(gz_path, "wb") as dst:
        with gzip.GzipFile(
            filename="", mode="wb", fileobj=dst, compresslevel=level, mtime=0
        ) as gz:
            shutil.copyfileobj(src, gz)


# --------------------------------------------------------------------------
# Row loading
# --------------------------------------------------------------------------


def _as_list(value: Any) -> list[Any]:
    if value is None:
        return []
    if isinstance(value, (list, tuple)):
        return list(value)
    if isinstance(value, str):
        return [value]
    return [value]


def _social_url(item: Any) -> str:
    if isinstance(item, dict):
        return str(item.get("url") or "")
    return str(item or "")


def _slice_path(city_id: str) -> str | None:
    """The best available slice: the builder's own first, then the research one."""
    for base in (BUILDER_CACHE, RESEARCH_CACHE):
        candidate = os.path.join(base, f"city={city_id}.parquet")
        if os.path.exists(candidate):
            return candidate
    return None


def _duckdb():
    try:
        import duckdb  # noqa: PLC0415 - optional, only for real builds

        return duckdb
    except ImportError as exc:  # pragma: no cover
        raise SystemExit("duckdb is required to build real packs") from exc


def fetch_city(city: dict[str, Any]) -> str:
    """Copy one city's Overture slice into the builder cache with every column.

    The D1 research slices are not all usable: several were written without the
    address column, and a pack without streets or localities is a worse pack. The
    builder therefore keeps its own thin slice per city rather than inheriting
    whatever columns a measurement run happened to keep.
    """
    os.makedirs(BUILDER_CACHE, exist_ok=True)
    dest = os.path.join(BUILDER_CACHE, f"city={city['id']}.parquet")
    if os.path.exists(dest):
        return dest

    duckdb = _duckdb()
    con = duckdb.connect()
    con.execute("INSTALL httpfs; LOAD httpfs;")
    con.execute("SET threads=4")
    keys_path = os.path.join(RESEARCH_CACHE, "places_files.txt")
    with open(keys_path, encoding="utf-8") as handle:
        keys = [line.strip() for line in handle if line.strip()]
    urls = ",".join(
        f"'https://overturemaps-us-west-2.s3.us-west-2.amazonaws.com/{key}'"
        for key in keys
    )
    x0, y0, x1, y1 = city["bbox"]
    print(f"  fetching {city['id']} …", flush=True)
    con.execute(
        f"""
        COPY (
          SELECT {FULL_SELECT} FROM read_parquet([{urls}])
          WHERE bbox.xmin <= {x1} AND bbox.xmax >= {x0}
            AND bbox.ymin <= {y1} AND bbox.ymax >= {y0}
        ) TO '{dest}' (FORMAT parquet)
        """
    )
    return dest


def load_rows_from_cache(city_id: str) -> list[dict[str, Any]]:
    """Read one city's cached Overture slice.

    Handles a slice without the address column by storing empty address parts,
    which keeps the build honest rather than inventing values. Run `--fetch` to
    get a slice with addresses.
    """
    slice_path = _slice_path(city_id)
    if slice_path is None:
        raise SystemExit(
            f"missing cache slice for {city_id}\n"
            "Run `python tools/pack_builder/build.py --fetch` first."
        )

    con = _duckdb().connect()
    columns = {
        row[0]
        for row in con.execute(
            f"DESCRIBE SELECT * FROM '{slice_path}'"
        ).fetchall()
    }
    has_addresses = "addresses" in columns
    street = "addresses[1].freeform" if has_addresses else "''"
    locality = "addresses[1].locality" if has_addresses else "''"
    region = "addresses[1].region" if has_addresses else "''"
    postcode = "addresses[1].postcode" if has_addresses else "''"
    country = "addresses[1].country" if has_addresses else "''"

    rows = con.execute(
        f"""
        SELECT id,
               {taxonomy.niche_case()} AS niche_id,
               names.primary,
               coalesce(taxonomy.primary, ''),
               coalesce({street}, ''),
               coalesce({locality}, ''),
               coalesce({region}, ''),
               coalesce({postcode}, ''),
               coalesce({country}, ''),
               (bbox.ymin + bbox.ymax) / 2 AS lat,
               (bbox.xmin + bbox.xmax) / 2 AS lon,
               phones, emails, websites, socials,
               confidence, operating_status,
               coalesce(sources[1].dataset, ''),
               coalesce(sources[1].license, '')
        FROM '{slice_path}'
        WHERE ({taxonomy.niche_sql()})
          AND (operating_status IS NULL
               OR operating_status NOT IN ('permanently_closed','temporarily_closed'))
        """
    ).fetchall()

    out: list[dict[str, Any]] = []
    for (pid, niche_id, name, taxo, street, locality, region, postcode,
         country, lat, lon, phones, emails, websites, socials, confidence,
         status, dataset, licence) in rows:
        out.append(
            {
                "overture_id": pid,
                "niche_id": niche_id,
                "name": name or "",
                "taxonomy_primary": taxo or "",
                "street": street or "",
                "area": "",
                "locality": locality or "",
                "region": region or "",
                "postcode": postcode or "",
                "country": country or "",
                "lat": float(lat) if lat is not None else 0.0,
                "lon": float(lon) if lon is not None else 0.0,
                "phones": [str(p) for p in _as_list(phones) if p],
                "emails": [str(e) for e in _as_list(emails) if e],
                "websites": [str(w) for w in _as_list(websites) if w],
                "socials": [u for u in (_social_url(s) for s in _as_list(socials)) if u],
                "confidence": float(confidence) if confidence is not None else None,
                "operating_status": status,
                "source_dataset": dataset or "",
                "source_license": licence or "",
            }
        )
    return out


def load_rows_from_json(path: str) -> list[dict[str, Any]]:
    """Load rows from a JSON file, used by the fixture and the tests."""
    with open(path, encoding="utf-8") as handle:
        raw = json.load(handle)
    rows: list[dict[str, Any]] = []
    for item in raw:
        row = dict(item)
        for key in ("phones", "emails", "websites", "socials"):
            row[key] = [str(v) for v in row.get(key, []) if v]
        row.setdefault("area", "")
        rows.append(row)
    return rows


# --------------------------------------------------------------------------
# Pack writing
# --------------------------------------------------------------------------


def _prepare(row: dict[str, Any]) -> dict[str, Any]:
    """Fold, classify and normalise one Overture row."""
    name = row["name"] or ""
    name_fold = fold_mod.fold(name)
    search_text = fold_mod.fold_text(
        name,
        row.get("taxonomy_primary", ""),
        row.get("locality", ""),
        row.get("street", ""),
    )

    own_domain = ""
    link_rows: list[tuple[str, str, str, str, int]] = []
    for position, url in enumerate(row.get("websites", [])):
        klass = classify.website_class(url)
        if klass == "own" and not own_domain:
            own_domain = classify.registrable_domain(url)
        link_rows.append(
            (
                "social" if klass == "social" else "website",
                url,
                klass,
                classify.registrable_domain(url),
                position,
            )
        )
    for position, url in enumerate(row.get("socials", [])):
        if classify.website_class(url) == "own":
            continue  # a business homepage listed under socials is not social
        link_rows.append(
            (
                "social",
                url,
                "social",
                classify.registrable_domain(url),
                len(link_rows) + position,
            )
        )

    contact_rows: list[tuple[str, str, str | None, str | None, str | None, int | None, int]] = []
    for position, phone in enumerate(row.get("phones", [])):
        parsed = classify.normalise_phone(phone)
        if parsed is None:
            continue  # unparseable numbers are dropped, never stored
        e164, kind, _digits = parsed
        contact_rows.append(("phone", e164, e164, kind, None, None, position))
    for position, email in enumerate(row.get("emails", [])):
        klass = classify.email_class(email, own_domain)
        if klass is None:
            continue
        value = email.strip().lower()
        matches = 0
        domain = classify.registrable_domain(value.rpartition("@")[2])
        if own_domain and domain == own_domain:
            matches = 1
        contact_rows.append(
            ("email", value, None, None, klass, matches, position)
        )

    return {
        "row": row,
        "name_fold": name_fold,
        "search_text": search_text,
        "contact_rows": contact_rows,
        "link_rows": link_rows,
    }


#: Which variants carry an FTS5 index, over which columns, with which options.
#:
#: `search_text` already begins with the folded name, so indexing `name_fold`
#: beside it stores the same tokens twice — E and F drop that duplicate.
#: `detail=none, columnsize=0` then also drops token positions and the per-column
#: size table, which is safe because the engine AND-s single words and never asks
#: for a phrase.
_FTS_COLUMNS = "search_text"
_FTS_FULL_COLUMNS = "name_fold, search_text"
FTS_VARIANTS = {"A", "C", "E", "F", "G"}


def _fts_definition(variant: str) -> str:
    columns = "search_text" if variant in {"E", "F", "G"} else _FTS_FULL_COLUMNS
    options = ""
    if variant in {"F", "G"}:
        options = ", detail=none, columnsize=0"
    return (
        "CREATE VIRTUAL TABLE places_fts USING fts5("
        f"{columns}, content='places', content_rowid='rowid'{options})"
    )


def _variant_sql(variant: str) -> list[str]:
    variant = variant.upper()
    if variant not in {"A", "B", "C", "D", "E", "F", "G"}:
        raise SystemExit(f"unknown variant {variant!r}; use A–G")
    statements = ["CREATE INDEX idx_places_niche ON places(niche_id)"]
    if variant in {"A", "B"}:
        statements.append(
            "CREATE VIRTUAL TABLE places_rtree USING rtree("
            "id, min_lat, max_lat, min_lon, max_lon)"
        )
    else:
        statements.append("CREATE INDEX idx_places_lat ON places(lat, lon)")
    if variant in FTS_VARIANTS:
        statements.append(_fts_definition(variant))
    if variant in {"B", "D"}:
        # The table itself is created before the inserts; only the index is here.
        statements.append(
            "CREATE INDEX idx_tokens_token ON place_tokens(token, place_id)"
        )
    # G drops the name index: FTS answers every query the app issues, and the
    # LIKE fallback is only reached for punctuation-only input.
    if variant != "G":
        statements.append("CREATE INDEX idx_places_name ON places(name_fold)")
    statements.append("CREATE INDEX idx_contacts_phone ON contacts(value)")
    return statements


def write_pack(
    rows: Iterable[dict[str, Any]],
    *,
    out_path: str,
    config: dict[str, Any],
    city: dict[str, Any],
    niche_ids: list[int],
    variant: str = "A",
) -> dict[str, Any]:
    """Write one pack and return its measured facts."""
    prepared = [_prepare(row) for row in rows]
    prepared.sort(
        key=lambda item: (
            item["row"]["niche_id"],
            item["name_fold"],
            str(item["row"]["overture_id"]),
        )
    )

    if os.path.exists(out_path):
        os.remove(out_path)

    db = sqlite3.connect(out_path)
    db.execute(f"PRAGMA page_size = {config['sqlite_page_size']}")
    db.executescript(SCHEMA.format(version=config["pack_format_version"]))
    if variant.upper() in {"B", "D"}:
        db.executescript(TOKENS)

    db.executemany(
        "INSERT INTO niches(niche_id, name, name_fold) VALUES (?,?,?)",
        [
            (n.id, n.name, fold_mod.fold(n.name))
            for n in taxonomy.NICHES
            if n.id in niche_ids
        ],
    )

    places: list[tuple[Any, ...]] = []
    contacts: list[tuple[Any, ...]] = []
    links: list[tuple[Any, ...]] = []
    tokens: list[tuple[str, int]] = []
    place_id = 0
    for item in prepared:
        place_id += 1
        row = item["row"]
        places.append(
            (
                place_id,
                str(row["overture_id"]),
                row["name"],
                item["name_fold"],
                item["search_text"],
                row["niche_id"],
                row.get("taxonomy_primary", ""),
                row.get("street", ""),
                row.get("area", ""),
                row.get("locality", ""),
                row.get("region", ""),
                row.get("postcode", ""),
                row.get("country", ""),
                row["lat"],
                row["lon"],
                row.get("confidence"),
                row.get("operating_status"),
                row.get("source_dataset", ""),
                row.get("source_license", ""),
            )
        )
        for kind, value, e164, phone_kind, klass, matches, position in item["contact_rows"]:
            contacts.append(
                (place_id, kind, value, e164, phone_kind, klass, matches, position)
            )
        for kind, url, klass, domain, position in item["link_rows"]:
            links.append((place_id, kind, url, klass, domain, position))
        if variant.upper() in {"B", "D"}:
            for token in sorted(set(item["name_fold"].split())):
                if token:
                    tokens.append((token, place_id))

    db.executemany(
        "INSERT INTO places VALUES (" + ",".join("?" * 19) + ")", places
    )
    db.executemany(
        "INSERT INTO contacts VALUES (?,?,?,?,?,?,?,?)", contacts
    )
    db.executemany(
        "INSERT INTO links VALUES (?,?,?,?,?,?)", links
    )
    if tokens:
        db.executemany("INSERT INTO place_tokens VALUES (?,?)", tokens)

    for statement in _variant_sql(variant):
        db.execute(statement)
    if variant.upper() in {"A", "B"}:
        db.execute(
            "INSERT INTO places_rtree SELECT id, lat, lat, lon, lon FROM places"
        )
    if variant.upper() in FTS_VARIANTS:
        db.execute("INSERT INTO places_fts(places_fts) VALUES('rebuild')")

    datasets = sorted({row[17] for row in places if row[17]})
    licences = sorted({row[18] for row in places if row[18]})
    notices = [
        {"dataset": dataset, "license": licence, "notice": LICENCE_NOTICES[licence]}
        for licence in licences
        for dataset in datasets
        if licence in LICENCE_NOTICES
    ]
    missing = [licence for licence in licences if licence not in LICENCE_NOTICES]
    if missing:
        raise SystemExit(
            f"no attribution registered for licence(s) {missing}; "
            "add the notice before writing a pack (PACK_FORMAT.md §4)"
        )

    meta = {
        "pack_format_version": str(config["pack_format_version"]),
        "city_id": city["id"],
        "city_name": city["name"],
        "overture_release_id": config["overture_release_id"],
        "build_date": config["build_date"],
        "builder_version": config["builder_version"],
        "bbox": ",".join(f"{v}" for v in city["bbox"]),
        "license_notices": json.dumps(notices, sort_keys=True),
        "attribution_text": ATTRIBUTION,
        "source_datasets": json.dumps(datasets),
        "row_count_places": str(len(places)),
        "row_count_contacts": str(len(contacts)),
        "row_count_links": str(len(links)),
        "niche_ids": ",".join(str(i) for i in sorted(niche_ids)),
        "index_variant": variant.upper(),
    }
    db.executemany("INSERT INTO meta(key, value) VALUES (?,?)", list(meta.items()))
    db.commit()
    db.execute("VACUUM")
    db.commit()
    db.close()

    gz_path = out_path + ".gz"
    gzip_deterministic(out_path, gz_path, config["gzip_level"])

    return {
        "city_id": city["id"],
        "city_name": city["name"],
        "row_count_places": len(places),
        "row_count_contacts": len(contacts),
        "row_count_links": len(links),
        "bytes_db": os.path.getsize(out_path),
        "bytes_gz": os.path.getsize(gz_path),
        "sha256_db": sha256_file(out_path),
        "sha256_gz": sha256_file(gz_path),
        "variant": variant.upper(),
        "niche_ids": sorted(niche_ids),
        "db_path": out_path,
        "gz_path": gz_path,
    }


def build_manifest(
    entries: list[dict[str, Any]], config: dict[str, Any], out_dir: str
) -> str:
    manifest = {
        "pack_format_version": config["pack_format_version"],
        "overture_release_id": config["overture_release_id"],
        "build_date": config["build_date"],
        "builder_version": config["builder_version"],
        "attribution_text": ATTRIBUTION,
        "license_notices": [
            {"license": licence, "notice": notice}
            for licence, notice in LICENCE_NOTICES.items()
        ],
        "total_bytes_gz": sum(e["bytes_gz"] for e in entries),
        "cities": sorted(
            [
                {
                    "city_id": e["city_id"],
                    "city_name": e["city_name"],
                    "asset": os.path.basename(e["gz_path"]),
                    "sha256_gz": e["sha256_gz"],
                    "sha256_db": e["sha256_db"],
                    "bytes_gz": e["bytes_gz"],
                    "bytes_db": e["bytes_db"],
                    "row_count_places": e["row_count_places"],
                    "niche_ids": e["niche_ids"],
                }
                for e in entries
            ],
            key=lambda c: c["city_id"],
        ),
    }
    path = os.path.join(out_dir, "manifest.json")
    with open(path, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(manifest, handle, indent=2, sort_keys=True)
        handle.write("\n")
    return path


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--city", action="append", default=[])
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--variant", default="A")
    parser.add_argument("--out", default="")
    parser.add_argument("--rows", default="", help="JSON rows instead of the cache")
    parser.add_argument("--fixture", action="store_true")
    parser.add_argument("--fetch", action="store_true", help="refresh the builder cache")
    parser.add_argument("--no-manifest", action="store_true")
    args = parser.parse_args(argv)

    config = load_config()
    out_dir = args.out or (
        os.path.join(ROOT, config["fixture_dir"])
        if args.fixture
        else os.path.join(ROOT, config["assets_dir"])
    )
    os.makedirs(out_dir, exist_ok=True)

    if args.fixture:
        fixture = os.path.join(HERE, "fixture_rows.json")
        rows = load_rows_from_json(fixture)
        city = {"id": "ahmedabad", "name": "Ahmedabad", "bbox": [72.45, 22.90, 72.68, 23.13]}
        result = write_pack(
            rows,
            out_path=os.path.join(out_dir, "pack_fixture_ahmedabad.db"),
            config=config,
            city=city,
            niche_ids=sorted({r["niche_id"] for r in rows}),
            variant=args.variant,
        )
        os.remove(result["db_path"])  # fixtures ship gzipped only
        print(json.dumps({k: v for k, v in result.items() if not k.endswith("_path")}, indent=2))
        return 0

    if args.rows:
        rows = load_rows_from_json(args.rows)
        city = {"id": "fixturecity", "name": "Fixture", "bbox": [0, 0, 0, 0]}
        result = write_pack(
            rows,
            out_path=os.path.join(out_dir, "pack_fixturecity.db"),
            config=config,
            city=city,
            niche_ids=sorted({r["niche_id"] for r in rows}),
            variant=args.variant,
        )
        print(json.dumps({k: v for k, v in result.items() if not k.endswith("_path")}, indent=2))
        return 0

    wanted = config["cities"] if args.all else [
        c for c in config["cities"] if c["id"] in set(args.city)
    ]
    if not wanted:
        parser.error("pass --all, --city <id>, --fixture or --rows")

    if args.fetch:
        for city in wanted:
            fetch_city(city)
        if not args.all and not args.city:
            return 0

    niche_ids = [n.id for n in taxonomy.NICHES]
    entries: list[dict[str, Any]] = []
    for city in wanted:
        print(f"building {city['id']} …", flush=True)
        rows = load_rows_from_cache(city["id"])
        if not rows:
            print(f"  no rows for {city['id']}; skipped", flush=True)
            continue
        result = write_pack(
            rows,
            out_path=os.path.join(out_dir, f"pack_{city['id']}.db"),
            config=config,
            city=city,
            niche_ids=niche_ids,
            variant=args.variant,
        )
        print(
            f"  {result['row_count_places']:,} places, "
            f"{result['bytes_db'] / 1e6:.1f} MB → {result['bytes_gz'] / 1e6:.1f} MB",
            flush=True,
        )
        # The unpacked database is an intermediate file. Leaving it beside the
        # gzip puts both in the APK, which doubles the bundled size for nothing.
        os.remove(result["db_path"])
        entries.append(result)

    if entries and not args.no_manifest:
        path = build_manifest(entries, config, out_dir)
        total = sum(e["bytes_gz"] for e in entries)
        print(f"manifest: {path} ({total / 1e6:.1f} MB across {len(entries)} packs)")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
