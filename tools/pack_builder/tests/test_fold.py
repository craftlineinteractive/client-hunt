"""The builder's fold must match the app's, pair for pair."""

from __future__ import annotations

import json
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import fold  # noqa: E402

CONTRACT = os.path.join(os.path.dirname(HERE), "testdata", "fold_cases.json")


class FoldContractTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        with open(CONTRACT, encoding="utf-8") as handle:
            cls.cases = json.load(handle)

    def test_contract_is_present_and_large(self) -> None:
        self.assertGreaterEqual(len(self.cases), 200)

    def test_every_pair_matches_the_app(self) -> None:
        failures = []
        for pair in self.cases:
            actual = fold.fold(pair["input"])
            if actual != pair["expected"]:
                failures.append(
                    f"{pair['input']!r}: app={pair['expected']!r} builder={actual!r}"
                )
        self.assertEqual(
            failures,
            [],
            "the builder folds differently from the app:\n" + "\n".join(failures[:10]),
        )

    def test_observed_inconsistencies_are_reproduced(self) -> None:
        # The app folds Æ and Ø but not Œ. Both facts are in the contract only
        # because it was generated from Dart rather than assumed.
        self.assertEqual(fold.fold("Ærø"), "aero")
        self.assertEqual(fold.fold("Œuvre"), "œuvre")

    def test_whitespace_is_not_trimmed(self) -> None:
        self.assertEqual(fold.fold("  Cafe  "), "  cafe  ")

    def test_non_latin_scripts_are_untouched(self) -> None:
        for value in ("અમદાવાદ", "சென்னை", "अहमदाबाद", "বাংলা"):
            self.assertEqual(fold.fold(value), value)

    def test_fold_text_collapses_join_whitespace(self) -> None:
        self.assertEqual(
            fold.fold_text("Fictional Cafe", "", "Navrangpura", ""),
            "fictional cafe navrangpura",
        )


if __name__ == "__main__":
    unittest.main()
