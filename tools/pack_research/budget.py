"""Project the bytes a city bbox scan touches, from the row-group index.

No place rows are read: only `cache/rg_index.parquet`, built from Parquet
footers, plus a hard budget check.

Run:
    py -3 tools/pack_research/budget.py
"""

from __future__ import annotations

import os

import duckdb

HERE = os.path.dirname(os.path.abspath(__file__))
INDEX = os.path.join(HERE, "cache", "rg_index.parquet")

# (name, lon_min, lat_min, lon_max, lat_max) — fixed in D1_MEASUREMENT_PLAN.md
CITIES = [
    ("ahmedabad", 72.45, 22.90, 72.68, 23.13),
    ("mumbai", 72.77, 18.89, 73.02, 19.27),
    ("delhi", 76.84, 28.40, 77.35, 28.88),
    ("bengaluru", 77.45, 12.83, 77.75, 13.14),
    ("pune", 73.73, 18.42, 73.98, 18.65),
    ("surat", 72.72, 21.08, 72.95, 21.28),
    ("vadodara", 73.10, 22.25, 73.28, 22.38),
    ("rajkot", 70.72, 22.22, 70.88, 22.38),
    ("jaipur", 75.70, 26.82, 75.92, 27.02),
    ("hyderabad", 78.30, 17.25, 78.60, 17.55),
]

BUDGET_GB = 3.0


def main() -> None:
    con = duckdb.connect()
    total_all = con.execute(f"SELECT sum(rg_bytes) FROM '{INDEX}'").fetchone()[0]
    print(f"whole dataset (compressed): {total_all / 1e9:.3f} GB")
    print()
    print(f"{'city':<11}{'row groups':>11}{'touch GB':>10}{'% of data':>11}")
    running = 0.0
    rows = []
    for name, x0, y0, x1, y1 in CITIES:
        touched, rgs = con.execute(
            f"""
            SELECT coalesce(sum(rg_bytes), 0), count(*)
            FROM '{INDEX}'
            WHERE xmin IS NULL OR ymin IS NULL OR xmax IS NULL OR ymax IS NULL
               OR NOT (xmax < {x0} OR xmin > {x1} OR ymax < {y0} OR ymin > {y1})
            """
        ).fetchone()
        running += touched
        rows.append((name, rgs, touched))
        print(
            f"{name:<11}{rgs:>11,}{touched / 1e9:>10.3f}"
            f"{100 * touched / total_all:>10.1f}%"
        )
    print()
    print(f"total if every city is fetched: {running / 1e9:.3f} GB")
    cached = os.path.join(HERE, "cache", "city=ahmedabad.parquet")
    if os.path.exists(cached):
        print("ahmedabad slice already cached, so it is paid for once")
    if running / 1e9 > BUDGET_GB:
        over = running / 1e9 - BUDGET_GB
        print(f"OVER BUDGET by {over:.3f} GB — plan the cut before downloading")
    else:
        print(f"within the {BUDGET_GB:.0f} GB budget")


if __name__ == "__main__":
    main()
