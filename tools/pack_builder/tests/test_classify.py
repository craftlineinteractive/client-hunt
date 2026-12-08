"""Classification rules the pack depends on."""

from __future__ import annotations

import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import classify  # noqa: E402


class RegistrableDomainTest(unittest.TestCase):
    def test_strips_scheme_path_and_www(self) -> None:
        self.assertEqual(
            classify.registrable_domain("https://www.example.com/path?q=1"),
            "example.com",
        )

    def test_multi_label_suffix(self) -> None:
        self.assertEqual(
            classify.registrable_domain("shop.example.co.in"), "example.co.in"
        )

    def test_empty(self) -> None:
        self.assertEqual(classify.registrable_domain(""), "")


class WebsiteClassTest(unittest.TestCase):
    def test_own_site(self) -> None:
        self.assertEqual(classify.website_class("https://smile.example.com"), "own")

    def test_social_is_not_a_website(self) -> None:
        self.assertEqual(
            classify.website_class("https://instagram.com/fictional_smile"), "social"
        )

    def test_directory_is_not_a_website(self) -> None:
        self.assertEqual(
            classify.website_class("https://www.justdial.com/fictional"), "directory"
        )

    def test_garbage_is_other(self) -> None:
        self.assertEqual(classify.website_class("not a url"), "other")


class EmailClassTest(unittest.TestCase):
    def test_role(self) -> None:
        self.assertEqual(classify.email_class("info@example.com"), "role")

    def test_freemail(self) -> None:
        self.assertEqual(classify.email_class("someone@gmail.com"), "freemail")

    def test_owndomain_requires_the_website(self) -> None:
        self.assertEqual(
            classify.email_class("rakesh@example.com", "https://www.example.com"),
            "owndomain",
        )
        self.assertEqual(classify.email_class("rakesh@example.com"), "other")

    def test_invalid(self) -> None:
        self.assertIsNone(classify.email_class("not an email"))
        self.assertIsNone(classify.email_class("a@b"))
        self.assertIsNone(classify.email_class(""))


class PhoneTest(unittest.TestCase):
    def test_mobile_forms(self) -> None:
        for raw in ("+91 90000 00001", "090000 00001", "9000000001", "+919000000001"):
            parsed = classify.normalise_phone(raw)
            self.assertIsNotNone(parsed, raw)
            e164, kind, digits = parsed
            self.assertEqual(e164, "+919000000001")
            self.assertEqual(digits, "9000000001")
            self.assertEqual(kind, "mobile")

    def test_landline(self) -> None:
        parsed = classify.normalise_phone("079 4000 0002")
        self.assertIsNotNone(parsed)
        self.assertEqual(parsed[1], "landline")

    def test_tollfree(self) -> None:
        parsed = classify.normalise_phone("1800 123 4567")
        self.assertIsNotNone(parsed)
        self.assertEqual(parsed[1], "tollfree")

    def test_rejects_junk(self) -> None:
        for raw in ("", "12345", "not a number", "9000000001 / 9000000002"):
            self.assertIsNone(classify.normalise_phone(raw), raw)


if __name__ == "__main__":
    unittest.main()
