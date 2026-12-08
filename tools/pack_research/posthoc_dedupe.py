"""Post-hoc analysis (NOT a threshold change): are shared-phone places co-located?

The pre-registered duplicate metric failed at 15-26 % for the three metros, but
almost all of it comes from identical phone numbers, while the name+distance leg
is under 1 %. This script splits the phone leg by distance to the nearest other
place with the same phone, so the verdict narrative can say whether those are
likely duplicate listings (same premises) or a shared/chain phone number.

Reports aggregate shares only.

Run:
    py -3 tools/pack_research/posthoc_dedupe.py
"""

from __future__ import annotations

import csv
import math
import os
import re
from collections import defaultdict

import duckdb

from measure import CACHE, DATA, NICHES, norm_name

METROS = ["mumbai", "delhi", "bengaluru"]
TARGETS = ["Dentists", "Cafes", "Gyms"]


def haversine_m(lat1, lon1, lat2, lon2) -> float:
    r = 6371000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(a))


def main() -> None:
    con = duckdb.connect()
    out = []
    for city in METROS:
        path = os.path.join(CACHE, f"city={city}.parquet")
        for niche in TARGETS:
            pred = NICHES[niche]
            rows = con.execute(
                f"""SELECT phones, (bbox.ymin+bbox.ymax)/2, (bbox.xmin+bbox.xmax)/2
                    FROM '{path}'
                    WHERE ({pred})
                      AND (operating_status IS NULL
                           OR operating_status NOT IN
                              ('permanently_closed','temporarily_closed'))"""
            ).fetchall()
            groups: dict[str, list[tuple[float, float]]] = defaultdict(list)
            for phones, lat, lon in rows:
                if not phones or lat is None or lon is None:
                    continue
                digits = re.sub(r"\D", "", phones[0])[-10:]
                if digits:
                    groups[digits].append((lat, lon))
            shared = {k: v for k, v in groups.items() if len(v) > 1}
            members = sum(len(v) for v in shared.values())
            near = 0
            far = 0
            for pts in shared.values():
                for i, p in enumerate(pts):
                    best = min(
                        (haversine_m(p[0], p[1], q[0], q[1])
                         for j, q in enumerate(pts) if j != i),
                        default=float("inf"),
                    )
                    if best <= 150:
                        near += 1
                    else:
                        far += 1
            row = {
                "city": city,
                "niche": niche,
                "non_closed": len(rows),
                "sharing_phone": members,
                "with_partner_within_150m": near,
                "with_partner_further_than_150m": far,
                "colocated_pct_of_sharers": round(100 * near / members, 1) if members else "",
            }
            out.append(row)
            print(row)

    os.makedirs(DATA, exist_ok=True)
    with open(os.path.join(DATA, "d1_dedupe_posthoc.csv"), "w", newline="",
              encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=list(out[0].keys()))
        writer.writeheader()
        writer.writerows(out)


if __name__ == "__main__":
    main()
