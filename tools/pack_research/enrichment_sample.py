"""Estimate what a polite crawl of a business's own website adds.

Draws a fixed-seed random sample of 40 businesses that have an own-domain
website (Ahmedabad + Mumbai slices), fetches robots.txt then at most 2 further
same-host pages, and records **booleans and counts only**. No URL, email, phone
number or business name is stored, printed or committed.

Policy: one request per second per host, 10 s timeout, 1.5 MB per page,
User-Agent "ClientHunt-D1-research/1.0", stop the site on 401/403/429, never
follow a link to another domain.

Run:
    py -3 tools/pack_research/enrichment_sample.py
"""

from __future__ import annotations

import csv
import gzip
import json
import os
import random
import re
import time
import urllib.error
import urllib.parse
import urllib.request
import urllib.robotparser

import duckdb

from domain_lists import DIRECTORY_DOMAINS, SOCIAL_DOMAINS
from measure import CACHE, DATA, registrable, website_class

UA = "ClientHunt-D1-research/1.0"
SEED = 20261208
SAMPLE = 40
MAX_PAGES = 3
MAX_BYTES = 1_500_000
TIMEOUT = 10
DELAY = 1.0

EMAIL_RE = re.compile(r"[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}")
TEL_RE = re.compile(r"tel:\s*(\+?[0-9 ()\-]{7,20})", re.I)
MAILTO_RE = re.compile(r"mailto:\s*([^\"'>?\s]+)", re.I)
CONTACT_HINT = re.compile(r"contact|about|reach|enquir|inquir|touch", re.I)
SOCIAL_HINT = (
    "facebook.com", "instagram.com", "linkedin.com", "twitter.com",
    "x.com", "youtube.com", "wa.me", "whatsapp.com", "t.me",
)
LD_TYPES = {
    "LocalBusiness", "Store", "Restaurant", "Dentist", "Hotel", "MedicalBusiness",
    "ProfessionalService", "Organization", "HealthAndBeautyBusiness", "CafeOrCoffeeShop",
    "Gym", "School", "LegalService", "RealEstateAgent", "BeautySalon", "DaySpa",
}

_last_hit: dict[str, float] = {}
bytes_fetched = 0
requests_made = 0


def polite_get(host: str, url: str):
    """(status, text, nbytes) honouring the per-host delay. Never raises."""
    global bytes_fetched, requests_made
    wait = DELAY - (time.monotonic() - _last_hit.get(host, 0.0))
    if wait > 0:
        time.sleep(wait)
    _last_hit[host] = time.monotonic()
    req = urllib.request.Request(
        url, headers={"User-Agent": UA, "Accept": "text/html,*/*;q=0.8"}
    )
    requests_made += 1
    try:
        with urllib.request.urlopen(req, timeout=TIMEOUT) as resp:
            raw = resp.read(MAX_BYTES + 1)[:MAX_BYTES]
            ctype = resp.headers.get("Content-Type", "")
            encoding = (resp.headers.get("Content-Encoding") or "").lower()
            status = resp.status
    except urllib.error.HTTPError as e:
        return e.code, "", 0
    except Exception:
        return 0, "", 0
    bytes_fetched += len(raw)
    if "gzip" in encoding:
        try:
            raw = gzip.decompress(raw)
        except Exception:
            pass
    if ctype and "html" not in ctype.lower():
        return status, "", len(raw)
    return status, raw.decode("utf-8", "replace"), len(raw)


def robots_allows(host: str, scheme: str, path: str) -> bool:
    parser = urllib.robotparser.RobotFileParser()
    status, body, _ = polite_get(host, f"{scheme}://{host}/robots.txt")
    if status == 200 and body:
        parser.parse(body.splitlines())
        return parser.can_fetch(UA, f"{scheme}://{host}{path}")
    if status in (401, 403):
        return False
    return True


def contact_links(base: str, html: str) -> list[str]:
    host = urllib.parse.urlsplit(base).netloc
    out: list[str] = []
    seen: set[str] = set()
    for href in re.findall(r'href=["\']([^"\']+)["\']', html, re.I):
        if not CONTACT_HINT.search(href):
            continue
        absolute = urllib.parse.urljoin(base, href)
        parts = urllib.parse.urlsplit(absolute)
        if parts.scheme in ("http", "https") and parts.netloc == host:
            if absolute not in seen:
                seen.add(absolute)
                out.append(absolute)
    return out[:2]


def analyse(html: str, own_domain: str) -> dict:
    lower = html.lower()
    mailtos = [m.group(1).split("?")[0] for m in MAILTO_RE.finditer(html)]
    emails = mailtos + EMAIL_RE.findall(html)
    jsonld = False
    for block in re.findall(
        r'<script[^>]+application/ld\+json[^>]*>(.*?)</script>', html, re.I | re.S
    ):
        try:
            data = json.loads(block)
        except Exception:
            continue
        for item in data if isinstance(data, list) else [data]:
            if not isinstance(item, dict):
                continue
            kinds = item.get("@type", [])
            kinds = kinds if isinstance(kinds, list) else [kinds]
            if any(str(k) in LD_TYPES for k in kinds):
                jsonld = True
    return {
        "mailto_present": bool(mailtos),
        "email_text_present": bool(emails),
        "own_domain_email": any(
            e.split("@")[-1].lower().endswith(own_domain) for e in emails if "@" in e
        ),
        "tel_present": bool(TEL_RE.search(html)),
        "jsonld_local_business": jsonld,
        "social_links_present": any(h in lower for h in SOCIAL_HINT),
    }


