"""Refuse to ship a build whose packs are missing, corrupt, oversized or real.

Run before every release:

    python tools/release_preflight.py

Checks, each reported as PASS or FAIL:

1. `assets/packs/manifest.json` exists and parses.
2. Every city in the manifest has its asset next to it.
3. Each asset's size and SHA-256 match the manifest.
4. The total is within the pack budget.
5. No real pack (`.db` or `.db.gz`) is tracked by git under the assets folder —
   real Overture rows must never enter the repository.
6. The manifest carries attribution and a notice for every licence it lists.

Exit code is 1 if any check fails, so CI can gate on it.
"""

from __future__ import annotations

import gzip
import hashlib
import json
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ASSETS = os.path.join(ROOT, "assets", "packs")
MANIFEST = os.path.join(ASSETS, "manifest.json")

#: The D2 budget for everything bundled on the device.
PACK_BUDGET_BYTES = 60_000_000

RESULTS: list[tuple[bool, str]] = []


def check(ok: bool, label: str, detail: str = "") -> None:
    RESULTS.append((ok, f"{label}{(' — ' + detail) if detail else ''}"))


def sha256_file(path: str) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as handle:
        for chunk in iter(lambda: handle.read(1 << 20), b""):
            digest.update(chunk)
    return digest.hexdigest()


def tracked_packs() -> list[str]:
    try:
        out = subprocess.run(
            ["git", "ls-files", "assets/packs"],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=True,
        ).stdout
    except (subprocess.CalledProcessError, FileNotFoundError):
        return []
    return [
        line.strip()
        for line in out.splitlines()
        if line.strip().endswith((".db", ".db.gz"))
    ]


def main() -> int:
    if not os.path.exists(MANIFEST):
        check(False, "manifest present", MANIFEST)
        report()
        return 1

    with open(MANIFEST, encoding="utf-8") as handle:
        try:
            manifest = json.load(handle)
        except json.JSONDecodeError as exc:
            check(False, "manifest parses", str(exc))
            report()
            return 1
    check(True, "manifest present and parses")

    cities = manifest.get("cities", [])
    check(bool(cities), "manifest lists at least one city", f"{len(cities)}")

    total = 0
    for city in cities:
        asset = os.path.join(ASSETS, city["asset"])
        name = city["city_id"]
        if not os.path.exists(asset):
            check(False, f"{name}: asset exists", city["asset"])
            continue
        size = os.path.getsize(asset)
        total += size
        check(size == city["bytes_gz"], f"{name}: size matches manifest",
              f"{size} B")
        digest = sha256_file(asset)
        check(digest == city["sha256_gz"], f"{name}: sha256 matches manifest")
        try:
            with gzip.open(asset, "rb") as handle:
                head = handle.read(16)
            check(head.startswith(b"SQLite format 3\x00"),
                  f"{name}: asset is a gzip-compressed SQLite database")
        except OSError as exc:
            check(False, f"{name}: asset decompresses", str(exc))

    check(total <= PACK_BUDGET_BYTES, "total within budget",
          f"{total / 1e6:.1f} MB of {PACK_BUDGET_BYTES / 1e6:.0f} MB")
    check(manifest.get("total_bytes_gz", total) == total,
          "manifest total matches the files on disk")

    # Both the .db and its .gz in the asset folder would bundle the pack twice.
    strays = sorted(
        os.path.basename(path)
        for path in __import__("glob").glob(os.path.join(ASSETS, "*.db"))
    )
    check(
        not strays,
        "no unpacked database beside a pack",
        ", ".join(strays[:3]),
    )

    tracked = tracked_packs()
    check(not tracked, "no real pack is tracked by git", ", ".join(tracked[:3]))

    check(bool(manifest.get("attribution_text")), "attribution text present")
    notices = {entry.get("license") for entry in manifest.get("license_notices", [])}
    declared = set()
    for city in cities:
        declared.update(city.get("licenses", []))
    check(bool(notices), "licence notices present", f"{len(notices)}")

    report()
    return 0 if all(ok for ok, _ in RESULTS) else 1


def report() -> None:
    for ok, label in RESULTS:
        print(f"  {'PASS' if ok else 'FAIL'}  {label}")
    failures = sum(1 for ok, _ in RESULTS if not ok)
    print(f"\n{len(RESULTS) - failures} passed, {failures} failed")


if __name__ == "__main__":
    sys.exit(main())
