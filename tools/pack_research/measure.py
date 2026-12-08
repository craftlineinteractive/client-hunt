"""D1 measurement: Overture places, 10 Indian cities x 12 niches.

Downloads each city slice once into the gitignored `cache/` (projected columns,
city bbox only), then computes the metrics defined in
`docs/engine/D1_MEASUREMENT_PLAN.md` and writes **aggregated** CSVs to
`docs/engine/data/`. No business name, phone, email, URL or coordinate is ever
written to an output file.

Run:
    py -3 tools/pack_research/measure.py
"""

from __future__ import annotations

import csv
import math
import os
import re
import unicodedata

import duckdb
import phonenumbers

from domain_lists import (
    DIRECTORY_DOMAINS,
    FREEMAIL_DOMAINS,
    MULTI_LABEL_SUFFIXES,
    ROLE_EMAIL_PREFIXES,
    SOCIAL_DOMAINS,
)

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
CACHE = os.path.join(HERE, "cache")
DATA = os.path.join(ROOT, "docs", "engine", "data")
BUCKET = "https://overturemaps-us-west-2.s3.us-west-2.amazonaws.com/"
COLUMNS = (
    "id, confidence, websites, emails, socials, phones, operating_status, "
    "basic_category, taxonomy, names, sources, bbox"
)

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

# Predicates fixed in D1_MEASUREMENT_PLAN.md section 3.
NICHES = {
    "Dentists": "basic_category = 'dental_clinic'",
    "Cafes": "basic_category = 'cafe'",
    "Gyms": "basic_category IN ('gym','fitness_studio')",
    "Salons": "basic_category = 'personal_or_beauty_service'",
    "Restaurants": "basic_category = 'restaurant'",
    "Real Estate Agents": "basic_category = 'real_estate_service'",
    "Lawyers": "basic_category = 'attorney_or_law_firm'",
    "Clinics": (
        "basic_category IN ('primary_care_or_general_clinic','pediatric_clinic',"
        "'vision_or_eye_care_clinic','urgent_care_clinic','walk_in_clinic',"
        "'behavioral_or_mental_health_clinic')"
    ),
    "Hotels": "basic_category = 'hotel'",
    "Schools": "list_contains(taxonomy.hierarchy, 'school')",
    "Coaching Centers": "basic_category IN ('tutoring_service','specialty_school')",
    "Interior Designers": "list_contains(taxonomy.hierarchy, 'interior_design')",
}

CLOSED = {"permanently_closed", "temporarily_closed"}


# --------------------------------------------------------------------------- #
# classification helpers
# --------------------------------------------------------------------------- #
def clean_list(value) -> list[str]:
    if not value:
        return []
    return [v.strip() for v in value if v and str(v).strip()]


def registrable(url_or_domain: str) -> str:
    host = url_or_domain.strip().lower()
    host = re.sub(r"^[a-z]+://", "", host)
    host = host.split("/")[0].split("?")[0].split("#")[0]
    host = host.split("@")[-1].split(":")[0]
    if host.startswith("www."):
        host = host[4:]
    labels = host.split(".")
    if len(labels) >= 3 and ".".join(labels[-2:]) in MULTI_LABEL_SUFFIXES:
        return ".".join(labels[-3:])
    if len(labels) >= 2:
        return ".".join(labels[-2:])
    return host


def matches(domain: str, known: frozenset[str]) -> bool:
    return any(domain == k or domain.endswith("." + k) for k in known)


def website_class(url: str) -> str:
    dom = registrable(url)
    if matches(dom, SOCIAL_DOMAINS):
        return "social"
    if matches(dom, DIRECTORY_DOMAINS):
        return "directory"
    if not dom or "." not in dom:
        return "other"
    return "own"


def email_class(address: str) -> str:
    address = address.strip().lower()
    if "@" not in address:
        return "other"
    local, _, domain = address.partition("@")
    base = re.split(r"[._\-+]", local)[0]
    if base in ROLE_EMAIL_PREFIXES or local in ROLE_EMAIL_PREFIXES:
        return "role"
    if matches(registrable(domain), FREEMAIL_DOMAINS):
        return "freemail"
    if matches(registrable(domain), SOCIAL_DOMAINS) or matches(
        registrable(domain), DIRECTORY_DOMAINS
    ):
        return "other"
    return "own"