BLANK = {
    "mailto_present": False,
    "email_text_present": False,
    "own_domain_email": False,
    "tel_present": False,
    "jsonld_local_business": False,
    "social_links_present": False,
}


def result_row(index: int, *, robots_allowed: bool, blocked: bool,
               reachable: bool, status: int, pages: int, found: dict) -> dict:
    row = {
        "sample_index": index,
        "robots_allowed": robots_allowed,
        "blocked_by_robots": blocked,
        "reachable": reachable,
        "http_status": status,
        "pages_used": pages,
        "total_requests_for_site": pages + 1,
    }
    row.update(found)
    return row


def blocked_host(domain: str) -> bool:
    return any(
        domain == d or domain.endswith("." + d)
        for d in list(SOCIAL_DOMAINS) + list(DIRECTORY_DOMAINS)
    )


def candidates(con) -> list[str]:
    sites: list[str] = []
    for city in ("ahmedabad", "mumbai"):
        path = os.path.join(CACHE, f"city={city}.parquet")
        if not os.path.exists(path):
            print(f"  (no slice for {city}; skipping)")
            continue
        for (site,) in con.execute(
            f"""SELECT websites[1] FROM '{path}'
                WHERE len(websites) > 0
                  AND (operating_status IS NULL
                       OR operating_status NOT IN
                          ('permanently_closed','temporarily_closed'))"""
        ).fetchall():
            if site and website_class(site) == "own":
                sites.append(site.strip())
    uniq: dict[str, str] = {}
    for url in sites:
        uniq.setdefault(registrable(url), url)
    return sorted(uniq.values())


def main() -> None:
    con = duckdb.connect()
    pool = candidates(con)
    print(f"own-domain candidate domains: {len(pool)}")
    rng = random.Random(SEED)
    picked = rng.sample(pool, min(SAMPLE, len(pool)))
    print(f"sampled {len(picked)} with seed {SEED}")

    rows: list[dict] = []
    for index, url in enumerate(picked, 1):
        target = url if "://" in url else f"https://{url}"
        parts = urllib.parse.urlsplit(target)
        scheme, host = (parts.scheme or "https"), parts.netloc
        own = registrable(host)
        if not host or blocked_host(own):
            rows.append(result_row(index, robots_allowed=True, blocked=False,
                                   reachable=False, status=0, pages=0, found=dict(BLANK)))
            continue
        if not robots_allows(host, scheme, parts.path or "/"):
            rows.append(result_row(index, robots_allowed=False, blocked=True,
                                   reachable=False, status=0, pages=0, found=dict(BLANK)))
            continue

        status, html, _ = polite_get(host, target)
        if status in (0, 401, 403, 429) or not html:
            rows.append(result_row(index, robots_allowed=True, blocked=False,
                                   reachable=False, status=status, pages=0,
                                   found=dict(BLANK)))
            continue

        pages = 1
        found = analyse(html, own)
        for link in contact_links(target, html):
            if pages >= MAX_PAGES:
                break
            st, page, _ = polite_get(host, link)
            if st in (0, 401, 403, 429) or not page:
                continue
            pages += 1
            for key, value in analyse(page, own).items():
                found[key] = found[key] or value

        rows.append(result_row(index, robots_allowed=True, blocked=False,
                               reachable=True, status=status, pages=pages, found=found))
        print(f"  {index}/{len(picked)}", flush=True)

    os.makedirs(DATA, exist_ok=True)
    with open(os.path.join(DATA, "d1_enrichment_sites.csv"), "w", newline="",
              encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)

    reached = [r for r in rows if r["reachable"]]

    def rate(key: str) -> str:
        if not reached:
            return ""
        return f"{100.0 * sum(1 for r in reached if r[key]) / len(reached):.1f}"

    pages_sorted = sorted(r["pages_used"] for r in reached)
    summary = {
        "sites_sampled": len(rows),
        "blocked_by_robots": sum(1 for r in rows if r["blocked_by_robots"]),
        "unreachable": sum(1 for r in rows if not r["reachable"] and not r["blocked_by_robots"]),
        "reachable": len(reached),
        "email_found_pct": rate("email_text_present"),
        "own_domain_email_pct": rate("own_domain_email"),
        "phone_found_pct": rate("tel_present"),
        "jsonld_local_business_pct": rate("jsonld_local_business"),
        "social_links_pct": rate("social_links_present"),
        "median_pages_used": pages_sorted[len(pages_sorted) // 2] if pages_sorted else 0,
        "total_http_requests": requests_made,
        "total_bytes_fetched": bytes_fetched,
    }
    with open(os.path.join(DATA, "d1_enrichment_summary.csv"), "w", newline="",
              encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=list(summary.keys()))
        writer.writeheader()
        writer.writerow(summary)
    print(json.dumps(summary, indent=2))


if __name__ == "__main__":
    main()
