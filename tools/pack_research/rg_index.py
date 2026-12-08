"""Build a row-group spatial index for Overture places (metadata only).

Reads only Parquet footers (a few MB per file) and writes
`cache/rg_index.parquet` with one row per (file, row group): compressed bytes
and the bbox statistics. Also writes `cache/places_files.txt` with the 16 object
paths for the pinned release.

Run:
    py -3 tools/pack_research/rg_index.py
"""

from __future__ import annotations

import os
import re
import urllib.error
import urllib.request

import duckdb

RELEASE = "2026-11-18.0"
BUCKET = "https://overturemaps-us-west-2.s3.us-west-2.amazonaws.com/"
PREFIX = f"release/{RELEASE}/theme=places/type=place/"
HERE = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(HERE, "cache")
UA = "ClientHunt-D1-research/1.0"


def list_places_files() -> list[str]:
    """The 16 partition keys, from one S3 ListObjectsV2 request."""
    out = os.path.join(CACHE, "places_files.txt")
    if os.path.exists(out):
        keys = [k.strip() for k in open(out) if k.strip()]
        if keys:
            return keys
    url = f"{BUCKET}?list-type=2&max-keys=100&prefix={PREFIX.replace('=', '%3D')}"
    req = urllib.request.Request(url, headers={"User-Agent": UA})
    with urllib.request.urlopen(req, timeout=60) as resp:
        body = resp.read().decode("utf-8")
    keys = re.findall(r"<Key>(.*?)</Key>", body)
    if len(keys) != 16:
        raise SystemExit(f"expected 16 place files, got {len(keys)}")
    with open(out, "w") as fh:
        fh.write("\n".join(keys) + "\n")
    return keys


def build(con: duckdb.DuckDBPyConnection, keys: list[str]) -> str:
    dest = os.path.join(CACHE, "rg_index.parquet")
    parts = []
    for key in keys:
        url = BUCKET + key
        parts.append(
            f"""
            SELECT '{key.split('/')[-1]}' AS file,
                   row_group_id,
                   max(row_group_compressed_bytes) AS rg_bytes,
                   max(CASE WHEN replace(path_in_schema,' ','') = 'bbox,xmin'
                            THEN try_cast(stats_min AS DOUBLE) END) AS xmin,
                   max(CASE WHEN replace(path_in_schema,' ','') = 'bbox,xmax'
                            THEN try_cast(stats_max AS DOUBLE) END) AS xmax,
                   max(CASE WHEN replace(path_in_schema,' ','') = 'bbox,ymin'
                            THEN try_cast(stats_min AS DOUBLE) END) AS ymin,
                   max(CASE WHEN replace(path_in_schema,' ','') = 'bbox,ymax'
                            THEN try_cast(stats_max AS DOUBLE) END) AS ymax
            FROM parquet_metadata('{url}')
            GROUP BY row_group_id
            """
        )
        print(f"  footer {key.split('/')[-1][:24]}…", flush=True)
    sql = "\nUNION ALL\n".join(parts)
    con.execute(f"COPY ({sql}) TO '{dest}' (FORMAT parquet)")
    return dest


if __name__ == "__main__":
    os.makedirs(CACHE, exist_ok=True)
    con = duckdb.connect()
    con.execute("INSTALL httpfs; LOAD httpfs;")
    index = build(con, list_places_files())
    n, gb = con.execute(
        f"SELECT count(*), sum(rg_bytes)/1e9 FROM '{index}'"
    ).fetchone()
    print(f"row groups: {n:,}   compressed dataset: {gb:.3f} GB")
    print(f"wrote {index}")
