"""Apply the pre-registered D1 thresholds to the measured cells.

Reads `docs/engine/data/d1_cells.csv` (aggregates only) and prints the medians,
the arithmetic and the verdict. Writes `docs/engine/data/d1_gate.csv`.

Run:
    py -3 tools/pack_research/summarize.py
"""

from __future__ import annotations

import csv
import os
import statistics

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
DATA = os.path.join(ROOT, "docs", "engine", "data")

METROS = ["Mumbai", "Delhi", "Bengaluru"]
CITY_KEYS = {"Mumbai": "mumbai", "Delhi": "delhi", "Bengaluru": "bengaluru"}
NICHES = ["Dentists", "Cafes", "Gyms"]


def load() -> list[dict]:
    with open(os.path.join(DATA, "d1_cells.csv"), newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def num(row: dict, key: str) -> float:
    value = row.get(key, "")
    return float(value) if value not in ("", None) else float("nan")


def main() -> None:
    rows = load()
    cities = sorted({r["city"] for r in rows})
    niches = []
    for r in rows:
        if r["niche"] not in niches:
            niches.append(r["niche"])

    print("=== places in box per city ===")
    with open(os.path.join(DATA, "d1_cities.csv"), newline="", encoding="utf-8") as fh:
        for c in csv.DictReader(fh):
            print(f"  {c['city']:<11} {int(c['places_in_box']):>8,}")

    print("\n=== gate medians (Mumbai, Delhi, Bengaluru x Dentists, Cafes, Gyms) ===")
    gate_rows = []
    for niche in NICHES:
        for key in ("non_closed", "plausible_phone_pct", "site_own_pct",
                    "closed_share_pct", "dupe_rate_pct"):
            vals = []
            for metro in METROS:
                match = [r for r in rows
                         if r["city"] == CITY_KEYS[metro] and r["niche"] == niche]
                vals.append(num(match[0], key))
            med = statistics.median(vals)
            print(f"  {niche:<9} {key:<20} {vals}  median={med:.1f}"
                  if key != "non_closed" else
                  f"  {niche:<9} {key:<20} {[int(v) for v in vals]}  median={med:.0f}")
            gate_rows.append(
                {"niche": niche, "metric": key,
                 **{m: vals[i] for i, m in enumerate(METROS)}, "median": round(med, 1)}
            )

    dent = [r for r in rows if r["niche"] == "Dentists"
            and r["city"] in CITY_KEYS.values()]
    med_places = statistics.median([num(r, "non_closed") for r in dent])
    med_phone = statistics.median(
        [num(r, "plausible_phone_pct") for r in rows
         if r["niche"] in NICHES and r["city"] in CITY_KEYS.values()]
    )
    med_site = statistics.median(
        [num(r, "site_own_pct") for r in rows
         if r["niche"] in NICHES and r["city"] in CITY_KEYS.values()]
    )
    med_closed = statistics.median(
        [num(r, "closed_share_pct") for r in rows
         if r["niche"] in NICHES and r["city"] in CITY_KEYS.values()]
    )
    med_dupe = statistics.median(
        [num(r, "dupe_rate_pct") for r in rows
         if r["niche"] in NICHES and r["city"] in CITY_KEYS.values()]
    )

    print("\n=== threshold check ===")
    checks = [
        ("GO  places per dentist cell >= 30", med_places, ">=", 30),
        ("GO  plausible phone >= 50%", med_phone, ">=", 50),
        ("GO  own-domain website >= 30%", med_site, ">=", 30),
        ("GO  closed share < 15%", med_closed, "<", 15),
        ("GO  near-duplicate < 10%", med_dupe, "<", 10),
    ]
    verdict_go = True
    for label, value, op, limit in checks:
        ok = value >= limit if op == ">=" else value < limit
        verdict_go = verdict_go and ok
        print(f"  {'PASS' if ok else 'FAIL'}  {label:<38} measured {value:.1f}")
        gate_rows.append({"niche": "ALL", "metric": label, "median": round(value, 1),
                          "pass": ok})

    if verdict_go:
        verdict = "GO"
    elif med_phone < 30 or med_site < 15 or med_places < 15:
        verdict = "NO-GO"
    else:
        verdict = "CONDITIONAL"
    print(f"\nVERDICT: {verdict}")

    with open(os.path.join(DATA, "d1_gate.csv"), "w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=["niche", "metric", "Mumbai", "Delhi",
                                                "Bengaluru", "median", "pass"],
                                extrasaction="ignore")
        writer.writeheader()
        writer.writerows(gate_rows)
    print("wrote docs/engine/data/d1_gate.csv")


if __name__ == "__main__":
    main()
