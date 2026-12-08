"""Live schema discovery for Overture Maps `places` (theme=places, type=place).

Prints the DuckDB DESCRIBE for the remote Parquet, reports the bbox struct
availability, and estimates how many bytes a city bbox scan would transfer by
summing `row_group_compressed_bytes` over row groups whose bbox statistics
intersect the box. Footer metadata only; no row data is read or stored.

Run:
    py -3 tools/pack_research/probe_schema.py
"""

from __future__ import annotations

import duckdb

RELEASE = "2026-11-18.0"
BASE = (
    "https://overturemaps-us-west-2.s3.us-west-2.amazonaws.com/release/"
    f"{RELEASE}/theme=places/type=place"
)
FILES = [
    "part-00000-047b6c4a-e1ce-54ab-895f-b2ed88289785-c000.zstd.parquet",
    "part-00001-43e455e5-5fd3-50ee-8b56-2de40da4223e-c000.zstd.parquet",
    "part-00002-5783d80c-d44a-5845-9057-3a390c0a2b3e-c000.zstd.parquet",
    "part-00003-819c3e38-54b8-53cb-b676-a8318c3f9b7f-c000.zstd.parquet",
    "part-00004-cd979973-cf92-5383-bf70-42e3e6ba5c1e-c000.zstd.parquet",
    "part-00005-e25dbd2b-28db-5594-82f8-cca5ca9a3f2e-c000.zstd.parquet",
    "part-00006-3cb3a8eb-4879-578b-acd8-c6dae0f9a3b1-c000.zstd.parquet",
    "part-00007-fa22485f-2128-52ce-bbc1-4c010dbb5e0a-c000.zstd.parquet",
    "part-00008-3972a0db-2f93-5266-8a35-71ba7a2c6e4d-c000.zstd.parquet",
    "part-00009-aeaae0a1-8377-5edc-acf8-99bee2b0a4bb-c000.zstd.parquet",
    "part-00010-0439ea08-9f2d-5b61-ae2f-e0f84c1f0e04-c000.zstd.parquet",
    "part-00011-a367499a-1f46-52c6-bdd1-3e821e0c8a6b-c000.zstd.parquet",
    "part-00012-70fa83f2-eb35-577f-aac3-b8fa9f1b1c8f-c000.zstd.parquet",
    "part-00013-cd15f818-fe8e-59f7-97e0-52b5e4c8c9d1-c000.zstd.parquet",
    "part-00014-7dfad6f5-bf36-5e3f-b949-220c6b6b1f3f-c000.zstd.parquet",
    "part-00015-39b8878f-42bd-52b0-9ed0-a63bc8f4e0d1-c000.zstd.parquet",
]


def describe(con: duckdb.DuckDBPyConnection) -> None:
    url = f"{BASE}/{FILES[0]}"
    print(f"=== DESCRIBE (release {RELEASE}, theme=places, type=place) ===")
    rows = con.execute(f"DESCRIBE SELECT * FROM read_parquet('{url}')").fetchall()
    for name, dtype, *_ in rows:
        print(f"{name:<20} {dtype}")
    print()


def bbox_pruning(con: duckdb.DuckDBPyConnection, box: tuple[float, float, float, float]) -> None:
    """Bytes a bbox scan would touch, from Parquet footer statistics."""
    xmin, ymin, xmax, ymax = box
    total_all = 0
    total_hit = 0
    for fname in FILES:
        url = f"{BASE}/{fname}"
        rows = con.execute(
            f"""
            SELECT row_group_id,
                   max(row_group_compressed_bytes) AS rg_bytes,
                   max(CASE WHEN path_in_schema = 'bbox,xmin' THEN stats_min END) AS bxmin,
                   max(CASE WHEN path_in_schema = 'bbox,xmax' THEN stats_max END) AS bxmax,
                   max(CASE WHEN path_in_schema = 'bbox,ymin' THEN stats_min END) AS bymin,
                   max(CASE WHEN path_in_schema = 'bbox,ymax' THEN stats_max END) AS bymax
            FROM parquet_metadata('{url}')
            GROUP BY row_group_id
            """
        ).fetchall()
        for _rg, rg_bytes, b0, b1, b2, b3 in rows:
            all_bytes = int(rg_bytes or 0)
            total_all += all_bytes
            if None in (b0, b1, b2, b3):
                total_hit += all_bytes  # no stats: must read
                continue
            if float(b1) < xmin or float(b0) > xmax or float(b3) < ymin or float(b2) > ymax:
                continue
            total_hit += all_bytes
    print(f"=== bbox pruning for {box} ===")
    print(f"whole dataset compressed   : {total_all / 1e9:.3f} GB")
    print(f"touched by this city bbox  : {total_hit / 1e9:.3f} GB")


if __name__ == "__main__":
    con = duckdb.connect()
    con.execute("INSTALL httpfs; LOAD httpfs;")
    describe(con)
    bbox_pruning(con, (72.45, 22.90, 72.68, 23.13))  # Ahmedabad, D0 box
