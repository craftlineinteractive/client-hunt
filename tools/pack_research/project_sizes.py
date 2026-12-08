"""Project pack sizes for ten metros from the measured Ahmedabad prototype.

Uses the measured niche share and bytes per place, so the projection is an
extrapolation of a real pack, not a guess. Aggregates only.

Run:
    py -3 tools/pack_research/project_sizes.py
"""

from __future__ import annotations

import csv
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
DATA = os.path.join(ROOT, "docs", "engine", "data")

# Measured with build_pack.py on Ahmedabad (release 2026-11-18.0).
NICHE_ROWS = 16_125
BOX_ROWS = 89_412
RAW_BYTES = 12_431_360
GZ_BYTES = 4_037_646


def main() -> None:
    with open(os.path.join(DATA, "d1_cities.csv"), newline="", encoding="utf-8") as fh:
        cities = list(csv.DictReader(fh))

    share = NICHE_ROWS / BOX_ROWS
    bpp_raw = RAW_BYTES / NICHE_ROWS
    bpp_gz = GZ_BYTES / NICHE_ROWS

    print(f"niche share of places: {share * 100:.2f} %")
    print(f"bytes per place: raw {bpp_raw:.1f}, gzip {bpp_gz:.1f}")
    print()
    hdr = f"{'city':<12}{'places':>9}{'niche rows':>12}{'gzip MB':>10}{'raw MB':>9}"
    print(hdr)
    total_places = 0
    total_niche = 0
    for row in cities:
        places = int(row["places_in_box"])
        niche = round(places * share)
        total_places += places
        total_niche += niche
        print(f"{row['city']:<12}{places:>9,}{niche:>12,}"
              f"{niche * bpp_gz / 1e6:>10.1f}{niche * bpp_raw / 1e6:>9.1f}")
    print()
    print(f"10 metros: {total_places:,} places, {total_niche:,} niche rows")
    print(f"  12-niche pack: gzip {total_niche * bpp_gz / 1e6:.1f} MB, "
          f"raw {total_niche * bpp_raw / 1e6:.1f} MB")
    print(f"  all-category pack: gzip {total_places * bpp_gz / 1e6:.1f} MB, "
          f"raw {total_places * bpp_raw / 1e6:.1f} MB")

    summary = {
        "niche_share_of_places": round(share, 4),
        "bytes_per_place_raw": round(bpp_raw, 1),
        "bytes_per_place_gzip": round(bpp_gz, 1),
        "ten_metro_places": total_places,
        "ten_metro_niche_rows": total_niche,
        "ten_metro_niche_pack_gzip_mb": round(total_niche * bpp_gz / 1e6, 1),
        "ten_metro_niche_pack_raw_mb": round(total_niche * bpp_raw / 1e6, 1),
        "ten_metro_all_pack_gzip_mb": round(total_places * bpp_gz / 1e6, 1),
        "ten_metro_all_pack_raw_mb": round(total_places * bpp_raw / 1e6, 1),
    }
    with open(os.path.join(DATA, "d1_pack_projection.json"), "w", encoding="utf-8") as fh:
        json.dump(summary, fh, indent=2)
    print("wrote docs/engine/data/d1_pack_projection.json")


if __name__ == "__main__":
    main()
