"""Why Real Estate listings lose so many phones, and whether it is our fault.

D1 measured plausible-phone fill of 60.4 % for Chennai Real Estate against
85–97 % for every other niche, and 49.1 % in Kolkata. Two explanations are
possible and they lead to different fixes:

* **data** — the source simply has no number for those listings; or
* **formatting** — the numbers are there but arrive in a shape the parser
  rejects (two numbers in one field, an extension, a stray label).

This script separates the two by dumping only *aggregate* counts and *shape*
labels. It never prints a name, a number or an address: the output is safe to
commit.

Run:
    python tools/pack_builder/investigate_re_phones.py
"""

from __future__ import annotations

import os
import re
import sys
from collections import Counter

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)

import classify  # noqa: E402

CACHE = os.path.join(ROOT, "tools", "pack_research", "cache")


def shape_of(raw: str) -> str:
    """A label for the *form* of a phone string, with every digit removed."""
    text = raw.strip()
    if not text:
        return "empty"
    digits = re.sub(r"[^0-9]", "", text)
    if not digits:
        return "no digits"
    if len(re.findall(r"\d{6,}", text)) > 1:
        return "multiple numbers"
    if re.search(r"\d\s*[/,;|]\s*\d", text):
        return "separated pair"
    if re.search(r"(?i)\b(ext|extn|extension|x)\b|\bx\d{1,5}\b", text):
        return "extension"
    if text.startswith("+"):
        return f"+CC, {len(digits)} digits"
    if digits.startswith("0"):
        return f"trunk 0, {len(digits)} digits"
    if len(digits) == 10:
        return "10 digits"
    if len(digits) > 10:
        return f"{len(digits)} digits (long)"
    return f"{len(digits)} digits (short)"


def analyse(city: str, predicate: str) -> dict | None:
    slice_path = os.path.join(CACHE, f"city={city}.parquet")
    if not os.path.exists(slice_path):
        return None
    try:
        import duckdb  # noqa: PLC0415
    except ImportError:  # pragma: no cover
        return None

    con = duckdb.connect()
    rows = con.execute(
        f"SELECT phones FROM '{slice_path}' WHERE {predicate}"
    ).fetchall()

    total = len(rows)
    with_any = 0
    parsed = 0
    shapes: Counter[str] = Counter()
    failures: Counter[str] = Counter()

    for (phones,) in rows:
        values = [str(p) for p in (phones or []) if p and str(p).strip()]
        if values:
            with_any += 1
        ok = False
        for value in values:
            shapes[shape_of(value)] += 1
            if classify.normalise_phone(value) is not None:
                ok = True
            else:
                failures[shape_of(value)] += 1
        if ok:
            parsed += 1

    return {
        "city": city,
        "total": total,
        "with_any_phone": with_any,
        "parses": parsed,
        "shapes": shapes,
        "failures": failures,
    }


def report(result: dict) -> None:
    total = result["total"] or 1
    print(f"\n{result['city']}: {result['total']:,} places")
    print(f"  any phone value   {result['with_any_phone']:>8,}  "
          f"({100 * result['with_any_phone'] / total:5.1f} %)")
    print(f"  parses to E.164   {result['parses']:>8,}  "
          f"({100 * result['parses'] / total:5.1f} %)")
    print("  input shapes:")
    for shape, count in result["shapes"].most_common(10):
        print(f"    {shape:<26}{count:>8,}")
    if result["failures"]:
        print("  rejected shapes:")
        for shape, count in result["failures"].most_common(10):
            print(f"    {shape:<26}{count:>8,}")


def main() -> int:
    niches = {
        "Real Estate Agents": "basic_category = 'real_estate_service'",
        "Dentists (control)": "basic_category = 'dental_clinic'",
    }
    for city in ("chennai", "ahmedabad"):
        for label, predicate in niches.items():
            result = analyse(city, predicate)
            if result is not None:
                result["city"] = f"{city} — {label}"
                report(result)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
