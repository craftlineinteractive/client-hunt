"""The pack builder's contract: deterministic output, correct schema, no junk."""

from __future__ import annotations

import gzip
import json
import os
import shutil
import sqlite3
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import build  # noqa: E402

FIXTURE = os.path.join(os.path.dirname(HERE), "fixture_rows.json")
CITY = {"id": "ahmedabad", "name": "Ahmedabad", "bbox": [72.45, 22.90, 72.68, 23.13]}


class PackBuilderTest(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.mkdtemp(prefix="packbuild-")
        self.config = build.load_config()
        with open(FIXTURE, encoding="utf-8") as handle:
            self.rows = json.load(handle)

    def tearDown(self) -> None:
        shutil.rmtree(self.tmp, ignore_errors=True)

    def _build(self, name: str, rows=None, variant: str = "A"):
        return build.write_pack(
            rows if rows is not None else self.rows,
            out_path=os.path.join(self.tmp, f"{name}.db"),
            config=self.config,
            city=CITY,
            niche_ids=sorted({r["niche_id"] for r in self.rows}),
            variant=variant,
        )

    def test_output_is_byte_identical_across_runs(self) -> None:
        first = self._build("a")
        second = self._build("b")
        self.assertEqual(first["sha256_db"], second["sha256_db"])
        self.assertEqual(first["sha256_gz"], second["sha256_gz"])

    def test_row_order_does_not_change_the_pack(self) -> None:
        first = self._build("a")
        shuffled = list(reversed(self.rows))
        second = self._build("b", rows=shuffled)
        self.assertEqual(first["sha256_gz"], second["sha256_gz"])

    def test_gzip_header_has_no_timestamp(self) -> None:
        result = self._build("a")
        with open(result["gz_path"], "rb") as handle:
            header = handle.read(10)
        self.assertEqual(header[:2], b"\x1f\x8b")
        self.assertEqual(header[4:8], b"\x00\x00\x00\x00", "gzip mtime must be 0")
        self.assertEqual(header[3] & 0x08, 0, "gzip must not embed a filename")

    def test_schema_and_version(self) -> None:
        result = self._build("a")
        db = sqlite3.connect(result["db_path"])
        try:
            tables = {
                row[0]
                for row in db.execute("SELECT name FROM sqlite_master WHERE type='table'")
            }
            for required in ("meta", "niches", "places", "contacts", "links"):
                self.assertIn(required, tables)
            version = db.execute("PRAGMA user_version").fetchone()[0]
            self.assertEqual(version, self.config["pack_format_version"])
            meta = dict(db.execute("SELECT key, value FROM meta"))
            self.assertEqual(meta["city_id"], "ahmedabad")
            self.assertEqual(meta["pack_format_version"], "1")
            self.assertIn("attribution_text", meta)
        finally:
            db.close()

    def test_unparseable_phone_is_dropped(self) -> None:
        result = self._build("a")
        db = sqlite3.connect(result["db_path"])
        try:
            values = [row[0] for row in db.execute(
                "SELECT value FROM contacts WHERE kind='phone'"
            )]
        finally:
            db.close()
        self.assertNotIn("9000000006 / 9000000007", values)
        for value in values:
            self.assertTrue(value.startswith("+91"), value)
            self.assertEqual(len(value), 13, value)

    def test_only_an_own_domain_is_a_website(self) -> None:
        result = self._build("a")
        db = sqlite3.connect(result["db_path"])
        try:
            rows = list(db.execute(
                "SELECT url, class FROM links WHERE kind='website'"
            ))
        finally:
            db.close()
        self.assertTrue(rows)
        for url, klass in rows:
            if "justdial.com" in url:
                self.assertEqual(klass, "directory")
                continue
            self.assertEqual(klass, "own", url)

    def test_emails_keep_their_class(self) -> None:
        result = self._build("a")
        db = sqlite3.connect(result["db_path"])
        try:
            classes = dict(db.execute(
                "SELECT value, email_class FROM contacts WHERE kind='email'"
            ))
        finally:
            db.close()
        self.assertEqual(classes.get("info@smile.example.com"), "role")
        self.assertEqual(classes.get("fictional.tooth@gmail.com"), "freemail")

    def test_manifest_hashes_match_the_files(self) -> None:
        result = self._build("a")
        path = build.build_manifest([result], self.config, self.tmp)
        with open(path, encoding="utf-8") as handle:
            manifest = json.load(handle)
        entry = manifest["cities"][0]
        self.assertEqual(entry["sha256_gz"], build.sha256_file(result["gz_path"]))
        self.assertEqual(entry["sha256_db"], result["sha256_db"])
        self.assertEqual(manifest["pack_format_version"], 1)

    def test_variants_all_produce_a_valid_pack(self) -> None:
        sizes = {}
        for variant in ("A", "B", "C", "D"):
            result = self._build(f"variant_{variant}", variant=variant)
            db = sqlite3.connect(result["db_path"])
            try:
                count = db.execute("SELECT count(*) FROM places").fetchone()[0]
            finally:
                db.close()
            self.assertEqual(count, len(self.rows), variant)
            sizes[variant] = result["bytes_gz"]
        self.assertTrue(all(size > 0 for size in sizes.values()))

    def test_decompressed_pack_matches_database(self) -> None:
        result = self._build("a")
        with gzip.open(result["gz_path"], "rb") as handle:
            payload = handle.read()
        self.assertEqual(len(payload), result["bytes_db"])


if __name__ == "__main__":
    unittest.main()
