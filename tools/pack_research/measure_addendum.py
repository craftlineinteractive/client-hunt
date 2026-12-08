"""D2 addendum: measure Chennai and Kolkata with the D1 definitions.

Reuses `measure.py` unchanged so the definitions are byte-for-byte the D1 ones
(see the addendum appended to `docs/engine/D1_MEASUREMENT_PLAN.md`). Writes
aggregated rows to `docs/engine/data/d1_cells_addendum.csv` and applies the
per-city inclusion rule across dentists, cafes and gyms.

Run from this directory:
    py -3 tools/pack_research/measure_addendum.py
"""

from __future__ import annotations

import csv
import os
import statistics

import duckdb

from measure import CACHE, DATA, NICHES, fetch_city, measure_cell, touched_bytes

# Boxes and their source are in the plan addendum.
CITIES = [
    ("chennai", 80.15, 12.90, 80.33, 13.20),
    ("kolkata", 88.28, 22.45, 88.45, 22.65),
]
GATE_NICHES = ["Dentists", "Cafes", "Gyms"]


def main() -> None:
    con = duckdb.connect()
    con.execute("INSTALL httpfs; LOAD httpfs;")
    con.execute("SET threads=4")

    rows = []
    for city, *box in CITIES:
        fetch_city(con, city, box)
        places = con.execute(
            f"SELECT count(*) FROM '{os.path.join(CACHE, f'city={city}.parquet')}'"
        ).fetchone()[0]
        touched = touched_bytes(con, box)
        print(f"{city}: {places:,} places in box, ~{touched / 1e9:.3f} GB touched")
        for niche, predicate in NICHES.items():
            cell = measure_cell(con, city, predicate)
            cell["niche"] = niche
            rows.append(cell)

    path = os.path.join(DATA, "d1_cells_addendum.csv")
    with open(path, "w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)

    print("\n=== inclusion rule, per city, over dentists/cafes/gyms ===")
    verdicts = {}
    for city, *_ in CITIES:
        cells = [r for r in rows if r["city"] == city and r["niche"] in GATE_NICHES]
        places = statistics.median([float(r["non_closed"]) for r in cells])
        phone = statistics.median([float(r["plausible_phone_pct"]) for r in cells])
        site = statistics.median([float(r["site_own_pct"]) for r in cells])
        ok = places >= 30 and phone >= 50 and site >= 25
        verdicts[city] = ok
        print(
            f"  {city:<9} places {places:>7.0f} (>=30)  phone {phone:>5.1f}% (>=50)  "
            f"own-site {site:>5.1f}% (>=25)  -> {'PASS' if ok else 'FAIL'}"
        )
    print("\nlaunch adds:", ", ".join(c for c, ok in verdicts.items() if ok) or "none")


if __name__ == "__main__":
    main()
