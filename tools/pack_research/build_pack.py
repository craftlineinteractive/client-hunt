"""Build one real city pack prototype (Ahmedabad, 12 measured niches).

Writes `out/ahmedabad.pack.sqlite` (gitignored) plus a size report on stdout.
The pack schema is documented in `docs/engine/D1_PACK_AND_DELIVERY.md`.

Run:
    py -3 tools/pack_research/build_pack.py
"""

from __future__ import annotations

import gzip
import json
import os
import shutil
import sqlite3
import unicodedata

import duckdb

from measure import CACHE, HERE, NICHES, registrable

OUT = os.path.join(HERE, "out")
PACK = os.path.join(OUT, "ahmedabad.pack.sqlite")
RELEASE = "2026-11-18.0"


def fold(value: str) -> str:
    """Lower + Latin diacritic fold, mirroring the app's SavedQueryEngine.foldText."""
    if not value:
        return ""
    decomposed = unicodedata.normalize("NFKD", value.lower())
    return "".join(c for c in decomposed if not unicodedata.combining(c))


NICHE_SQL = " OR ".join(f"({p})" for p in NICHES.values())
NICHE_CASE = " ".join(
    [f"WHEN {pred} THEN '{name}'" for name, pred in NICHES.items()]
)

SCHEMA = """
CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL);

CREATE TABLE places (
  id             TEXT PRIMARY KEY,
  niche          TEXT NOT NULL,
  name           TEXT NOT NULL,
  name_fold      TEXT NOT NULL,
  search_text    TEXT NOT NULL,
  basic_category TEXT,
  taxonomy       TEXT,
  address        TEXT,
  locality       TEXT,
  postcode       TEXT,
  lat            REAL,
  lon            REAL,
  phone          TEXT,
  phone_digits   TEXT,
  email          TEXT,
  website        TEXT,
  website_domain TEXT,
  socials        TEXT,
  confidence     REAL,
  operating_status TEXT,
  source_dataset TEXT,
  source_license TEXT
);

CREATE VIRTUAL TABLE places_rtree USING rtree(
  id, min_lat, max_lat, min_lon, max_lon
);
"""


def build() -> dict:
    os.makedirs(OUT, exist_ok=True)
    if os.path.exists(PACK):
        os.remove(PACK)

    con = duckdb.connect()
    slice_path = os.path.join(CACHE, "city=ahmedabad.parquet")
    rows = con.execute(
        f"""
        SELECT id,
               CASE {NICHE_CASE} END AS niche,
               names.primary,
               basic_category,
               array_to_string(taxonomy.hierarchy, ' > '),
               addresses[1].freeform,
               addresses[1].locality,
               addresses[1].postcode,
               (bbox.ymin + bbox.ymax) / 2 AS lat,
               (bbox.xmin + bbox.xmax) / 2 AS lon,
               phones[1], emails[1], websites[1], socials,
               confidence, operating_status,
               sources[1].dataset, sources[1].license
        FROM '{slice_path}'
        WHERE ({NICHE_SQL})
          AND (operating_status IS NULL
               OR operating_status NOT IN ('permanently_closed','temporarily_closed'))
        """
    ).fetchall()

    all_places = con.execute(f"SELECT count(*) FROM '{slice_path}'").fetchone()[0]
    niche_places = len(rows)

    db = sqlite3.connect(PACK)
    db.executescript(SCHEMA)
    insert = []
    for (pid, niche, name, basic, taxo, addr, locality, postcode, lat, lon,
         phone, email, website, socials, conf, status, dataset, lic) in rows:
        name = name or ""
        text = " ".join(x for x in (name, basic or "", locality or "", addr or "") if x)
        digits = "".join(ch for ch in (phone or "") if ch.isdigit())[-10:]
        insert.append((
            pid, niche, name, fold(name), fold(text), basic, taxo, addr, locality,
            postcode, lat, lon, phone, digits or None, email, website,
            registrable(website) if website else None,
            json.dumps(socials) if socials else None, conf, status, dataset, lic,
        ))

    db.executemany(
        "INSERT INTO places VALUES (" + ",".join("?" * 22) + ")", insert
    )
    db.executemany(
        "INSERT INTO places_rtree VALUES (?,?,?,?,?)",
        [(i + 1, r[10], r[10], r[11], r[11]) for i, r in enumerate(insert)],
    )
    db.execute(
        "CREATE VIRTUAL TABLE places_fts USING fts5("
        "name_fold, search_text, content='places', content_rowid='rowid')"
    )
    db.execute("INSERT INTO places_fts(places_fts) VALUES('rebuild')")
    db.execute("CREATE INDEX idx_places_niche ON places(niche)")
    db.execute("CREATE INDEX idx_places_phone ON places(phone_digits)")
    db.execute("CREATE INDEX idx_places_domain ON places(website_domain)")

    licenses = sorted({(r[16] or "", r[17] or "") for r in rows})
    meta = {
        "release_id": RELEASE,
        "schema_version": "2.0.0",
        "theme": "places",
        "type": "place",
        "city": "ahmedabad",
        "bbox": "72.45,22.90,72.68,23.13",
        "niches": "|".join(NICHES.keys()),
        "attribution": "Overture Maps Foundation — https://docs.overturemaps.org/attribution/",
        "source_datasets": ",".join(sorted({r[16] or "" for r in rows})),
        "source_licenses": json.dumps(licenses),
        "built_by": "tools/pack_research/build_pack.py",
    }
    db.executemany("INSERT INTO meta VALUES (?,?)", list(meta.items()))
    db.commit()
    db.execute("VACUUM")
    db.commit()
    db.close()

    raw = os.path.getsize(PACK)
    gz_path = PACK + ".gz"
    with open(PACK, "rb") as src, gzip.open(gz_path, "wb", compresslevel=9) as dst:
        shutil.copyfileobj(src, dst)
    gz = os.path.getsize(gz_path)

    report = {
        "places_in_box": all_places,
        "pack_rows": niche_places,
        "sqlite_bytes": raw,
        "gzip_bytes": gz,
        "bytes_per_place_raw": round(raw / niche_places, 1),
        "bytes_per_place_gzip": round(gz / niche_places, 1),
    }
    print(json.dumps(report, indent=2))
    return report


if __name__ == "__main__":
    build()