def india_phone(raw: str):
    """(plausible, type) for one Overture phone string."""
    raw = raw.strip()
    if not raw:
        return False, "other"
    try:
        num = phonenumbers.parse(raw, "IN")
    except phonenumbers.NumberParseException:
        return False, "other"
    if num.country_code != 91:
        return False, "other"
    if not phonenumbers.is_valid_number(num):
        return False, "other"
    kind = phonenumbers.number_type(num)
    pn = phonenumbers.PhoneNumberType
    if kind == pn.MOBILE:
        return True, "mobile"
    if kind in (pn.FIXED_LINE, pn.FIXED_LINE_OR_MOBILE):
        return True, "landline"
    if kind == pn.TOLL_FREE:
        return True, "tollfree"
    if kind == pn.VOIP:
        return True, "voip"
    return True, "other"


def norm_name(value: str) -> str:
    if not value:
        return ""
    decomposed = unicodedata.normalize("NFKD", value.lower())
    stripped = "".join(c for c in decomposed if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9 ]+", " ", stripped).strip()


def haversine_m(lat1, lon1, lat2, lon2) -> float:
    r = 6371000.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    a = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(a))


def pct(part: int, whole: int) -> str:
    return f"{100.0 * part / whole:.1f}" if whole else ""


def percentile(values: list[float], q: float):
    if not values:
        return ""
    ordered = sorted(values)
    idx = min(len(ordered) - 1, max(0, int(round(q * (len(ordered) - 1)))))
    return f"{ordered[idx]:.3f}"


# --------------------------------------------------------------------------- #
# data access
# --------------------------------------------------------------------------- #
def slice_path(city: str) -> str:
    return os.path.join(CACHE, f"city={city}.parquet")


def slice_has(con: duckdb.DuckDBPyConnection, city: str, column: str) -> bool:
    path = slice_path(city)
    if not os.path.exists(path) or os.path.getsize(path) <= 1024:
        return False
    cols = {r[0] for r in con.execute(f"DESCRIBE SELECT * FROM '{path}'").fetchall()}
    return column in cols


def fetch_city(con: duckdb.DuckDBPyConnection, city, box) -> None:
    dest = slice_path(city)
    if slice_has(con, city, "sources"):
        return
    x0, y0, x1, y1 = box
    keys = [k.strip() for k in open(os.path.join(CACHE, "places_files.txt")) if k.strip()]
    urls = ",".join(f"'{BUCKET}{k}'" for k in keys)
    print(f"  fetching {city} …", flush=True)
    con.execute(
        f"""
        COPY (SELECT {COLUMNS} FROM read_parquet([{urls}])
              WHERE bbox.xmin <= {x1} AND bbox.xmax >= {x0}
                AND bbox.ymin <= {y1} AND bbox.ymax >= {y0})
        TO '{dest}' (FORMAT parquet)
        """
    )


def touched_bytes(con: duckdb.DuckDBPyConnection, box) -> float:
    x0, y0, x1, y1 = box
    got = con.execute(
        f"""
        SELECT coalesce(sum(rg_bytes), 0) FROM '{os.path.join(CACHE, 'rg_index.parquet')}'
        WHERE xmin IS NULL OR ymin IS NULL OR xmax IS NULL OR ymax IS NULL
           OR NOT (xmax < {x0} OR xmin > {x1} OR ymax < {y0} OR ymin > {y1})
        """
    ).fetchone()[0]
    return float(got or 0)


