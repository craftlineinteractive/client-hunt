# Pack size budget (measured)

**Budget: 60 MB of bundled packs.** Measured on the 11-city launch set, 12
niches, Overture release `2026-11-18.0`, builder 1.0.0.

Every number below is a real build of all eleven packs, not an estimate. Run
`python tools/pack_builder/build.py --all --variant <V> --out <dir>` to reproduce
one row.

## 1. Variants

The tables never change between variants — only the search indexes do — so the
reader works with any of them and the choice is purely a size decision.

| Variant | Name search | Radius | Total (11 cities) | vs budget |
| --- | --- | --- | --- | --- |
| A | FTS5 over `name_fold` + `search_text` | R\*Tree | 70.1 MB | +10.1 |
| B | `place_tokens` table | R\*Tree | 76.0 MB | +16.0 |
| C | FTS5 over `name_fold` + `search_text` | lat/lon index | 67.8 MB | +7.8 |
| D | `place_tokens` table | lat/lon index | 73.8 MB | +13.8 |
| E | FTS5 over `search_text` only | lat/lon index | 66.9 MB | +6.9 |
| F | E + `detail=none, columnsize=0` | lat/lon index | 62.4 MB | +2.4 |
| **G** | **F** | **lat/lon index, no `name_fold` index** | **58.7 MB** | **−1.3** |

**G ships.** Three changes got there, each with a reason rather than a guess:

1. **Drop `name_fold` from the FTS index.** `search_text` is built as
   `fold(name) + category + locality + street`, so it already begins with the
   folded name. Indexing both stored the same tokens twice: A→E saved 3.2 MB.
2. **`detail=none, columnsize=0`.** The engine AND-s single words and never asks
   for a phrase or a column size, so token positions and the size table are pure
   overhead: E→F saved 4.5 MB.
3. **Drop the separate `name_fold` index.** FTS answers every query the app
   issues; the plain index only served the LIKE fallback, which is reached solely
   for punctuation-only input: F→G saved 3.7 MB.

The `place_tokens` table (B, D) is worse than FTS5 at every size point, so the
"cheaper than FTS5" guess that motivated it did not survive measurement.

## 2. What ships (variant G)

| City | Places | Gzipped | Unpacked | Bytes/place |
| --- | --- | --- | --- | --- |
| Ahmedabad | 16,125 | 3.36 MB | 10.07 MB | 208.2 |
| Bengaluru | 44,765 | 9.02 MB | 27.14 MB | 201.5 |
| Chennai | 24,717 | 4.78 MB | 14.30 MB | 193.4 |
| Delhi | 65,238 | 12.92 MB | 37.92 MB | 198.1 |
| Hyderabad | 31,490 | 6.34 MB | 18.82 MB | 201.3 |
| Jaipur | 14,251 | 2.77 MB | 8.20 MB | 194.3 |
| Mumbai | 46,394 | 9.70 MB | 27.97 MB | 209.2 |
| Pune | 29,760 | 6.21 MB | 18.13 MB | 208.7 |
| Rajkot | 3,218 | 0.68 MB | 2.01 MB | 211.1 |
| Surat | 8,062 | 1.67 MB | 4.92 MB | 206.6 |
| Vadodara | 6,165 | 1.29 MB | 3.88 MB | 210.0 |
| **Total** | **290,185** | **58.74 MB** | **173.35 MB** | **202.4** |

D1 projected 250 B/place; the shipped format is **202 B/place**, 19 % smaller,
because the index changes above cost nothing in correctness.

## 3. The unpacked size is the real number

The app ships 58.7 MB but occupies **173.4 MB** once installed — gzip is only a
transport. That is a fact the settings screen has to show, and the reason the
installer is per-city rather than "install everything at startup": a user who
searches Ahmedabad and Pune should have 28 MB on disk, not 173 MB.

`PackCatalog.ensureInstalled(cityId)` exists for exactly this; the app installs a
city the first time it is searched and can delete it again.

## 4. Headroom and what would break it

1.3 MB of headroom is thin, and it is honest to say so. The next city of Rajkot's
size would just fit; Mumbai or Delhi would not.

To add a city without moving the budget, in order of preference:

1. **Narrow the niche set for that city.** All 12 niches are 18 % of Overture's
   places in a box; a city pack with the four highest-fill niches is roughly a
   third the size.
2. **Drop `region` and `postcode`.** Both are blank for a large share of Indian
   rows, so the saving is small but real.
3. **Raise the budget.** If it must move, it should move with a measured number
   next to it, exactly like this table — not by quietly shipping 70 MB.

## 5. What the budget does not cover

- **The app's own code and fonts**, which are a few MB and unchanged by D2.
- **The user's saved leads**, which live in `clienthunt.sqlite` and are excluded
  from backup.
- **A future crawl cache** (D4). Emails and extra phones found by crawling belong
  in the main database, not in a pack: a pack is frozen build output and the
  reader is read-only.
