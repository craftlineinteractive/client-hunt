"""The pack builder's copy of the app's text-folding rule.

`SavedQueryEngine.foldText` in Dart is the only authority. This module must
produce the same string for the same input, because `places.name_fold` is
compared against queries the app folded itself.

The rule was reverse-engineered from the committed contract
(`testdata/fold_cases.json`, generated from Dart) rather than assumed, and two of
its behaviours are genuinely inconsistent in the app:

* ``Ærø`` folds to ``aero`` — Æ and Ø are in the app's map;
* ``Œuvre`` folds to ``œuvre`` — Œ is **not**.

So this module reproduces the map it observed and nothing more. `tests/test_fold.py`
checks every contract pair, and a mismatch is a bug here, never a reason to
regenerate the contract.
"""

from __future__ import annotations

import unicodedata

#: Applied after lowercasing, before Unicode decomposition. Only letters the
#: contract showed the app folding despite having no canonical decomposition.
_SPECIAL = {
    "\u00e6": "ae",  # æ
    "\u00f8": "o",   # ø
    "\u0142": "l",   # ł
    "\u0111": "d",   # đ
}

#: U+0130 lowercases to "i" + combining dot in Python but to plain "i" in Dart.
_PRE_LOWER = {"\u0130": "i"}


def fold(value: str) -> str:
    """Fold [value] exactly as the app does.

    Lowercases, maps the observed special letters, then strips diacritics for
    characters that decompose into an ASCII base plus combining marks. Anything
    else — emoji, currency, punctuation, non-Latin scripts — is preserved, which
    is what the contract requires.
    """
    if not value:
        return ""

    pre = "".join(_PRE_LOWER.get(ch, ch) for ch in value)
    lowered = pre.lower()

    out: list[str] = []
    for ch in lowered:
        mapped = _SPECIAL.get(ch)
        if mapped is not None:
            out.append(mapped)
            continue
        out.append(_strip_diacritic(ch))
    return "".join(out)


def _strip_diacritic(ch: str) -> str:
    """``é`` → ``e``; leaves ``œ``, ``ß``, ``☕`` and everything else alone."""
    if ord(ch) < 0x80:
        return ch
    decomposed = unicodedata.normalize("NFKD", ch)
    if len(decomposed) <= 1:
        return ch
    base = decomposed[0]
    if not ("a" <= base <= "z"):
        return ch
    if all(unicodedata.combining(part) for part in decomposed[1:]):
        return base
    return ch


def fold_text(*parts: str) -> str:
    """Fold-and-join helper for ``search_text``.

    Empty parts are skipped and runs of whitespace collapse to one space, so
    ``fold_text(name, category, locality)`` never produces ``"cafe  ahmedabad"``.
    Individual values are folded untrimmed (the app does not trim), but the join
    is normalised.
    """
    folded = [fold(part) for part in parts if part]
    return " ".join(" ".join(folded).split())