# --------------------------------------------------------------------------- #
# per-cell measurement
# --------------------------------------------------------------------------- #
def measure_cell(con, city: str, predicate: str) -> dict:
    rows = con.execute(
        f"""SELECT phones, emails, websites, socials, confidence, operating_status,
                   names.primary, bbox.xmin, bbox.xmax, bbox.ymin, bbox.ymax
            FROM '{slice_path(city)}' WHERE {predicate}"""
    ).fetchall()

    out = dict(total=len(rows), perm=0, temp=0, unknown=0, non_closed=0)
    phones_ok = email_ok = site_ok = socials_ok = 0
    plausible = 0
    types = {"mobile": 0, "landline": 0, "tollfree": 0, "voip": 0, "other": 0}
    eclasses = {"role": 0, "freemail": 0, "own": 0, "other": 0}
    sclasses = {"own": 0, "social": 0, "directory": 0, "other": 0}
    confs: list[float] = []
    conf_hits = {"ge50": 0, "ge70": 0, "ge90": 0}

    name_pts: dict[str, list[tuple[float, float]]] = {}
    phone_groups: dict[str, int] = {}
    dup_flags: list[bool] = []

    for phones, emails, websites, socials, conf, status, name, xmin, xmax, ymin, ymax in rows:
        if status == "permanently_closed":
            out["perm"] += 1
        elif status == "temporarily_closed":
            out["temp"] += 1
        if status is None:
            out["unknown"] += 1
        if status in CLOSED:
            dup_flags.append(False)
            continue
        out["non_closed"] += 1

        plist = clean_list(phones)
        elist = clean_list(emails)
        wlist = clean_list(websites)
        slist = clean_list(socials)

        if plist:
            phones_ok += 1
            ok, kind = india_phone(plist[0])
            types[kind] += 1
            if ok:
                plausible += 1
                digits = re.sub(r"\D", "", plist[0])[-10:]
                if digits:
                    phone_groups[digits] = phone_groups.get(digits, 0) + 1
        if elist:
            email_ok += 1
            eclasses[email_class(elist[0])] += 1
        if wlist:
            site_ok += 1
            sclasses[website_class(wlist[0])] += 1
        if slist:
            socials_ok += 1
        if conf is not None:
            c = float(conf)
            confs.append(c)
            if c >= 0.5:
                conf_hits["ge50"] += 1
            if c >= 0.7:
                conf_hits["ge70"] += 1
            if c >= 0.9:
                conf_hits["ge90"] += 1

        key = norm_name(name or "")
        lat = (ymin + ymax) / 2 if ymin is not None else None
        lon = (xmin + xmax) / 2 if xmin is not None else None
        if key and lat is not None and lon is not None:
            name_pts.setdefault(key, []).append((lat, lon))
        dup_flags.append(False)

    # near-duplicates: same folded name within 100 m, or the same phone digits
    dup_idx = 0
    for phones, *_rest in rows:
        status = _rest[4]
        if status in CLOSED:
            continue
        plist = clean_list(phones)
        if plist:
            digits = re.sub(r"\D", "", plist[0])[-10:]
            if digits and phone_groups.get(digits, 0) > 1:
                dup_idx += 1
    dup_by_name = 0
    for pts in name_pts.values():
        if len(pts) < 2:
            continue
        flagged = set()
        for i in range(len(pts)):
            for j in range(i + 1, len(pts)):
                if i in flagged and j in flagged:
                    continue
                if haversine_m(pts[i][0], pts[i][1], pts[j][0], pts[j][1]) <= 100:
                    flagged.add(i)
                    flagged.add(j)
        dup_by_name += len(flagged)
    # union is approximated by the larger of the two signals, so it is a floor
    dup_total = max(dup_idx, dup_by_name)
    n = out["non_closed"]

    return {
        "city": city,
        "niche": "",
        "total_rows": out["total"],
        "closed_permanent": out["perm"],
        "closed_temporary": out["temp"],
        "status_unknown": out["unknown"],
        "non_closed": n,
        "has_phone": phones_ok,
        "phone_fill_pct": pct(phones_ok, n),
        "plausible_phone": plausible,
        "plausible_phone_pct": pct(plausible, n),
        "mobile_pct": pct(types["mobile"], plausible),
        "landline_pct": pct(types["landline"], plausible),
        "tollfree_pct": pct(types["tollfree"], plausible),
        "voip_pct": pct(types["voip"], plausible),
        "other_type_pct": pct(types["other"], plausible),
        "has_email": email_ok,
        "email_fill_pct": pct(email_ok, n),
        "email_role_pct": pct(eclasses["role"], email_ok),
        "email_freemail_pct": pct(eclasses["freemail"], email_ok),
        "email_own_pct": pct(eclasses["own"], email_ok),
        "email_other_pct": pct(eclasses["other"], email_ok),
        "has_website": site_ok,
        "website_fill_pct": pct(site_ok, n),
        "site_own_pct": pct(sclasses["own"], n),
        "site_social_pct": pct(sclasses["social"], n),
        "site_directory_pct": pct(sclasses["directory"], n),
        "site_other_pct": pct(sclasses["other"], n),
        "has_socials": socials_ok,
        "socials_fill_pct": pct(socials_ok, n),
        "conf_p10": percentile(confs, 0.10),
        "conf_p50": percentile(confs, 0.50),
        "conf_p90": percentile(confs, 0.90),
        "conf_ge50_pct": pct(conf_hits["ge50"], len(confs)),
        "conf_ge70_pct": pct(conf_hits["ge70"], len(confs)),
        "conf_ge90_pct": pct(conf_hits["ge90"], len(confs)),
        "dupe_by_name": dup_by_name,
        "dupe_by_phone": dup_idx,
        "dupe_rate_pct": pct(dup_total, n),
        "closed_share_pct": pct(out["perm"] + out["temp"], out["total"]),
    }


def main() -> None:
    os.makedirs(DATA, exist_ok=True)
    con = duckdb.connect()
    con.execute("INSTALL httpfs; LOAD httpfs;")
    con.execute("SET threads=4")

    cell_rows, city_rows, source_rows, status_rows = [], [], [], []
    total_bytes = 0.0

    for city, *box in CITIES:
        fetch_city(con, city, box)
        got = touched_bytes(con, box)
        total_bytes += got
        rows = con.execute(f"SELECT count(*) FROM '{slice_path(city)}'").fetchone()[0]
        print(f"{city}: {rows:,} places in box, ~{got / 1e9:.3f} GB touched", flush=True)
        city_rows.append(
            {"city": city, "places_in_box": rows, "row_group_bytes_touched": int(got)}
        )

        for status, n in con.execute(
            f"""SELECT coalesce(operating_status,'(null)'), count(*)
                FROM '{slice_path(city)}' GROUP BY 1 ORDER BY 2 DESC"""
        ).fetchall():
            status_rows.append({"city": city, "operating_status": status, "places": n})

        for dataset, license_, n in con.execute(
            f"""SELECT s.dataset, s.license, count(*)
                FROM (SELECT unnest(sources) AS s FROM '{slice_path(city)}')
                GROUP BY 1,2 ORDER BY 3 DESC"""
        ).fetchall():
            source_rows.append(
                {
                    "city": city,
                    "dataset": dataset or "(null)",
                    "license": license_ or "(null)",
                    "place_source_pairs": n,
                }
            )

        for niche, predicate in NICHES.items():
            cell = measure_cell(con, city, predicate)
            cell["niche"] = niche
            cell_rows.append(cell)
            print(
                f"   {niche:<20} n={cell['non_closed']:>6}  "
                f"phone={cell['plausible_phone_pct']:>5}%  "
                f"site={cell['site_own_pct']:>5}%",
                flush=True,
            )

    def dump(name: str, rows: list[dict]) -> None:
        path = os.path.join(DATA, name)
        with open(path, "w", newline="", encoding="utf-8") as fh:
            writer = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
            writer.writeheader()
            writer.writerows(rows)
        print(f"wrote {path} ({len(rows)} rows)")

    dump("d1_cells.csv", cell_rows)
    dump("d1_cities.csv", city_rows)
    dump("d1_sources.csv", source_rows)
    dump("d1_operating_status.csv", status_rows)
    print(f"TOTAL bytes touched (row-group estimate): {total_bytes / 1e9:.3f} GB")


if __name__ == "__main__":
    main()
